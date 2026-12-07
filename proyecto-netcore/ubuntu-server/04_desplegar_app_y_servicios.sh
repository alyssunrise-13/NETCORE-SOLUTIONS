#!/usr/bin/env bash
# ==============================================================================
# 04_desplegar_app_y_servicios.sh
# Despliega:
#   1) Dependencias Python nativas (Flask + psycopg2)
#   2) App Python + PostgreSQL en /opt/netcore/app como servicio systemd
#   3) Portada corporativa Nginx en puerto 80 (/var/www/html/index.html)
#   4) Script de backup automatico PostgreSQL (pg_dump + cron diario)
# ==============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== [1/5] Instalando Flask y driver PostgreSQL para Python ==="
sudo apt update
sudo apt install -y python3-flask python3-psycopg2

echo "=== [2/5] Copiando aplicacion a /opt/netcore/app ==="
sudo mkdir -p /opt/netcore/app /opt/netcore/backups
sudo cp -r "$SCRIPT_DIR/app/"* /opt/netcore/app/
sudo chown -R "$USER:$USER" /opt/netcore
chmod 750 /opt/netcore

echo "=== [3/5] Creando servicio systemd netcore-monitor ==="
sudo tee /etc/systemd/system/netcore-monitor.service > /dev/null << EOF
[Unit]
Description=Netcore Solutions Monitor Web (Flask + PostgreSQL)
After=network.target postgresql.service

[Service]
User=$USER
WorkingDirectory=/opt/netcore/app
ExecStart=/usr/bin/python3 /opt/netcore/app/app.py
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now netcore-monitor
sudo systemctl restart netcore-monitor
if sudo ufw status | grep -q "Status: active"; then
    sudo ufw allow 80/tcp comment 'Nginx Web' >/dev/null || true
    sudo ufw allow 5000/tcp comment 'Dashboard Python Netcore' >/dev/null || true
fi

echo "=== [4/5] Configurando portada Nginx en puerto 80 ==="
IP_ACTUAL=$(hostname -I | awk '{print $1}')
sudo tee /var/www/html/index.html > /dev/null << EOF
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>Netcore Solutions | Servidor Corporativo Ubuntu</title>
  <style>
    body { margin:0; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', system-ui, sans-serif; background:#0d1117; color:#e6edf3; display:flex; align-items:center; justify-content:center; min-height:100vh; }
    .box { max-width:560px; background:#161b22; border:1px solid #30363d; border-radius:6px; padding:28px 32px; }
    .shield { font-family: ui-monospace, Consolas, monospace; font-size:12px; color:#58a6ff; margin-bottom:10px; }
    h1 { margin:0 0 8px 0; font-size:20px; color:#e6edf3; }
    p { color:#8b949e; line-height:1.55; font-size:13.5px; }
    .btn { display:inline-block; margin-top:16px; padding:8px 16px; background:#1f6feb; color:#fff; text-decoration:none; border-radius:5px; font-weight:600; font-size:13px; }
    .btn:hover { background:#388bfd; }
    .meta { margin-top:18px; padding-top:12px; border-top:1px solid #21262d; font-family: ui-monospace, Consolas, monospace; font-size:11.5px; color:#8b949e; }
  </style>
</head>
<body>
  <div class="box">
    <div class="shield">NETCORE SHIELD</div>
    <h1>NETCORE SOLUTIONS</h1>
    <p>Servidor Corporativo real sobre <b>Ubuntu Linux + Nginx + PostgreSQL</b>.<br>
    Infraestructura de pruebas, inventario de 30 estaciones y monitoreo ICMP en tiempo real.</p>
    <a class="btn" href="http://${IP_ACTUAL}:5000" onclick="window.location.href='http://'+window.location.hostname+':5000';return false;">Abrir Monitor NOC (PostgreSQL + Python)</a>
    <div class="meta">Servicios activos: Nginx (:80) &bull; Monitor (:5000) &bull; PostgreSQL (:5432) &bull; SSH (:22) &bull; FTP (:21)</div>
  </div>
</body>
</html>
EOF
sudo systemctl restart nginx

echo "=== [5/5] Configurando Backup automatico PostgreSQL (cron) ==="
cat << 'EOF' > /opt/netcore/backup_pg.sh
#!/usr/bin/env bash
set -e
FECHA=$(date +"%Y-%m-%d_%H-%M")
ARCHIVO="/opt/netcore/backups/netcore_db_${FECHA}.sql.gz"
PGPASSWORD='NetcoreDB2026*' pg_dump -h 127.0.0.1 -U netcore_admin netcore_db | gzip > "$ARCHIVO"
find /opt/netcore/backups -type f -name "*.sql.gz" -mtime +7 -delete
echo "Backup generado: $ARCHIVO"
EOF
chmod 700 /opt/netcore/backup_pg.sh

# Ejecutar un primer respaldo ahora para comprobar
/opt/netcore/backup_pg.sh

# Registrar tarea cron diaria a las 02:00 AM sin duplicar
(crontab -l 2>/dev/null | grep -v "backup_pg.sh"; echo "0 2 * * * /opt/netcore/backup_pg.sh >> /opt/netcore/backups/cron.log 2>&1") | crontab -

echo "=== LISTO! ==="
echo "Web Nginx:        http://${IP_ACTUAL}"
echo "Dashboard Python: http://${IP_ACTUAL}:5000"
sudo systemctl status netcore-monitor --no-pager | head -n 10
ls -lh /opt/netcore/backups
