#!/usr/bin/env bash
# Run only on an isolated lab host with a fresh JCR instance.
set -euo pipefail
umask 077
mkdir -p jcr-keys
test -s .env || echo "DB_PASSWORD=$(openssl rand -hex 24)" > .env
test -s jcr-keys/master.key || openssl rand -hex 32 > jcr-keys/master.key
# The container runs as UID 1030. The parent directory stays private.
chmod 700 jcr-keys
chmod 644 jcr-keys/master.key
docker compose up -d --wait --wait-timeout 480
echo "Complete JCR setup at http://localhost:18082 (see README.md)"
