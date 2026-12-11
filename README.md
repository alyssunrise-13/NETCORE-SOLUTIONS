# NETCORE SOLUTIONS (`PIAD-224`)

Implementación y optimización de infraestructura de red empresarial, virtualización Linux y monitoreo NOC en tiempo real para el caso práctico **NETCORE SOLUTIONS** (30 usuarios + infraestructura).

---

## Arquitectura General

El proyecto integra dos entornos complementarios:

1. **Red Corporativa en Cisco Packet Tracer (`netcore_solutions.pkt`):**
   - Migración de red plana `192.168.10.0/24` hacia **4 VLANs segmentadas con VLSM**, enlace **WAN** y **DMZ** mediante *Router-on-a-Stick* (`Cisco 2811` + tarjeta `NM-1FE-TX`) y 3 switches jerárquicos (`Cisco 2960-24TT`) unidos por troncales `802.1Q`.
   - Servicios corporativos: DHCP centralizado con *relay* (`ip helper-address`), DNS interno/externo, portal público `www.netcore.com` en DMZ, telefonía IP (`Cisco 7960`, anexos `1001` y `1002`), correo interno (`SMTP`/`POP3`), `FTP`, automatización IoT (`PT-Webcam`, `PT-Door`, `PT-Siren`), `NTP`, `Syslog` y respaldo `TFTP`.
   - Seguridad y *hardening*: ACLs `AISLAR_WIFI` y `PROTEGER_WAN`, `WPA2-PSK` en WLAN, `SSHv2`, consola local (`RS-232`), `Port-Security sticky`, apagado de puertos libres (`shutdown`) y `service password-encryption`.

2. **Servidor Linux Real en VirtualBox (`Netcore-srv` — Ubuntu 26.04.1 LTS):**
   - Virtualizado en modo **Adaptador Puente** (`Kernel 7.0.0-44-generic`) con servicios permanentes gestionados por `systemd`.
   - **Servicios activos:** `OpenSSH` con banner legal, `Nginx` (`:80`), `vsftpd` (`:21`), firewall `UFW`, base de datos relacional **PostgreSQL** (`netcore_db` con 4 tablas, 1 vista SQL y 42 nodos), API REST en **Python Flask** + panel web NOC (`:5000`) con sondeos `ICMP` en vivo y respaldos diarios automáticos con `cron` + `pg_dump`.
   - **Auditoría de tráfico:** capturas reales de `ICMP`, `HTTP`, `SSH` y `FTP` mediante **Wireshark** y `tcpdump`.

---

## Segmentación VLSM

| VLAN / Red | Departamento / Uso | Subred | Máscara | Gateway |
| --- | --- | --- | --- | --- |
| **VLAN 10** | Administración, Servidores, VoIP e IoT | `192.168.10.0/26` | `255.255.255.192` | `192.168.10.1` |
| **VLAN 20** | Desarrollo de Software | `192.168.10.64/26` | `255.255.255.192` | `192.168.10.65` |
| **VLAN 30** | Soporte Técnico | `192.168.10.128/27` | `255.255.255.224` | `192.168.10.129` |
| **VLAN 40** | Gerencia y WLAN Invitados | `192.168.10.160/27` | `255.255.255.224` | `192.168.10.161` |
| **WAN** | Enlace `R1-Netcore` ↔ `Router-ISP` | `200.48.10.0/30` | `255.255.255.252` | `200.48.10.2` |
| **DMZ** | Zona Desmilitarizada (`www.netcore.com`) | `172.16.10.0/30` | `255.255.255.252` | `172.16.10.1` |

---

## Estructura del Repositorio

```text
ENTREGABLE/
├── README.md
├── netcore_solutions.pkt
├── *.png / *.pcapng                             # Evidencias visuales y capturas Wireshark
└── proyecto-netcore/
    ├── 01_DOCUMENTO_TECNICO_COMPLETO_NETCORE.md # Documentación técnica integral y Preguntas Guías
    ├── 02_MANUAL_COMANDOS_TERMINAL_Y_EMERGENCIAS.md # Manual copiar/pegar, guía .OVA y emergencias
    ├── abrir_netcore.ps1                        # Atajos de terminal para Windows PowerShell
    ├── cisco-packet-tracer/
    │   ├── configs_cisco_ios.txt                # Configuraciones Cisco IOS por dispositivo
    │   └── dmz_index.html                       # Portal web público alojado en la DMZ
    └── ubuntu-server/
        ├── 01_instalar_y_seguridad.sh           # OpenSSH, Nginx, vsftpd, PostgreSQL y UFW
        ├── 02_postgresql_schema.sql             # Esquema relacional, vista SQL y 42 nodos
        ├── 03_comandos_evidencia_vivo.sh        # Inspección de Kernel, Shell, red y sockets
        ├── 04_desplegar_app_y_servicios.sh      # Despliegue Flask systemd, Nginx y backup cron
        ├── 05_instalar_atajos_terminal.sh       # Alias rápidos en ~/.bashrc
        └── app/
            ├── app.py                           # Backend REST Flask + PostgreSQL + ping ICMP
            ├── requirements.txt
            └── templates/index.html             # Panel web NOC
```

---

## Documentación Principal

- **[Documento Técnico Completo](proyecto-netcore/01_DOCUMENTO_TECNICO_COMPLETO_NETCORE.md):** Explicación detallada de toda la arquitectura, decisiones de diseño, depuración de errores y respuestas a las 6 Preguntas Guías.
- **[Manual de Comandos y Emergencias](proyecto-netcore/02_MANUAL_COMANDOS_TERMINAL_Y_EMERGENCIAS.md):** Comandos listos para copiar y pegar en Windows, Ubuntu, PostgreSQL (`psql`), Cisco IOS, Wireshark/`tcpdump` y guía de exportación `.OVA`.

---

## Despliegue Rápido en Ubuntu Server

```bash
cd ~/proyecto-netcore/ubuntu-server
sed -i 's/\r$//' *.sh
chmod +x *.sh
./01_instalar_y_seguridad.sh
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -f 02_postgresql_schema.sql
./04_desplegar_app_y_servicios.sh
```

Una vez desplegado, los servicios quedan disponibles en:
- **Portada Nginx (`:80`):** `http://<IP-UBUNTU>` (o `http://localhost` dentro de la VM)
- **Panel NOC + PostgreSQL (`:5000`):** `http://<IP-UBUNTU>:5000` (o `http://localhost:5000` dentro de la VM)
