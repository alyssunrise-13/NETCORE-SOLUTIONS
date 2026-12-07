# Documento Técnico Completo — `NETCORE SOLUTIONS` (`PIAD-224`)

Este documento detalla de principio a fin todo lo implementado en el proyecto **NETCORE SOLUTIONS** (`Sistemas Operativos y Comunicación de Datos`), incluyendo la guía desde cero para entender qué es cada consola y pieza, la arquitectura de Cisco Packet Tracer, cada problema encontrado y su solución exacta, el entorno real en VirtualBox con Ubuntu `Netcore-srv`, PostgreSQL, el backend en Python Flask, el frontend estilo consola NOC, Wireshark, las decisiones técnicas comparativas y las 6 Preguntas Guías resueltas.

---

## 0. Guía desde Cero (Cómo funciona todo sin saber nada previo)

### 0.1 Qué es cada programa que tienes abierto
- **Windows 11 (`192.168.100.156`):** Es tu computadora real (*Host*). Aquí usas el navegador (Opera/Chrome), **MobaXterm** (para controlar Ubuntu a distancia), **Cisco Packet Tracer** (para simular la red de la oficina) y **Wireshark** (para ver pasar los paquetes reales por el cable/Wi-Fi).
- **VirtualBox:** Es el programa que crea una computadora virtual dentro de tu Windows.
- **Ubuntu `Netcore-srv` (`192.168.100.157`):** Es esa computadora virtual Linux corriendo dentro de VirtualBox. Funciona como un servidor de verdad: tiene su propio disco (`ext4`), su tarjeta de red (`enp0s3`), su firewall (`UFW`), su base de datos (`PostgreSQL`), su servidor web (`Nginx`), su servidor de archivos (`FTP`) y tu panel web (`Flask`).
- **Cómo saber en qué terminal estás mirando solo el inicio de la línea (prompt):**
  - `C:\Users\Lucero Alyssa>` → Estás en **CMD de Windows** (Símbolo del sistema).
  - `PS C:\Users\Lucero Alyssa>` → Estás en **PowerShell de Windows**.
  - `lucero@Netcore-srv:~$` → Estás dentro de **Ubuntu Linux** (por terminal local o por SSH en MobaXterm). Aquí **NO** existe `C:\`.
  - `netcore_db=>` → Estás dentro de la consola de **PostgreSQL (`psql`)**. Aquí solo se escriben consultas SQL o comandos `\dt`, `\q`.
  - `R1-Netcore#` o `SW1-Core#` → Estás dentro de un router o switch en **Cisco Packet Tracer**.

### 0.2 Cómo viajan los datos cuando abres el sistema
1. Abres `http://192.168.100.157` en Windows (o `http://localhost` dentro de Ubuntu): responde **Nginx** en el puerto `80`.
2. Al pulsar el botón del Monitor NOC (`:5000`), responde **Flask** (Python corriendo en `systemd`).
3. Flask consulta a **PostgreSQL** (`127.0.0.1:5432`, base `netcore_db`) y muestra tus 42 nodos, tus 4 VLANs y tus tickets.
4. Cuando presionas **`Ping nodos reales`**, Ubuntu ejecuta el comando `ping` real hacia tu red, mide la latencia en milisegundos, guarda el resultado en la tabla `historial_monitoreo` y **Wireshark** puede ver esos paquetes ICMP viajando en vivo.

---

## 1. Diagnóstico Inicial del Caso Práctico

NETCORE SOLUTIONS opera con **30 usuarios** distribuidos en cuatro áreas:
- **Administración:** 10 usuarios (`Windows 11`).
- **Desarrollo de Software:** 12 usuarios (`10 Ubuntu Linux` + `2 Windows 11`).
- **Soporte Técnico:** 5 usuarios (`Windows 11`).
- **Gerencia / Invitados:** 3 usuarios (`Windows 11` / Wi-Fi).

La empresa presentaba **6 problemas críticos**:
1. Toda la red mezclada en una sola subred plana `192.168.10.0/24` sin segmentación ni aislamiento de broadcast.
2. Equipos Windows 11 y Ubuntu Linux mal configurados y sin inventario centralizado.
3. Direccionamiento IP desordenado y choques entre equipos.
4. Red inalámbrica insegura expuesta a invitados.
5. Fallas en servicios básicos de red (DHCP, DNS, web, correo, telefonía).
6. Ausencia de virtualización para pruebas y capacitación antes de aplicar cambios en producción.

---

## 2. Arquitectura Completa en Cisco Packet Tracer

### 2.1 Cálculo VLSM y Subredes
Se dividió la red base `192.168.10.0/24` aplicando **VLSM** (Variable Length Subnet Mask) más dos subredes `/30` para enlaces punto a punto y una red pública simulada para probar acceso desde Internet:

| VLAN / Red | Departamento / Uso | Red y Prefijo | Máscara | Rango Útil | Broadcast | Gateway | Pool DHCP (`Servidor Netcore`) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **VLAN 10** | Administración, Servidores, VoIP e IoT | `192.168.10.0/26` | `255.255.255.192` | `.1` – `.62` | `.63` | `192.168.10.1` (`R1 Fa0/0.10`) | `serverPool`: inicia `.40`, máx. `20` (`.40`–`.59`), **TFTP `192.168.10.1`** |
| **VLAN 20** | Desarrollo de Software | `192.168.10.64/26` | `255.255.255.192` | `.65` – `.126` | `.127` | `192.168.10.65` (`R1 Fa0/0.20`) | `VLAN20_Desa`: inicia `.70`, máx. `54` |
| **VLAN 30** | Soporte Técnico | `192.168.10.128/27` | `255.255.255.224` | `.129` – `.158` | `.159` | `192.168.10.129` (`R1 Fa0/0.30`) | `VLAN30_Soporte`: inicia `.135`, máx. `25` |
| **VLAN 40** | Gerencia y WLAN Invitados | `192.168.10.160/27` | `255.255.255.224` | `.161` – `.190` | `.191` | `192.168.10.161` (`R1 Fa0/0.40`) | `VLAN40_WLAN`: inicia `.165`, máx. `25` |
| **WAN** | Enlace `R1-Netcore` ↔ `Router-ISP` | `200.48.10.0/30` | `255.255.255.252` | `.1` – `.2` | `.3` | `200.48.10.2` (`ISP Gig0/0`) | Estático (`R1 Fa0/1`: `.1`, `ISP Gig0/0`: `.2`) |
| **DMZ** | Zona Desmilitarizada (`www.netcore.com`) | `172.16.10.0/30` | `255.255.255.252` | `.1` – `.2` | `.3` | `172.16.10.1` (`R1 Fa1/0`) | Estático (`Servidor-DMZ-Web`: `172.16.10.2`) |
| **Internet Sim.** | `Cliente-Internet` en `Router-ISP Gig0/2` | `201.10.10.0/24` | `255.255.255.0` | `.1` – `.254` | `.255` | `201.10.10.1` (`ISP Gig0/2`) | Estático (`201.10.10.2`, DNS `8.8.8.8`) |

### 2.2 Decisiones de Hardware, Cableado y Topología Física
- **Router Central (`R1-Netcore` — Cisco `2811` con tarjeta `NM-1FE-TX`):**
  - Se reemplazó el `2911` original por un **`2811`** porque en Packet Tracer el modelo `2911` no incluye **Call Manager Express (`telephony-service`)**.
  - En la ranura `FastEthernet1/0` venía instalada la tarjeta de fibra óptica **`NM-1FE-FX`**, la cual rechazaba el cable de cobre hacia la DMZ (`"The cable cannot be connected to that port"`). Se cambió físicamente por **`NM-1FE-TX`** (conector RJ-45 de cobre) previo `write memory`.
  - **Por qué UTP Cobre y no Coaxial ni Fibra Óptica:** El coaxial es obsoleto en redes LAN empresariales (quedó para cablemódem o TV). La fibra óptica se justifica en enlaces mayores a 100 metros o entre edificios distintos; dentro de la misma oficina el cobre UTP (`1000BaseT` en troncales Gigabit y `100BaseTX` en acceso) cumple al 100% a menor costo.
- **Conmutación Jerárquica (`SW1-Core`, `SW2-Acceso`, `SW3-Expansion` — Cisco `2960-24TT`):**
  - Los enlaces entre switches se estandarizaron exclusivamente en `GigabitEthernet0/1` y `0/2` en modo `trunk 802.1Q`. No se cruzó un tercer enlace redundante entre `SW1 Fa0/24` y `SW3 Gig0/2` para mantener limpia la topología visual y evitar complejidad innecesaria en el plano.
  - **Mapeo exacto de puertos:**
    - **`R1-Netcore`:** `Fa0/0` → `SW1 Gig0/1` (Trunk 802.1Q `.10/.20/.30/.40`), `Fa0/1` → `Router-ISP Gig0/0` (WAN + ACL `PROTEGER_WAN in`), `Fa1/0` → `Servidor-DMZ-Web` (cable cruzado **Copper Cross-Over**), `Console` → `Laptop0 RS 232` (cable celeste).
    - **`SW1-Core`:** `Gig0/1` Trunk `R1`, `Gig0/2` Trunk `SW2`, `Fa0/1` `Servidor Netcore` (`.2`, VLAN 10, `portfast`), `Fa0/2` `PC Administracion` (VLAN 10, `port-security sticky`, `portfast`), `Fa0/3` `PC Desarrollo` (VLAN 20, `port-security sticky`), `Fa0/4` `Impresora Admin` (`.5`, VLAN 10), `Fa0/5` `Tel-Recepcion` (`access vlan 1`, `voice vlan 10`, `portfast`, `bpdufilter enable`), `Fa0/6` `Laptop0` (Admin/Consola, VLAN 10, `portfast`), `Fa0/7` `PT-Webcam`, `Fa0/8` `PT-Door`, `Fa0/9` `PT-Siren/Light` (VLAN 10, `portfast`), `Fa0/10–24` **apagados (`shutdown`)**.
    - **`SW2-Acceso`:** `Gig0/1` Trunk `SW3`, `Gig0/2` Trunk `SW1`, `Fa0/1` `PC Soporte` (VLAN 30), `Fa0/2` `WiFi Invitados` (`WRT300N` por puerto LAN `Ethernet 1`, DHCP interno apagado, VLAN 40), `Fa0/3` `Tel-Soporte` (`access vlan 1`, `voice vlan 10`, `portfast`, `bpdufilter enable`), `Fa0/4–24` **apagados (`shutdown`)**.
    - **`SW3-Expansion`:** `Gig0/1` Trunk `SW2`, `Fa0/1–8` Cluster Administración (8 PCs, VLAN 10), `Fa0/9–19` Cluster Desarrollo (11 PCs, VLAN 20), `Fa0/20–23` Cluster Soporte (4 PCs, VLAN 30), `Fa0/24` y `Gig0/2` **apagados (`shutdown`)**.
    - **`Router-ISP`:** `Gig0/0` WAN `200.48.10.2` ↔ `R1 Fa0/1`, `Gig0/1` → `Internet-DNS-Google` (`8.8.8.8`), `Gig0/2` → `Cliente-Internet` (`201.10.10.2/24`, GW `201.10.10.1`, DNS `8.8.8.8`), rutas estáticas hacia `172.16.10.0/30` y `192.168.10.0/24` apuntando a `200.48.10.1`.

### 2.3 Seguridad, Servicios y Depuración de Errores en Packet Tracer
1. **DHCP Centralizado + Relay (`ip helper-address`):**
   - `R1-Netcore` reenvía broadcasts DHCP de las VLANs 20, 30 y 40 hacia `192.168.10.2` (`Servidor Netcore`).
   - En `serverPool` (VLAN 10) se ajustó `Start IP Address` a **`192.168.10.40`** y `Maximum Number of Users` a **`20`** (`TFTP: 192.168.10.1`). *Por qué:* `.10 + 54` alcanzaba la IP de broadcast `.63` y al reiniciar el servicio DHCP chocaba con leases previos de los 8 PCs del cluster Administración y con las IPs fijas `.2` y `.5`. De `.40` a `.59` sobran direcciones para los 13 nodos DHCP de VLAN 10.
   - Se desactivó `ip dhcp snooping` global en `SW1-Core` porque filtraba respuestas DHCP en VLAN 10.
2. **Telefonía IP (`VoIP` `1001` y `1002`):**
   - Central CME en `R1-Netcore`: `ip source-address 192.168.10.1 port 2000`, `max-ephones 5`, `max-dn 5`, `auto assign 1 to 5`, `ephone-dn 1` (`1001`) y `ephone-dn 2` (`1002`).
   - **Problema resuelto:** Los `7960` se quedaban en `Configuring IP` o `Configuring CM List` porque en `Fa0/5` (`SW1`) y `Fa0/3` (`SW2`) tenían `switchport access vlan 10` y `switchport voice vlan 10` (el mismo ID), haciendo que el switch retire la etiqueta `802.1Q` y el teléfono descarte su propio DHCP. Se separó a **`switchport access vlan 1`** + **`switchport voice vlan 10`**, con `spanning-tree portfast` y `spanning-tree bpdufilter enable` (evita bloqueo STP por el switch interno del teléfono), más 2 unidades `7960` nuevas conectadas con cable **Copper Straight-Through** en su puerto `Switch`.
3. **Wi-Fi Invitados y ACL `AISLAR_WIFI` (`Fa0/0.40 in`):**
   - `WRT300N` conectado por puerto LAN (no Internet/WAN) con DHCP apagado, SSID `Netcore-WLAN`, `WPA2-PSK`, clave `Netcore2026*`.
   - `AISLAR_WIFI` deniega tráfico de `192.168.10.160/27` hacia `192.168.10.0/26` (Admin) y `192.168.10.64/26` (Desarrollo), permitiendo `8.8.8.8` y `www.netcore.com`.
4. **DMZ (`172.16.10.0/30`), Web Pública y ACL `PROTEGER_WAN` (`Fa0/1 in`):**
   - `Servidor-DMZ-Web` (`172.16.10.2`, máscara `255.255.255.252`, GW `172.16.10.1`, DNS `8.8.8.8`) aloja `www.netcore.com` con un diseño HTML/CSS corporativo compatible con el navegador de Packet Tracer (`dmz_index.html`, ancho `100%` y logo escudo).
   - El registro `www.netcore.com → 172.16.10.2` se agregó tanto en `Internet-DNS-Google` (`8.8.8.8`) como en `Servidor Netcore` (`192.168.10.2`).
   - Como `Cliente-Internet` (`201.10.10.2`) lograba hacer ping a `192.168.10.2`, se creó `PROTEGER_WAN` en `R1 Fa0/1 in`: permite `icmp any 192.168.10.0 0.0.0.255 echo-reply`, `tcp any 192.168.10.0 0.0.0.255 established` y `udp any eq 53 192.168.10.0 0.0.0.255`, bloquea todo tráfico entrante hacia `192.168.10.0/24` y permite libre acceso a la DMZ.
5. **Correo Corporativo, FTP y Control IoT Automático:**
   - **Correo:** `SMTP` y `POP3` encendidos en `Servidor Netcore` bajo el dominio **`netcore.com`** (el cliente de correo de Packet Tracer rechaza extensiones de 5 letras como `.local`), registro `A` `mail.netcore.com → 192.168.10.2`, usuarios `admin` (`123`) y `soporte` (`123`) probados entre `PC Administracion` (`admin@netcore.com`) y `PC Soporte` (`soporte@netcore.com`).
   - **FTP:** activado en `Servidor Netcore` (usuario `admin` / `123` con todos los permisos) para cubrir el protocolo FTP exigido en la infografía del PDF.
   - **IoT:** activado `Registration Server: On` en `Servidor Netcore` (monta `index.php` en `192.168.10.2` y bloquea HTTP/HTTPS en `On`). Se creó la cuenta `admin` / `admin` desde el **Web Browser** (`http://192.168.10.2`), se cambiaron los adaptadores de `PT-Webcam` (`Fa0/7`), `PT-Door` (`Fa0/8`) y `PT-Siren/Light` (`Fa0/9`) a **`PT-IOT-NM-1CFE`** por DHCP y Remote Server `192.168.10.2` *(corrigiendo el error inicial donde `IoT Monitor` tenía `192.168.25.2`)*. En `Conditions` se crearon 2 reglas: al abrir la puerta se encienden cámara y luz/sirena; al cerrarla se apagan solas. Se gestiona desde el navegador web (`http://192.168.10.2`).
6. **Administración Segura, Hardening y Auditoría:**
   - **SSHv2:** dominio `netcore.local`, usuario `admin` (`privilege 15`, clave `NetcoreAdmin2026`), RSA `1024`, `transport input ssh` en `line vty 0 4`, banner `ACCESO RESTRINGIDO - NETCORE SOLUTIONS`.
   - **Consola Física vs SSHv2:** `Laptop0` conectada por cable azul `Console` (`RS 232` → `R1 Console`) y por red a `SW1 Fa0/6`.
   - **Hardening:** `Port-Security sticky` en `SW1 Fa0/2` y `Fa0/3`, `shutdown` en todos los puertos no usados, `service password-encryption` en los 4 equipos Cisco.
   - **Auditoría:** `NTP` y `Syslog` apuntando a `192.168.10.2` y respaldo `TFTP` (`R1-Netcore-confg`).

---

## 3. Entorno Real: VirtualBox + Ubuntu `Netcore-srv` + Servicios Linux

### 3.1 Máquina Virtual y Comparativa de Sistemas Operativos
- **Host:** Windows 11 (`192.168.100.156/24`) con VirtualBox, MobaXterm, VS Code y Wireshark.
- **VM:** `Netcore-srv` — **Ubuntu 26.04.1 LTS**, Kernel **`Linux 7.0.0-44-generic` (`x86-64`)**, interfaz `enp0s3` en **Adaptador Puente (*Bridged*)** con IP **`192.168.100.157/24`**, usuario `lucero`.
- *Por qué Adaptador Puente y no NAT:* NAT esconde la VM detrás de `10.0.2.15`; en modo Puente la VM obtiene IP real en la misma red local que Windows 11, permitiendo conexión directa por SSH desde MobaXterm, acceso al navegador y captura de paquetes en Wireshark.

| Criterio | Windows 11 (Admin / Soporte / Gerencia) | Ubuntu 26.04.1 LTS (Desarrollo / Servidor) | macOS (Documentado) |
| --- | --- | --- | --- |
| **Kernel** | Windows NT (Híbrido) | Linux `7.0.0-44-generic` (Monolítico) | XNU / Mach + BSD (Híbrido) |
| **Shell** | PowerShell / CMD | Bash (`/bin/bash`) | Zsh (`/bin/zsh`) |
| **Sistema de archivos** | `NTFS` | `ext4` | `APFS` |
| **Gestor de paquetes** | `winget` / `.msi` | `apt` / `.deb` | `Homebrew` / `.dmg` |

### 3.2 Servicios Reales Configurados y Seguridad Linux
1. **OpenSSH Server (`:22`):** Banner legal en `/etc/issue.net` (`ACCESO RESTRINGIDO - NETCORE SOLUTIONS`) cargado vía `/etc/ssh/sshd_config.d/99-netcore.conf`. Administrado remotamente desde MobaXterm en Windows 11.
2. **Nginx (`:80`):** Sirve la portada corporativa en `/var/www/html/index.html` apuntando al Monitor NOC (`:5000`).
3. **vsftpd (`:21` y pasivo `40000:40100/tcp`):** Servidor FTP real con autenticación local (`lucero`), `chroot_local_user=YES` y permisos de escritura.
4. **Firewall `UFW`:** Política `default deny incoming` y `default allow outgoing`, permitiendo únicamente `22/tcp` (SSH), `80/tcp` (Nginx), `21/tcp` y `40000:40100/tcp` (FTP), y `5000/tcp` (Dashboard Python).
5. **Permisos y Almacenamiento (`/opt/netcore`):** Propiedad asignada a `lucero:lucero` y permisos `chmod 750` (solo dueño y grupo acceden).
6. **Respaldos Automáticos (`cron` + `pg_dump`):** Script `/opt/netcore/backup_pg.sh` (`chmod 700`) que exporta `netcore_db` comprimido en `.sql.gz` dentro de `/opt/netcore/backups`, elimina backups mayores a 7 días y corre todos los días a las `02:00 AM` vía `crontab`.

---

## 4. Base de Datos PostgreSQL, Backend Flask y Frontend NOC

### 4.1 Por qué PostgreSQL en lugar de SQLite u Oracle
- **SQLite** es un archivo local sin usuarios, roles ni concurrencia real de red.
- **Oracle Database** requiere varios gigabytes de RAM y emulación pesada en Ubuntu moderno.
- **PostgreSQL** es un motor relacional empresarial real, liviano, nativo en `apt` y usado en producción.
- **Credenciales:** Host `127.0.0.1`, Puerto `5432`, Base `netcore_db`, Usuario `netcore_admin`, Clave `NetcoreDB2026*`.
- **Estructura (`02_postgresql_schema.sql`):**
  - `departamentos`: 6 registros (VLANs `10, 20, 30, 40`, `DMZ 99` y `Laboratorio Real 0`).
  - `nodos`: **42 registros** (los 30 usuarios, infraestructura de Packet Tracer y 4 hosts reales sondeables: `192.168.100.157`, `192.168.100.156`, `192.168.100.1`, `8.8.8.8`).
  - `historial_monitoreo`: registra estado, `latencia_ms`, detalle y fecha de cada ping ICMP.
  - `tickets_soporte`: incidencias ligadas con llave foránea a `nodos(id)`.
  - **`vista_resumen_vlans` (`VIEW`):** agrupa total de nodos, online y latencia promedio por VLAN.

### 4.2 Backend Python (`app.py`) y Servicio `systemd`
- Escrito con **Flask** + **`psycopg2`** (instalados con `python3-flask` y `python3-psycopg2`), usando consultas SQL parametrizadas y validación de IPs mediante `ipaddress.ip_address`.
- Endpoints REST: `/`, `/api/resumen` (incluye estado en vivo `systemctl is-active` de `postgresql`, `ssh`, `nginx` y `vsftpd`), `/api/departamentos`, `/api/nodos` (`GET`/`POST`/`DELETE`), `/api/ping/<id>`, `/api/ping-reales` (ejecuta `ping -c 2 -W 1` real desde Ubuntu), `/api/tickets` (`GET`/`POST`/`PATCH`), `/api/historial` y `/api/exportar.csv`.
- Configurado como servicio permanente **`netcore-monitor.service`** en `/etc/systemd/system/` para arrancar automáticamente al iniciar Ubuntu.

### 4.3 Frontend NOC (`index.html`) y Despliegue On-Premise
- Interfaz sobria estilo consola Linux (`Cockpit` / `tmux` en `#0d1117`, `#161b22`, `#30363d`, `#58a6ff`), organizada en **3 pestañas** (*1. Inventario & ICMP*, *2. Subredes VLSM (SQL)*, *3. Tickets Soporte*), barra superior con indicadores de `systemd` y terminal de salida en tiempo real abajo.
- **Por qué On-Premise en Ubuntu y no GitHub Pages:** GitHub Pages solo sirve archivos estáticos (`HTML/CSS/JS`); no ejecuta Python, PostgreSQL, `ping` ICMP ni servicios de red internos. Desplegar On-Premise en `Netcore-srv` protege el inventario corporativo y permite sondeos reales en la LAN.

---

## 5. Auditoría de Tráfico Real con Wireshark y `tcpdump`

- **`ICMP` y `HTTP` (capturados en interfaz `Wi-Fi` de Windows 11):**
  - `ip.addr == 192.168.100.157 && icmp`: muestra paquetes reales *Echo (ping) Request / Reply* entre `192.168.100.1` / `.156` y `192.168.100.157`.
  - `ip.addr == 192.168.100.157 && http`: muestra cabeceras `GET` y respuestas `HTTP/1.1 200 OK` en texto plano.
- **`SSH` y `FTP` (captura directa en `enp0s3` de Ubuntu):**
  - El driver puente de VirtualBox intercepta parte del tráfico local entre Windows y su propia VM antes de llegar al filtro de Windows, por lo que `SSH` (`port 22`) y `FTP` (`port 21`) se capturan directamente en Ubuntu con `sudo tcpdump -i enp0s3 "port 22 or port 21" -w ~/captura_ssh_ftp.pcapng` y se abren en Wireshark para mostrar tráfico SSH cifrado frente a comandos FTP (`USER`/`PASS`/`LIST`).

---

## 6. Respuestas a las 6 Preguntas Guías del Caso Práctico (SENATI)

1. **Sistemas operativos y máquinas virtuales:** Se mantienen Windows 11 (`NT`, PowerShell/CMD, `NTFS`) en las 20 estaciones de Administración, Soporte y Gerencia, y Ubuntu Linux (`Linux`, Bash, `ext4`) en las 10 de Desarrollo. Como entorno de pruebas se implanta Oracle VirtualBox con `Netcore-srv` (Ubuntu `26.04.1 LTS`, Kernel `7.0.0-44-generic`) en modo puente (`192.168.100.157`), junto a la comparativa con macOS (`XNU`, Zsh, `APFS`).
2. **Organización de red LAN y WLAN:** Arquitectura jerárquica núcleo-acceso (`R1-Netcore` `2811` + `SW1-Core`, `SW2-Acceso`, `SW3-Expansion` `2960`) unidos por troncales `802.1Q` en Gigabit y cableado UTP cobre. Cada departamento en su VLAN; WLAN en VLAN 40 con `WRT300N` como AP (`WPA2-PSK`) y ACL `AISLAR_WIFI`.
3. **Configuración IP y Subnetting:** VLSM sobre `192.168.10.0/24`: VLAN 10 `/26`, VLAN 20 `/26`, VLAN 30 `/27`, VLAN 40 `/27`, WAN `/30` (`200.48.10.0/30`), DMZ `/30` (`172.16.10.0/30`), con DHCP centralizado en `192.168.10.2` e `ip helper-address`.
4. **Protocolos y servicios necesarios:** `TCP/IP`, `DHCP` con relay, `DNS`, `HTTP`, `SMTP`/`POP3`, `FTP`, `SSHv2`, `ICMP`, `TFTP`/`SCCP` (VoIP), `NTP` y `Syslog`.
5. **Modelo cliente-servidor:** `Servidor Netcore` (`192.168.10.2`) en Packet Tracer y `Netcore-srv` (`192.168.100.157`) en Ubuntu centralizan los servicios mientras las 30 estaciones consumen recursos como clientes desde navegador, MobaXterm y terminal.
6. **Seguridad, mantenimiento y monitoreo:** ACLs `AISLAR_WIFI` y `PROTEGER_WAN`, DMZ aislada, `WPA2-PSK`, `Port-Security sticky`, `shutdown` en puertos libres, `SSHv2` con `service password-encryption`, firewall `UFW`, permisos `chmod 750`, backups diarios `cron` + `pg_dump`, monitoreo ICMP en Flask/PostgreSQL, IoT automático y auditoría en Wireshark/`tcpdump`.
