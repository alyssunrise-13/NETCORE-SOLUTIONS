import csv
import io
import ipaddress
import os
import platform
import re
import subprocess
from datetime import datetime

import psycopg2
from psycopg2.extras import RealDictCursor
from flask import Flask, Response, jsonify, render_template, request

app = Flask(__name__)

DB_CONFIG = {
    "host": os.environ.get("PG_HOST", "127.0.0.1"),
    "port": int(os.environ.get("PG_PORT", "5432")),
    "dbname": os.environ.get("PG_DB", "netcore_db"),
    "user": os.environ.get("PG_USER", "netcore_admin"),
    "password": os.environ.get("PG_PASS", "NetcoreDB2026*"),
}


def get_conn():
    return psycopg2.connect(**DB_CONFIG)


def check_systemd_service(name):
    try:
        res = subprocess.run(
            ["systemctl", "is-active", name],
            capture_output=True,
            text=True,
            timeout=2,
        )
        return res.stdout.strip() or "inactive"
    except Exception:
        return "unknown"


def run_icmp_ping(ip_text):
    ip_obj = ipaddress.ip_address(ip_text)
    res = subprocess.run(
        ["ping", "-c", "2", "-W", "1", str(ip_obj)],
        capture_output=True,
        text=True,
        timeout=4,
    )
    if res.returncode == 0:
        match = re.search(r"rtt min/avg/max/mdev = [\d.]+/([\d.]+)/", res.stdout)
        if not match:
            match = re.search(r"time[=<]\s*([\d.]+)\s*ms", res.stdout)
        latency = float(match.group(1)) if match else 0.5
        return "Online", round(latency, 2), "Respuesta ICMP OK"
    return "Offline", None, "Sin respuesta ICMP (timeout/inalcanzable)"


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/resumen")
def api_resumen():
    conn = get_conn()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT
                    COUNT(*) AS total_nodos,
                    SUM(CASE WHEN estado = 'Online' THEN 1 ELSE 0 END) AS online,
                    SUM(CASE WHEN estado = 'Offline' THEN 1 ELSE 0 END) AS offline,
                    SUM(CASE WHEN es_real THEN 1 ELSE 0 END) AS reales
                FROM nodos
            """)
            kpis = cur.fetchone()

            cur.execute("SELECT COUNT(*) AS abiertos FROM tickets_soporte WHERE estado = 'Abierto'")
            tickets = cur.fetchone()

            cur.execute("SELECT * FROM vista_resumen_vlans")
            vlans = cur.fetchall()
            for v in vlans:
                if v["latencia_promedio_ms"] is not None:
                    v["latencia_promedio_ms"] = float(v["latencia_promedio_ms"])

        servicios = {
            "postgresql": check_systemd_service("postgresql"),
            "ssh": check_systemd_service("ssh"),
            "nginx": check_systemd_service("nginx"),
            "vsftpd": check_systemd_service("vsftpd"),
        }
        return jsonify({
            "kpis": {
                "total_nodos": kpis["total_nodos"] or 0,
                "online": kpis["online"] or 0,
                "offline": kpis["offline"] or 0,
                "reales": kpis["reales"] or 0,
                "tickets_abiertos": tickets["abiertos"] or 0,
            },
            "vlans": vlans,
            "sistema": {
                "hostname": platform.node(),
                "kernel": platform.release(),
                "arquitectura": platform.machine(),
                "servicios": servicios,
            },
        })
    finally:
        conn.close()


@app.route("/api/departamentos")
def api_departamentos():
    conn = get_conn()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM departamentos ORDER BY vlan_id")
            return jsonify(cur.fetchall())
    finally:
        conn.close()


@app.route("/api/nodos", methods=["GET", "POST"])
def api_nodos():
    conn = get_conn()
    try:
        if request.method == "GET":
            vlan = request.args.get("vlan", "").strip()
            os_filter = request.args.get("os", "").strip()
            q = request.args.get("q", "").strip().lower()

            sql = """
                SELECT n.*, d.nombre AS departamento, d.vlan_id, d.subred_vlsm
                FROM nodos n
                LEFT JOIN departamentos d ON d.id = n.departamento_id
                WHERE 1=1
            """
            params = []
            if vlan:
                sql += " AND d.vlan_id = %s"
                params.append(int(vlan))
            if os_filter:
                sql += " AND n.sistema_operativo ILIKE %s"
                params.append(f"%{os_filter}%")
            if q:
                sql += " AND (LOWER(n.hostname) LIKE %s OR n.ip_vlsm LIKE %s OR LOWER(n.rol) LIKE %s)"
                params.extend([f"%{q}%", f"%{q}%", f"%{q}%"])
            sql += " ORDER BY n.es_real DESC, d.vlan_id NULLS LAST, n.id"

            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute(sql, params)
                rows = cur.fetchall()
            for r in rows:
                if r["latencia_ms"] is not None:
                    r["latencia_ms"] = float(r["latencia_ms"])
                if r["ultimo_chequeo"]:
                    r["ultimo_chequeo"] = r["ultimo_chequeo"].strftime("%Y-%m-%d %H:%M:%S")
            return jsonify(rows)

        data = request.get_json(force=True)
        hostname = (data.get("hostname") or "").strip()
        ip_vlsm = (data.get("ip_vlsm") or "").strip()
        so = (data.get("sistema_operativo") or "Ubuntu Linux").strip()
        rol = (data.get("rol") or "Estacion").strip()
        dept_id = int(data.get("departamento_id"))
        es_real = bool(data.get("es_real", False))

        if not hostname or not ip_vlsm:
            return jsonify({"error": "Hostname e IP son obligatorios"}), 400
        ipaddress.ip_address(ip_vlsm)

        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                INSERT INTO nodos (hostname, departamento_id, ip_vlsm, sistema_operativo, rol, es_real, estado)
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                RETURNING *
                """,
                (hostname, dept_id, ip_vlsm, so, rol, es_real, "Pendiente" if es_real else "Simulado PT"),
            )
            created = cur.fetchone()
        conn.commit()
        return jsonify(created), 201
    except Exception as exc:
        conn.rollback()
        return jsonify({"error": str(exc)}), 400
    finally:
        conn.close()


@app.route("/api/nodos/<int:nodo_id>", methods=["DELETE"])
def api_delete_nodo(nodo_id):
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM nodos WHERE id = %s", (nodo_id,))
        conn.commit()
        return jsonify({"ok": True})
    finally:
        conn.close()


@app.route("/api/ping/<int:nodo_id>", methods=["POST"])
def api_ping_nodo(nodo_id):
    conn = get_conn()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM nodos WHERE id = %s", (nodo_id,))
            nodo = cur.fetchone()
            if not nodo:
                return jsonify({"error": "Nodo no encontrado"}), 404

            if nodo["es_real"]:
                estado, latencia, detalle = run_icmp_ping(nodo["ip_vlsm"])
            else:
                estado, latencia, detalle = run_icmp_ping(nodo["ip_vlsm"])
                if estado == "Offline":
                    estado = "Simulado PT"
                    detalle = "Subred aislada en Packet Tracer"

            now = datetime.now()
            cur.execute(
                "UPDATE nodos SET estado = %s, latencia_ms = %s, ultimo_chequeo = %s WHERE id = %s",
                (estado, latencia, now, nodo_id),
            )
            cur.execute(
                "INSERT INTO historial_monitoreo (nodo_id, estado, latencia_ms, detalle) VALUES (%s, %s, %s, %s)",
                (nodo_id, estado, latencia, detalle),
            )
        conn.commit()
        return jsonify({"id": nodo_id, "estado": estado, "latencia_ms": latencia, "detalle": detalle})
    finally:
        conn.close()


@app.route("/api/ping-reales", methods=["POST"])
def api_ping_reales():
    conn = get_conn()
    resultados = []
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM nodos WHERE es_real = TRUE ORDER BY id")
            reales = cur.fetchall()
            for nodo in reales:
                estado, latencia, detalle = run_icmp_ping(nodo["ip_vlsm"])
                now = datetime.now()
                cur.execute(
                    "UPDATE nodos SET estado = %s, latencia_ms = %s, ultimo_chequeo = %s WHERE id = %s",
                    (estado, latencia, now, nodo["id"]),
                )
                cur.execute(
                    "INSERT INTO historial_monitoreo (nodo_id, estado, latencia_ms, detalle) VALUES (%s, %s, %s, %s)",
                    (nodo["id"], estado, latencia, detalle),
                )
                resultados.append({
                    "hostname": nodo["hostname"],
                    "ip": nodo["ip_vlsm"],
                    "estado": estado,
                    "latencia_ms": latencia,
                })
        conn.commit()
        return jsonify(resultados)
    finally:
        conn.close()


@app.route("/api/tickets", methods=["GET", "POST"])
def api_tickets():
    conn = get_conn()
    try:
        if request.method == "GET":
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT t.*, n.hostname, n.ip_vlsm
                    FROM tickets_soporte t
                    JOIN nodos n ON n.id = t.nodo_id
                    ORDER BY t.id DESC
                    LIMIT 20
                """)
                rows = cur.fetchall()
            for r in rows:
                r["creado_en"] = r["creado_en"].strftime("%Y-%m-%d %H:%M")
            return jsonify(rows)

        data = request.get_json(force=True)
        nodo_id = int(data.get("nodo_id"))
        titulo = (data.get("titulo") or "").strip()
        prioridad = (data.get("prioridad") or "Media").strip()
        if not titulo:
            return jsonify({"error": "El titulo es obligatorio"}), 400

        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                "INSERT INTO tickets_soporte (nodo_id, titulo, prioridad) VALUES (%s, %s, %s) RETURNING *",
                (nodo_id, titulo, prioridad),
            )
            created = cur.fetchone()
        conn.commit()
        return jsonify(created), 201
    finally:
        conn.close()


@app.route("/api/tickets/<int:ticket_id>", methods=["PATCH"])
def api_toggle_ticket(ticket_id):
    conn = get_conn()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(
                """
                UPDATE tickets_soporte
                SET estado = CASE WHEN estado = 'Abierto' THEN 'Resuelto' ELSE 'Abierto' END
                WHERE id = %s
                RETURNING *
                """,
                (ticket_id,),
            )
            updated = cur.fetchone()
        conn.commit()
        return jsonify(updated)
    finally:
        conn.close()


@app.route("/api/historial")
def api_historial():
    conn = get_conn()
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT h.id, n.hostname, n.ip_vlsm, h.estado, h.latencia_ms, h.detalle, h.fecha
                FROM historial_monitoreo h
                JOIN nodos n ON n.id = h.nodo_id
                ORDER BY h.id DESC
                LIMIT 15
            """)
            rows = cur.fetchall()
        for r in rows:
            if r["latencia_ms"] is not None:
                r["latencia_ms"] = float(r["latencia_ms"])
            r["fecha"] = r["fecha"].strftime("%H:%M:%S")
        return jsonify(rows)
    finally:
        conn.close()


@app.route("/api/exportar.csv")
def api_exportar_csv():
    conn = get_conn()
    try:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT n.id, n.hostname, d.vlan_id, d.nombre, n.ip_vlsm,
                       n.sistema_operativo, n.rol, n.estado, n.latencia_ms
                FROM nodos n
                LEFT JOIN departamentos d ON d.id = n.departamento_id
                ORDER BY d.vlan_id, n.id
            """)
            rows = cur.fetchall()

        output = io.StringIO()
        writer = csv.writer(output)
        writer.writerow(["ID", "Hostname", "VLAN", "Departamento", "IP", "Sistema Operativo", "Rol", "Estado", "Latencia_ms"])
        writer.writerows(rows)
        return Response(
            output.getvalue(),
            mimetype="text/csv",
            headers={"Content-Disposition": "attachment; filename=inventario_netcore.csv"},
        )
    finally:
        conn.close()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
