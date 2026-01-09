#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/.env"

echo "[*] Actualizando paquetes..."
sudo apt-get update -y

echo "[*] Instalando LAMP (Apache, PHP, cliente MySQL)..."
sudo apt-get install -y apache2 php libapache2-mod-php php-mysql git

echo "[*] Habilitando módulos de Apache..."
sudo a2enmod rewrite

FRONTEND_VHOST="/etc/apache2/sites-available/frontend-app.conf"

echo "[*] Creando VirtualHost para la app (frontend)..."
sudo bash -c "cat > ${FRONTEND_VHOST}" <<EOF
<VirtualHost *:80>
    ServerName ${APP_VHOST_DOMAIN}

    DocumentRoot ${APP_DIR}/public

    <Directory ${APP_DIR}/public>
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/frontend_error.log
    CustomLog \${APACHE_LOG_DIR}/frontend_access.log combined
</VirtualHost>
EOF

echo "[*] Deshabilitando sitio por defecto y habilitando sitio frontend..."
sudo a2dissite 000-default.conf || true
sudo a2ensite frontend-app.conf

echo "[*] Creando directorio de la app si no existe..."
sudo mkdir -p "${APP_DIR}"
sudo chown -R ${APACHE_USER}:${APACHE_GROUP} "${APP_DIR}"

echo "[*] Reiniciando Apache..."
sudo systemctl enable apache2
sudo systemctl restart apache2

echo "[OK] LAMP frontend instalado y configurado."
