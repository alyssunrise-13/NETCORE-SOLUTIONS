#!/usr/bin/env bash
# ==============================================================================
# 01_instalar_y_seguridad.sh - Configuracion base de Netcore-srv (Ubuntu)
# Ejecutar como usuario con sudo (ej. lucero)
# ==============================================================================
set -e

echo "=== [1/5] Instalando servicios y utilidades de red ==="
sudo apt update
sudo apt install -y openssh-server nginx vsftpd postgresql postgresql-contrib \
    python3-venv python3-pip mtr-tiny traceroute dnsutils tcpdump curl ufw

echo "=== [2/5] Configurando banner legal SSH ==="
echo "ACCESO RESTRINGIDO - NETCORE SOLUTIONS" | sudo tee /etc/issue.net
echo "Banner /etc/issue.net" | sudo tee /etc/ssh/sshd_config.d/99-netcore.conf
sudo sshd -t
sudo systemctl enable --now ssh nginx vsftpd postgresql
sudo systemctl restart ssh

echo "=== [3/5] Configurando servidor FTP (vsftpd) ==="
if [ ! -f /etc/vsftpd.conf.bak ]; then
    sudo cp /etc/vsftpd.conf /etc/vsftpd.conf.bak
fi
sudo tee /etc/vsftpd.conf > /dev/null << 'EOF'
listen=NO
listen_ipv6=YES
anonymous_enable=NO
local_enable=YES
write_enable=YES
local_umask=022
chroot_local_user=YES
allow_writeable_chroot=YES
pasv_enable=YES
pasv_min_port=40000
pasv_max_port=40100
dirmessage_enable=YES
use_localtime=YES
xferlog_enable=YES
connect_from_port_20=YES
secure_chroot_dir=/var/run/vsftpd/empty
pam_service_name=vsftpd
EOF
sudo systemctl restart vsftpd

echo "=== [4/5] Configurando Firewall UFW ==="
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp comment 'SSH Admin'
sudo ufw allow 80/tcp comment 'Nginx Web'
sudo ufw allow 21/tcp comment 'FTP Corporativo'
sudo ufw allow 40000:40100/tcp comment 'FTP Pasivo'
sudo ufw allow 5000/tcp comment 'Dashboard Python Netcore'
sudo ufw --force enable

echo "=== [5/5] Creando carpeta /opt/netcore con permisos ==="
sudo mkdir -p /opt/netcore/backups
sudo chown -R "$USER:$USER" /opt/netcore
chmod 750 /opt/netcore

echo "=== Estado final de puertos y firewall ==="
sudo ufw status verbose
ss -tulnap | grep -E "21|22|80|5432"
