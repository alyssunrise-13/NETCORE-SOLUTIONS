# ==============================================================================
# abrir_netcore.ps1 - Atajos de terminal para Windows PowerShell
# Cargar con:
#   . "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE\proyecto-netcore\abrir_netcore.ps1"
# ==============================================================================

$global:NETCORE_IP   = "192.168.100.157"
$global:NETCORE_USER = "lucero"
$global:NETCORE_DIR  = "C:\Users\Lucero Alyssa\Downloads\ENTREGABLE"
$global:NETCORE_PROJ = "$global:NETCORE_DIR\proyecto-netcore"

function netcore-web     { Start-Process "http://$global:NETCORE_IP" }
function netcore-noc     { Start-Process "http://$($global:NETCORE_IP):5000" }
function netcore-carpeta { explorer.exe $global:NETCORE_DIR }
function netcore-todo    { netcore-web; netcore-noc; netcore-carpeta }
function netcore-ssh     { ssh "$global:NETCORE_USER@$global:NETCORE_IP" }
function netcore-ftp     { ftp $global:NETCORE_IP }

function netcore-sql {
    ssh -t "$global:NETCORE_USER@$global:NETCORE_IP" "PGPASSWORD='NetcoreDB2026*' psql -h 127.0.0.1 -U netcore_admin -d netcore_db"
}

function netcore-estado {
    foreach ($p in 21, 22, 80, 5000) {
        $ok = Test-NetConnection -ComputerName $global:NETCORE_IP -Port $p -InformationLevel Quiet
        Write-Host ("Puerto {0,-4} -> {1}" -f $p, $(if ($ok) { "ABIERTO" } else { "CERRADO" }))
    }
    curl.exe -s "http://$($global:NETCORE_IP):5000/api/resumen"
    Write-Host ""
}

function netcore-sync {
    scp -r "$global:NETCORE_PROJ" "$global:NETCORE_USER@$($global:NETCORE_IP):/home/$global:NETCORE_USER/"
    ssh -t "$global:NETCORE_USER@$global:NETCORE_IP" "cd ~/proyecto-netcore/ubuntu-server && sed -i 's/\r$//' *.sh && chmod +x *.sh && sudo mkdir -p /opt/netcore/entregable && sudo cp -r ~/proyecto-netcore/* /opt/netcore/entregable/ && sudo chown -R lucero:lucero /opt/netcore && ./05_instalar_atajos_terminal.sh && ./04_desplegar_app_y_servicios.sh"
}

function netcore-pcap {
    scp "$global:NETCORE_USER@$($global:NETCORE_IP):~/captura_ssh_ftp.pcapng" "$global:NETCORE_DIR\"
    Write-Host "Guardado en $global:NETCORE_DIR\captura_ssh_ftp.pcapng"
}

Write-Host "Atajos cargados: netcore-web | netcore-noc | netcore-ssh | netcore-sql | netcore-ftp | netcore-estado | netcore-sync | netcore-pcap | netcore-carpeta | netcore-todo" -ForegroundColor Cyan
