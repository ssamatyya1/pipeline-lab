#!/usr/bin/env bash
# Run only on an isolated lab host with a fresh JCR instance.
set -euo pipefail
: "${ACCEPT_JCR_EULA:?Set ACCEPT_JCR_EULA=yes after reviewing the JFrog EULA}"
[[ "$ACCEPT_JCR_EULA" == yes ]]
umask 077
mkdir -p jcr-keys
test -s .env || echo "DB_PASSWORD=$(openssl rand -hex 24)" > .env
test -s jcr-keys/master.key || openssl rand -hex 32 > jcr-keys/master.key
# The container runs as UID 1030. The parent directory stays private.
chmod 700 jcr-keys
chmod 644 jcr-keys/master.key
docker compose up -d --wait --wait-timeout 480
base=http://localhost:18081/artifactory
api() {
  curl --fail-with-body -sS -u admin:password "$@"
}
api -X POST "$base/ui/jcr/eula/accept"
create() {
  api -X PUT -H 'Content-Type: application/json' -d "$2" "$base/api/repositories/$1"
}
create docker-ghcr '{"rclass":"remote","packageType":"docker","url":"https://ghcr.io","enableTokenAuthentication":true}'
create docker '{"rclass":"virtual","packageType":"docker","repositories":["docker-ghcr"]}'
for name in docker-staging-local docker-release-local; do
  create "$name" '{"rclass":"local","packageType":"docker"}'
done
echo password | docker login localhost:18081 -u admin --password-stdin
echo password | jf c add pipeline-lab --url=http://localhost:18082 --user=admin --password-stdin --interactive=false --overwrite
jf c use pipeline-lab
jf rt ping
