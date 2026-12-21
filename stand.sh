#!/usr/bin/env bash
# Запуск на отдельном учебном хосте с новой установкой JCR.
set -euo pipefail
umask 077
mkdir -p jcr-keys
test -s .env || echo "DB_PASSWORD=$(openssl rand -hex 24)" > .env
test -s jcr-keys/master.key || openssl rand -hex 32 > jcr-keys/master.key
# Ключ читает пользователь контейнера с UID 1030. Доступ к каталогу закрыт.
chmod 700 jcr-keys
chmod 644 jcr-keys/master.key
docker compose up -d --wait --wait-timeout 480
echo "Complete JCR setup at http://localhost:18082 (see README.md)"
