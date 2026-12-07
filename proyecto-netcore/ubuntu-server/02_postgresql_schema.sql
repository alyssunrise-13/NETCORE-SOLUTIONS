CREATE TABLE IF NOT EXISTS departamentos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL UNIQUE,
    vlan_id INT NOT NULL,
    subred_vlsm VARCHAR(30) NOT NULL,
    mascara VARCHAR(20) NOT NULL,
    gateway VARCHAR(20) NOT NULL
);

CREATE TABLE IF NOT EXISTS nodos (
    id SERIAL PRIMARY KEY,
    hostname VARCHAR(80) NOT NULL UNIQUE,
    departamento_id INT REFERENCES departamentos(id) ON DELETE SET NULL,
    ip_vlsm VARCHAR(20) NOT NULL,
    sistema_operativo VARCHAR(40) NOT NULL,
    rol VARCHAR(50) NOT NULL,
    es_real BOOLEAN DEFAULT FALSE,
    estado VARCHAR(20) DEFAULT 'Simulado PT',
    latencia_ms NUMERIC(6,2),
    ultimo_chequeo TIMESTAMP
);

ALTER TABLE nodos ADD COLUMN IF NOT EXISTS es_real BOOLEAN DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS historial_monitoreo (
    id SERIAL PRIMARY KEY,
    nodo_id INT REFERENCES nodos(id) ON DELETE CASCADE,
    estado VARCHAR(20) NOT NULL,
    latencia_ms NUMERIC(6,2),
    detalle VARCHAR(120),
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE historial_monitoreo ADD COLUMN IF NOT EXISTS detalle VARCHAR(120);

CREATE TABLE IF NOT EXISTS tickets_soporte (
    id SERIAL PRIMARY KEY,
    nodo_id INT REFERENCES nodos(id) ON DELETE CASCADE,
    titulo VARCHAR(120) NOT NULL,
    prioridad VARCHAR(20) NOT NULL DEFAULT 'Media',
    estado VARCHAR(20) NOT NULL DEFAULT 'Abierto',
    creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE VIEW vista_resumen_vlans AS
SELECT
    d.vlan_id,
    d.nombre AS departamento,
    d.subred_vlsm,
    d.gateway,
    COUNT(n.id) AS total_nodos,
    SUM(CASE WHEN n.estado = 'Online' THEN 1 ELSE 0 END) AS nodos_online,
    ROUND(AVG(n.latencia_ms), 2) AS latencia_promedio_ms
FROM departamentos d
LEFT JOIN nodos n ON n.departamento_id = d.id
GROUP BY d.id, d.vlan_id, d.nombre, d.subred_vlsm, d.gateway
ORDER BY d.vlan_id;

INSERT INTO departamentos (nombre, vlan_id, subred_vlsm, mascara, gateway) VALUES
('Administracion y Servidores', 10, '192.168.10.0/26',   '255.255.255.192', '192.168.10.1'),
('Desarrollo de Software',      20, '192.168.10.64/26',  '255.255.255.192', '192.168.10.65'),
('Soporte Tecnico',             30, '192.168.10.128/27', '255.255.255.224', '192.168.10.129'),
('Gerencia y WLAN Invitados',   40, '192.168.10.160/27', '255.255.255.224', '192.168.10.161'),
('Zona Desmilitarizada (DMZ)',  99, '172.16.10.0/30',    '255.255.255.252', '172.16.10.1'),
('Laboratorio Real VirtualBox',  0, '192.168.100.0/24',  '255.255.255.0',   '192.168.100.1')
ON CONFLICT (nombre) DO NOTHING;

INSERT INTO nodos (hostname, departamento_id, ip_vlsm, sistema_operativo, rol, es_real, estado) VALUES
('Netcore-srv (Ubuntu VM)', (SELECT id FROM departamentos WHERE vlan_id = 0), '192.168.100.157', 'Ubuntu 26.04 LTS', 'Servidor Linux Real', TRUE, 'Online'),
('Host-Windows11-Admin',    (SELECT id FROM departamentos WHERE vlan_id = 0), '192.168.100.156', 'Windows 11',       'Cliente MobaXterm',   TRUE, 'Pendiente'),
('Gateway-Router-Real',     (SELECT id FROM departamentos WHERE vlan_id = 0), '192.168.100.1',   'Router LAN',       'Gateway VirtualBox',  TRUE, 'Pendiente'),
('Internet-DNS-Real',       (SELECT id FROM departamentos WHERE vlan_id = 0), '8.8.8.8',         'DNS Publico',      'Prueba Salida WAN',   TRUE, 'Pendiente'),

-- Infraestructura Packet Tracer
('R1-Netcore',       (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.1',   'Cisco IOS 2811',  'Router / Central VoIP', FALSE, 'Simulado PT'),
('Servidor-Netcore', (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.2',   'Server-PT',       'DHCP/DNS/Mail/FTP/IoT', FALSE, 'Simulado PT'),
('Impresora-Admin',  (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.5',   'Printer-PT',      'Impresora Red',         FALSE, 'Simulado PT'),
('Tel-Recepcion',    (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.40',  'Cisco IP 7960',   'VoIP Anexo 1001',       FALSE, 'Simulado PT'),
('Tel-Soporte',      (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.41',  'Cisco IP 7960',   'VoIP Anexo 1002',       FALSE, 'Simulado PT'),
('PT-Webcam',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.42',  'IoT Device',      'Camara Cuarto Serv.',   FALSE, 'Simulado PT'),
('PT-Door',          (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.43',  'IoT Device',      'Puerta Cuarto Serv.',   FALSE, 'Simulado PT'),
('Servidor-DMZ-Web', (SELECT id FROM departamentos WHERE vlan_id = 99), '172.16.10.2',    'Server-PT',       'Web www.netcore.com',   FALSE, 'Simulado PT'),

-- VLAN 10: 10 usuarios Administracion (Windows 11)
('PC-Administracion', (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.44', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-02',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.45', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-03',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.46', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-04',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.47', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-05',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.48', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-06',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.49', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-07',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.50', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-08',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.51', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('ADM-WIN-09',        (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.52', 'Windows 11', 'Estacion Admin', FALSE, 'Simulado PT'),
('Laptop-Admin-Cons', (SELECT id FROM departamentos WHERE vlan_id = 10), '192.168.10.53', 'Windows 11', 'Consola & Admin', FALSE, 'Simulado PT'),

-- VLAN 20: 12 usuarios Desarrollo (10 Ubuntu Linux + 2 Windows 11)
('PC-Desarrollo', (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.70', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-02',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.71', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-03',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.72', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-04',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.73', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-05',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.74', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-06',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.75', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-07',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.76', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-08',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.77', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-09',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.78', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-UBU-10',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.79', 'Ubuntu Linux', 'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-WIN-11',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.80', 'Windows 11',   'Estacion Dev', FALSE, 'Simulado PT'),
('DEV-WIN-12',    (SELECT id FROM departamentos WHERE vlan_id = 20), '192.168.10.81', 'Windows 11',   'Estacion Dev', FALSE, 'Simulado PT'),

-- VLAN 30: 5 usuarios Soporte Tecnico (Windows 11)
('PC-Soporte', (SELECT id FROM departamentos WHERE vlan_id = 30), '192.168.10.135', 'Windows 11', 'Mesa de Ayuda', FALSE, 'Simulado PT'),
('SOP-WIN-02', (SELECT id FROM departamentos WHERE vlan_id = 30), '192.168.10.136', 'Windows 11', 'Mesa de Ayuda', FALSE, 'Simulado PT'),
('SOP-WIN-03', (SELECT id FROM departamentos WHERE vlan_id = 30), '192.168.10.137', 'Windows 11', 'Mesa de Ayuda', FALSE, 'Simulado PT'),
('SOP-WIN-04', (SELECT id FROM departamentos WHERE vlan_id = 30), '192.168.10.138', 'Windows 11', 'Mesa de Ayuda', FALSE, 'Simulado PT'),
('SOP-WIN-05', (SELECT id FROM departamentos WHERE vlan_id = 30), '192.168.10.139', 'Windows 11', 'Mesa de Ayuda', FALSE, 'Simulado PT'),

-- VLAN 40: 3 usuarios Gerencia / WLAN (Windows 11)
('GER-LAPTOP-01',      (SELECT id FROM departamentos WHERE vlan_id = 40), '192.168.10.165', 'Windows 11', 'Gerencia Wi-Fi', FALSE, 'Simulado PT'),
('GER-LAPTOP-02',      (SELECT id FROM departamentos WHERE vlan_id = 40), '192.168.10.166', 'Windows 11', 'Gerencia Wi-Fi', FALSE, 'Simulado PT'),
('Laptop-Pruebas-WiFi',(SELECT id FROM departamentos WHERE vlan_id = 40), '192.168.10.167', 'Windows 11', 'Pruebas WLAN',   FALSE, 'Simulado PT')
ON CONFLICT (hostname) DO NOTHING;

INSERT INTO tickets_soporte (nodo_id, titulo, prioridad, estado)
SELECT id, 'Verificar reglas ACL AISLAR_WIFI y salida a DMZ', 'Alta', 'Resuelto'
FROM nodos WHERE hostname = 'Laptop-Pruebas-WiFi'
AND NOT EXISTS (SELECT 1 FROM tickets_soporte WHERE titulo = 'Verificar reglas ACL AISLAR_WIFI y salida a DMZ');

INSERT INTO tickets_soporte (nodo_id, titulo, prioridad, estado)
SELECT id, 'Monitoreo continuo ICMP y respaldo diario PostgreSQL', 'Media', 'Abierto'
FROM nodos WHERE hostname = 'Netcore-srv (Ubuntu VM)'
AND NOT EXISTS (SELECT 1 FROM tickets_soporte WHERE titulo = 'Monitoreo continuo ICMP y respaldo diario PostgreSQL');
