#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/.env"

echo "[*] Actualizando paquetes..."
sudo apt-get update -y

echo "[*] Instalando LAMP backend (Apache, PHP, MySQL/MariaDB)..."
sudo apt-get install -y apache2 php libapache2-mod-php php-mysql mariadb-server

echo "[*] Habilitando módulos de Apache..."
sudo a2enmod rewrite

BACKEND_VHOST="/etc/apache2/sites-available/backend-api.conf"

echo "[*] Creando VirtualHost para API/backend..."
sudo bash -c "cat > ${BACKEND_VHOST}" <<EOF
<VirtualHost *:80>
    ServerName backend.${LB_DOMAIN}

    DocumentRoot /var/www/backend/public

    <Directory /var/www/backend/public>
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/backend_error.log
    CustomLog \${APACHE_LOG_DIR}/backend_access.log combined
</VirtualHost>
EOF

echo "[*] Deshabilitando sitio por defecto y habilitando backend..."
sudo a2dissite 000-default.conf || true
sudo a2ensite backend-api.conf

echo "[*] Configurando base de datos..."
sudo systemctl enable mariadb
sudo systemctl start mariadb

# Crear DB, usuario y permisos
sudo mysql <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;

CREATE DATABASE IF NOT EXISTS \`${DB_APP_NAME}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS '${DB_APP_USER}'@'%' IDENTIFIED BY '${DB_APP_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${DB_APP_NAME}\`.* TO '${DB_APP_USER}'@'%';
FLUSH PRIVILEGES;
EOF

echo "[*] Ajustando permisos de directorio backend..."
sudo mkdir -p /var/www/backend
sudo chown -R ${APACHE_USER}:${APACHE_GROUP} /var/www/backend

echo "[*] Reiniciando Apache..."
sudo systemctl enable apache2
sudo systemctl restart apache2

echo "[OK] LAMP backend instalado y configurado."
