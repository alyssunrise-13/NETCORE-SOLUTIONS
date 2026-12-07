#!/usr/bin/env bash
# ==============================================================================
# 05_instalar_atajos_terminal.sh
# Agrega atajos netcore-* al ~/.bashrc del usuario en Ubuntu (Netcore-srv)
# ==============================================================================
set -e

MARKER="# >>> NETCORE SOLUTIONS ATAJOS >>>"
END_MARKER="# <<< NETCORE SOLUTIONS ATAJOS <<<"

# Limpiar bloque anterior si ya existia
sed -i "/$MARKER/,/$END_MARKER/d" ~/.bashrc

cat << 'EOF' >> ~/.bashrc
# >>> NETCORE SOLUTIONS ATAJOS >>>
alias netcore-estado='sudo systemctl is-active ssh nginx vsftpd postgresql netcore-monitor && ss -tulnap | grep -E "21|22|80|5000|5432"'
alias netcore-sql="PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db"
alias netcore-vlans="PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c 'SELECT * FROM vista_resumen_vlans;'"
alias netcore-nodos="PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db -c 'SELECT hostname, ip_vlsm, sistema_operativo, estado, latencia_ms FROM nodos WHERE es_real = TRUE;'"
alias netcore-vivo='bash ~/proyecto-netcore/ubuntu-server/03_comandos_evidencia_vivo.sh'
alias netcore-web='curl -I http://localhost && curl -s http://localhost:5000/api/resumen | head -c 300 && echo ""'
alias netcore-backup='/opt/netcore/backup_pg.sh && ls -lh /opt/netcore/backups'
alias netcore-logs='sudo journalctl -u netcore-monitor -n 25 --no-pager'
alias netcore-tcpdump='sudo tcpdump -i enp0s3 icmp or port 22 -nn -c 10'
alias netcore-pcap='sudo tcpdump -i enp0s3 "port 22 or port 21" -w ~/captura_ssh_ftp.pcapng'
alias netcore-restart='sudo systemctl restart postgresql nginx vsftpd netcore-monitor && sudo systemctl is-active postgresql nginx vsftpd netcore-monitor'
alias netcore-ayuda='echo "Comandos: netcore-estado | netcore-sql | netcore-vlans | netcore-nodos | netcore-vivo | netcore-web | netcore-backup | netcore-logs | netcore-tcpdump | netcore-pcap | netcore-restart"'
# <<< NETCORE SOLUTIONS ATAJOS <<<
EOF

echo "Atajos instalados en ~/.bashrc. Ejecuta: source ~/.bashrc && netcore-ayuda"
