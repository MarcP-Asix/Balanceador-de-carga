#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/.env"

echo "[*] Clonando/actualizando repositorio de la aplicación en ${APP_DIR}..."

if [ ! -d "${APP_DIR}/.git" ]; then
  sudo rm -rf "${APP_DIR}" || true
  sudo git clone "${APP_REPO_URL}" "${APP_DIR}"
else
  cd "${APP_DIR}"
  sudo git pull --rebase
fi

echo "[*] Ajustando permisos..."
sudo chown -R ${APACHE_USER}:${APACHE_GROUP} "${APP_DIR}"

# Si la app tiene scripts de instalación/migración, ejecútalos aquí
if [ -f "${APP_DIR}/deploy.sh" ]; then
  echo "[*] Ejecutando script de despliegue propio de la app..."
  cd "${APP_DIR}"
  sudo bash deploy.sh
fi

echo "[*] Reiniciando Apache para aplicar cambios..."
sudo systemctl restart apache2

echo "[OK] Aplicación desplegada correctamente."
