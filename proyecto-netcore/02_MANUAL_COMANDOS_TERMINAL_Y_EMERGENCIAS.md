# Manual de Comandos (Copiar y Pegar), Uso desde Cero y Guía `.OVA` — `NETCORE SOLUTIONS`

Todos los comandos de este manual son **directos para copiar y pegar** uno por uno.

---

## 0. Guía desde Cero ("Si nunca usaste terminales")

Antes de pegar cualquier comando, mira qué texto aparece al inicio de tu línea para saber en qué programa estás:
- **`C:\Users\Lucero Alyssa>`** → **CMD de Windows** (Símbolo del sistema).
- **`PS C:\Users\Lucero Alyssa>`** → **PowerShell de Windows**.
- **`lucero@Netcore-srv:~$`** → **Ubuntu Linux** (Terminal de Ubuntu o MobaXterm). Para salir de aquí y volver a Windows escribe `exit` y presiona Enter.
- **`netcore_db=>`** → **Consola de PostgreSQL (`psql`)**. Para salir y volver a Ubuntu escribe `\q` y presiona Enter.

**Regla de oro:** nunca pegues un comando con `C:\` cuando estés en `lucero@Netcore-srv:~$`, y nunca pegues varios comandos juntos dentro de `netcore_db=>` después de `\dt` (porque `\dt` toma lo que pegues debajo como si fuera un argumento y da `extra argument ignored`).

---

## 1. Abrir Webs, Carpeta, SSH, SQL y FTP desde Terminal Windows (CMD)

Abre **Símbolo del sistema (CMD)** en Windows (`C:\Users\Lucero Alyssa>`) y pega el comando que necesites:

```cmd
:: Abrir portada Nginx (:80) en el navegador
start http://192.168.100.157

:: Abrir Dashboard NOC PostgreSQL + Python (:5000) en el navegador
start http://192.168.100.157:5000

:: Abrir tu carpeta ENTREGABLE en el Explorador de Windows
explorer "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE"

:: Conectarse por SSH a Ubuntu (Netcore-srv)
ssh lucero@192.168.100.157

:: Conectarse por FTP real a Ubuntu (usuario lucero)
ftp 192.168.100.157

:: Entrar directo a la consola de PostgreSQL desde Windows
ssh -t lucero@192.168.100.157 "PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db"
```

Para comprobar desde **PowerShell** que los 4 puertos de Ubuntu están vivos:
```powershell
foreach ($p in 21,22,80,5000) { Write-Host "Puerto $p :" (Test-NetConnection 192.168.100.157 -Port $p -InformationLevel Quiet) }
```

---

## 2. Cómo Abrir tus Tablas de PostgreSQL (`netcore_db`) SIN Errores

### Forma 1 — Un solo comando directo desde Ubuntu (nunca falla al copiar/pegar)
Pega **uno por uno** en `lucero@Netcore-srv:~$`:

```bash
# Ver la lista de tus 4 tablas
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "\dt"

# Ver los departamentos y sus subredes VLSM
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "SELECT * FROM departamentos;"

# Ver el resumen agrupado por VLAN (Vista SQL)
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "SELECT * FROM vista_resumen_vlans;"

# Ver los 42 nodos (30 usuarios + Packet Tracer + 4 reales)
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "SELECT id, hostname, ip_vlsm, sistema_operativo, estado, latencia_ms FROM nodos ORDER BY es_real DESC, id;"

# Ver los tickets de soporte
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "SELECT t.id, n.hostname, t.titulo, t.prioridad, t.estado FROM tickets_soporte t JOIN nodos n ON n.id = t.nodo_id;"

# Ver los ultimos 15 pings guardados
PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "SELECT h.fecha, n.hostname, h.estado, h.latencia_ms, h.detalle FROM historial_monitoreo h JOIN nodos n ON n.id = h.nodo_id ORDER BY h.id DESC LIMIT 15;"
```

### Forma 2 — Entrando a la consola interactiva (`netcore_db=>`)
1. Entra con:
   ```bash
   PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db
   ```
2. Escribe **`\dt`** **SOLO** y presiona **Enter**.
3. Luego copia y pega **una sola línea a la vez** (por ejemplo `SELECT * FROM vista_resumen_vlans;` y Enter).
4. Para salir escribe **`\q`** y presiona **Enter**.

### Forma 3 — Desde el Dashboard Web (Visual)
Abre `http://192.168.100.157:5000` (o `http://localhost:5000` dentro de Ubuntu) y usa las 3 pestañas:
- `1. Inventario & ICMP` (tabla `nodos`)
- `2. Subredes VLSM (SQL)` (`vista_resumen_vlans` + `historial_monitoreo`)
- `3. Tickets Soporte` (tabla `tickets_soporte`)

---

## 3. Cómo Abrir y Usar TODO dentro de Ubuntu (VirtualBox Desktop)

Dentro de la pantalla de Ubuntu en VirtualBox, presiona **`Ctrl + Alt + T`** para abrir la Terminal de Ubuntu:

```bash
# 1. Abrir las webs corporativas y el Dashboard NOC en Firefox dentro de Ubuntu
firefox http://localhost http://localhost:5000 &

# 2. Abrir tu carpeta de proyecto y documentacion en el explorador de archivos de Ubuntu
xdg-open ~/proyecto-netcore &

# 3. Ver donde quedo todo almacenado en disco
ls -la ~/proyecto-netcore
ls -la /opt/netcore/entregable
ls -lh /opt/netcore/backups
```

---

## 4. Copiar Todos los Archivos a Ubuntu y Actualizar Manualmente

1. En **CMD de Windows** (`C:\Users\Lucero Alyssa>`):
   ```cmd
   scp -r "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE\proyecto-netcore" lucero@192.168.100.157:/home/lucero/
   ```
2. En **MobaXterm / Terminal de Ubuntu** (`lucero@Netcore-srv:~$`):
   ```bash
   sudo mkdir -p /opt/netcore/entregable
   sudo cp -r ~/proyecto-netcore/* /opt/netcore/entregable/
   sudo chown -R lucero:lucero /opt/netcore
   chmod 750 /opt/netcore
   cd ~/proyecto-netcore/ubuntu-server
   sed -i 's/\r$//' *.sh
   chmod +x *.sh
   ./01_instalar_y_seguridad.sh
   PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -f 02_postgresql_schema.sql
   ./04_desplegar_app_y_servicios.sh
   ```

---

## 5. Comandos Linux, Windows, Cisco y Wireshark para Demostración en Vivo

### 5.1 Ubuntu Linux (`Netcore-srv`)
```bash
# Kernel, drivers cargados en el Kernel, Shell y sistema de archivos ext4
hostnamectl
uname -a && cat /proc/version
echo "Shell actual: $SHELL" && ps -p $$
lsmod | grep -E "e1000|vbox|ext4"
df -hT / && free -h

# Red avanzada, ARP real, puertos escuchando, DNS y traza salto a salto
ip -br -c addr
ip -c route
ip neigh show
ss -tulnap | grep -E "21|22|80|5000|5432"
dig google.com +stats
mtr -n -r -c 5 8.8.8.8

# Servicios systemd, firewall UFW, permisos y backups cron
sudo systemctl is-active ssh nginx vsftpd postgresql netcore-monitor
sudo ufw status verbose
ls -ld /opt/netcore && ls -lh /opt/netcore/backups
crontab -l
/opt/netcore/backup_pg.sh
```

### 5.2 Windows CMD (`C:\Users\Lucero Alyssa>`)
```cmd
ipconfig /all
route print
arp -a
netstat -ano | findstr ":22 :80 :5000"
nslookup www.google.com
tracert 8.8.8.8
ftp 192.168.100.157
```

### 5.3 Wireshark y `tcpdump`
- **En Wireshark de Windows (doble clic en `Wi-Fi`):**
  - `ip.addr == 192.168.100.157 && icmp` *(luego clic en `Ping nodos reales` en `:5000`)*
  - `ip.addr == 192.168.100.157 && http` *(luego `F5` en `http://192.168.100.157:5000`)*
- **Para capturar `SSH` y `FTP` desde Ubuntu y abrir en Wireshark:**
  ```bash
  sudo tcpdump -i enp0s3 "port 22 or port 21" -w ~/captura_ssh_ftp.pcapng
  ```
  *(Mientras corre, en CMD de Windows entra con `ftp 192.168.100.157` y `ssh lucero@192.168.100.157`, luego `Ctrl + C` en Ubuntu).*
  ```cmd
  :: En CMD de Windows para copiar la captura a ENTREGABLE:
  scp lucero@192.168.100.157:~/captura_ssh_ftp.pcapng "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE\"
  ```

### 5.4 Cisco Packet Tracer (CLI)
```cisco
! R1-Netcore#
show ip interface brief
show running-config
show ephone
show ip arp
show clock
show access-lists

! SW1-Core# / SW2-Acceso# / SW3-Expansion#
show vlan brief
show interfaces trunk
show interfaces status
show port-security
show spanning-tree vlan 10

! CMD de PC Administracion (clave SSH: NetcoreAdmin2026 | FTP: admin / 123):
ssh -l admin 192.168.10.1
ftp 192.168.10.2
```

---

## 6. Guía Exacta para Exportar `.OVA` y Abrirla en Otra PC (Sin Que Falla Nada)

### Paso A — Antes de exportar el `.ova` en tu laptop actual
1. Sube y aplica la última versión de `04_desplegar_app_y_servicios.sh` (hace que el botón de Nginx `:80` funcione automáticamente en cualquier IP o `localhost` al abrir `:5000`):
   ```cmd
   scp -r "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE\proyecto-netcore" lucero@192.168.100.157:/home/lucero/
   ```
   Y en Ubuntu:
   ```bash
   cd ~/proyecto-netcore/ubuntu-server && sed -i 's/\r$//' *.sh && chmod +x *.sh && ./04_desplegar_app_y_servicios.sh
   sudo cp -r ~/proyecto-netcore/* /opt/netcore/entregable/
   ```
2. **Apaga Ubuntu limpiamente** antes de exportar *(nunca exportes la VM encendida o en estado guardado)*:
   ```bash
   sudo poweroff
   ```
3. En VirtualBox ve a **Archivo → Exportar servicio virtualizado...** → selecciona `Netcore-srv` → formato **OVF 2.0** → guarda `Netcore-srv.ova`.

### Paso B — Qué pasa y qué hacer a mano al importar el `.ova` en OTRA computadora (ej. instituto)
Todo tu PostgreSQL, Nginx, Flask (`systemd`), `vsftpd`, SSH, UFW, cron y archivos quedan **100% intactos**, pero al cambiar de computadora o de red Wi-Fi pasan **2 cosas normales**:

1. **Tarjeta de red en VirtualBox:** Al importar `Netcore-srv.ova` en otra PC, VirtualBox te puede pedir elegir la tarjeta física para el **Adaptador Puente**:
   - Entra a **Configuración → Red → Adaptador 1 → Conectado a: Adaptador Puente → Nombre:** elige la tarjeta Wi-Fi o Ethernet activa de esa PC.
   - *(Si en el aula no hay router/Wi-Fi o bloquea Puente, cámbialo a **NAT** o **Adaptador solo-anfitrión** y abre todo desde el Firefox de adentro de Ubuntu en `http://localhost` y `http://localhost:5000` — funciona siempre sin internet).*
2. **Cambio de IP en otra red (Qué cambia y qué comandos exactos correr si te asigna otra IP):**
   - **Lo que NO necesitas tocar (ya funciona automático en cualquier IP):** PostgreSQL (`127.0.0.1`), Backend Flask (`0.0.0.0:5000`), Nginx y su botón a `:5000`, SSH, FTP, UFW y backups `cron`. Dentro de Ubuntu, `http://localhost` y `http://localhost:5000` siempre funcionan igual.
   - **Los únicos 3 cambios a mano si te da una IP nueva (ej. `192.168.1.45`):**
     1. **Averiguar tus IPs nuevas:**
        - En Ubuntu: `ip -br -c addr` (IP nueva de Ubuntu) e `ip -c route | grep default` (Gateway nuevo).
        - En Windows de esa PC: `ipconfig` (IP nueva de Windows).
     2. **Usar la nueva IP de Ubuntu desde Windows:** en navegador (`http://NUEVA_IP:5000`), MobaXterm (`ssh lucero@NUEVA_IP`), `ftp NUEVA_IP` y filtro Wireshark (`ip.addr == NUEVA_IP && icmp`). *(Si usas `abrir_netcore.ps1`, cambia solo `$global:NETCORE_IP` en la línea 7).*
     3. **Actualizar los 3 hosts reales en PostgreSQL** *(para que el botón `Ping nodos reales` del Dashboard haga ping a las IPs reales de esa aula, cambiando las IPs de ejemplo por las tuyas; `8.8.8.8` no cambia)*:
        ```bash
        PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "UPDATE nodos SET ip_vlsm = 'NUEVA_IP_UBUNTU' WHERE hostname = 'Netcore-srv (Ubuntu VM)';"
        PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "UPDATE nodos SET ip_vlsm = 'NUEVA_IP_WINDOWS' WHERE hostname = 'Host-Windows11-Admin';"
        PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c "UPDATE nodos SET ip_vlsm = 'NUEVO_GATEWAY' WHERE hostname = 'Gateway-Router-Real';"
        ```
   - *(Opcional si quieres que el nodo `Host-Windows11-Admin` responda `Online` al ping en una PC nueva de Windows donde el firewall bloquee ICMP, en CMD Administrador de esa Windows ejecuta: `netsh advfirewall firewall add rule name="Permitir ICMP Ping" protocol=icmpv4:8,any dir=in action=allow`).*

---

## 7. Lista de Emergencias ("Qué hacer si algo falla en vivo")

| Problema | Causa probable | Solución en 10 segundos |
| --- | --- | --- |
| **`\dt` en `psql` dice `extra argument ignored`** | Se pegó `\dt` junto con `SELECT` en el mismo bloque | Ejecuta `\dt` **solo** y Enter, o usa `psql ... -c "SELECT ..."` |
| **`http://192.168.100.157:5000` da `ERR_CONNECTION_REFUSED`** | El servicio Flask cayó | En Ubuntu: `sudo systemctl restart netcore-monitor && sudo journalctl -u netcore-monitor -n 20` |
| **El navegador da `ERR_TIMED_OUT` en `192.168.10.2`** | IP simulada de Packet Tracer usada en Windows | Usar `http://192.168.100.157:5000` (o `http://localhost:5000` dentro de Ubuntu) |
| **`Host-Windows11-Admin` sale `Offline` en `Ping nodos reales`** | El Firewall de Windows bloquea pings ICMP entrantes por defecto | Normal en Windows 11; si quieres que dé `Online`, abre ICMPv4 en Firewall o muestra `Gateway-Router-Real` y `8.8.8.8` que sí dan `Online` |
| **Cambió la IP de Ubuntu en otra red / Wi-Fi** | DHCP del aula asignó otra IP a `enp0s3` | Ver nueva IP con `ip -br -c addr` en Ubuntu y usar esa IP (o `localhost` dentro de la VM) |
| **`scp` dice `Could not resolve hostname c`** | Se ejecutó `scp ... "C:\..."` dentro de Ubuntu | Escribir `exit` hasta ver `C:\...>` o `PS C:\...>` y correr `scp` en Windows |
| **Wireshark en Windows no ve `SSH` ni `FTP` local** | Driver puente de VirtualBox filtra tráfico host↔VM | Capturar en Ubuntu con `sudo tcpdump -i enp0s3 "port 22 or port 21" -w ~/captura_ssh_ftp.pcapng` |
| **`ssh` en Windows da `REMOTE HOST IDENTIFICATION HAS CHANGED`** | Cambió la clave de host de la VM | En CMD/PowerShell: `ssh-keygen -R 192.168.100.157` |
| **Teléfonos IP en Packet Tracer dicen `Configuring IP` o `CM List`** | `voice vlan` igual a `access vlan` o STP | En `SW1 Fa0/5` y `SW2 Fa0/3`: `switchport access vlan 1` + `switchport voice vlan 10` + `portfast` + `bpdufilter enable` |
| **Packet Tracer congelado en `Translating "..."`** | Comando inválido en modo `>` | Presionar **`Ctrl + Shift + 6`** (o `Alt + D`) y escribir `enable` |
