#!/usr/bin/env bash
set -euo pipefail

# Cargar variables
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/.env"

echo "[*] Actualizando paquetes..."
sudo apt-get update -y

echo "[*] Instalando Apache y módulos de proxy/balanceo..."
sudo apt-get install -y apache2 libapache2-mod-proxy-html

echo "[*] Habilitando módulos necesarios..."
sudo a2enmod proxy proxy_http proxy_balancer lbmethod_byrequests headers ssl

LB_CONF="/etc/apache2/sites-available/000-lb.conf"

echo "[*] Creando configuración de Apache como balanceador..."
sudo bash -c "cat > ${LB_CONF}" <<EOF
<VirtualHost *:80>
    ServerName ${LB_DOMAIN}

    # Redirección opcional a HTTPS (se completará tras Let’s Encrypt)
    RewriteEngine On
    RewriteCond %{HTTPS} off
    RewriteRule ^/(.*)$ https://%{HTTP_HOST}/\$1 [R=301,L]

    ProxyPreserveHost On

    <Proxy "balancer://frontend_cluster">
        BalancerMember http://${FRONTEND_1_IP}
        BalancerMember http://${FRONTEND_2_IP}
        ProxySet lbmethod=byrequests
    </Proxy>

    ProxyPass "/" "balancer://frontend_cluster/"
    ProxyPassReverse "/" "balancer://frontend_cluster/"

    ErrorLog \${APACHE_LOG_DIR}/lb_error.log
    CustomLog \${APACHE_LOG_DIR}/lb_access.log combined
</VirtualHost>
EOF

echo "[*] Deshabilitando sitio por defecto y habilitando balanceador..."
sudo a2dissite 000-default.conf || true
sudo a2ensite 000-lb.conf

echo "[*] Reiniciando Apache..."
sudo systemctl enable apache2
sudo systemctl restart apache2

echo "[OK] Balanceador de carga Apache instalado y configurado."
