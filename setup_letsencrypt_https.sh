#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/.env"

echo "[*] Instalando Certbot para Apache..."
sudo apt-get update -y
sudo apt-get install -y certbot python3-certbot-apache

STAGING_FLAG=""
if [ "${LE_STAGING}" = "true" ]; then
  STAGING_FLAG="--staging"
fi

echo "[*] Solicitando certificado Let’s Encrypt para ${LE_DOMAIN}..."
sudo certbot --apache \
  -d "${LE_DOMAIN}" \
  --email "${LE_EMAIL}" \
  --agree-tos \
  --non-interactive \
  ${STAGING_FLAG}

echo "[*] Probando renovación automática..."
sudo certbot renew --dry-run

echo "[OK] Certificado SSL/TLS configurado en Apache (balanceador)."
