#!/usr/bin/env bash
# ==============================================================================
# 03_comandos_evidencia_vivo.sh - Comandos para ejecutar en vivo en sustentacion
# ==============================================================================

echo "=== 1. IDENTIFICACION DEL SISTEMA, KERNEL Y SHELL ==="
hostnamectl
uname -a
cat /proc/version
echo "Shell actual: $SHELL"
ps -p $$

echo "=== 2. MODULOS DEL KERNEL, SISTEMA DE ARCHIVOS Y MEMORIA ==="
lsmod | grep -E "e1000|vbox|ext4" || true
df -hT /
free -h

echo "=== 3. RED AVANZADA, TABLA ARP Y SOCKETS ABIERTOS ==="
ip -br -c addr
ip -c route
ip neigh show
ss -tulnap

echo "=== 4. RESOLUCION DNS Y TRAZA DE RUTA A INTERNET ==="
dig google.com +stats | tail -n 15
mtr -n -r -c 5 8.8.8.8

echo "=== 5. ESTADO DE SERVICIOS Y FIREWALL ==="
systemctl is-active ssh nginx vsftpd postgresql
sudo ufw status verbose

echo "=== 6. PRUEBA DE CAPTURA EN CONSOLA (descomentar en vivo) ==="
echo "Ejecuta: sudo tcpdump -i enp0s3 icmp or port 22 -nn -c 6"
