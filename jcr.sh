#!/usr/bin/env bash
# Для нового изолированного стенда с локальными портами.
set -euo pipefail
[[ ${ACCEPT_JCR_EULA:-no} == yes ]]
docker compose create
conf=/var/opt/jfrog/artifactory/etc/artifactory
docker compose run --rm -T --no-deps --entrypoint sh artifactory -c 'mkdir -p "$1"; cat > "$1/artifactory.config.import.yml"' sh "$conf" <<'YAML'
OnboardingConfiguration:
  repoTypes:
    - docker
YAML
bash stand.sh
base=http://localhost:18081/artifactory
api() { curl --fail-with-body -sS -u admin:password "$@"; }
api "$base/api/system/version"
echo 'JCR EULA'
api -X POST "$base/ui/jcr/eula/accept"
echo 'Docker repositories'
api "$base/api/repositories" | jq -r '.[]|[.key,.type,.packageType]|@tsv'
docker compose exec -T artifactory cat "$conf/artifactory.repository.config.latest.json" > "$RUNNER_TEMP/repos.json"
jq 'keys, (.. | objects | select(.key? | strings | startswith("docker")) | {key,fields:keys})' "$RUNNER_TEMP/repos.json" | head -250
echo 'Создание docker-staging-local'
api -X PUT -H 'Content-Type: application/json' -d '{"rclass":"local","packageType":"docker"}' "$base/api/repositories/docker-staging-local"

