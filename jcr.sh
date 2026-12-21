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
api "$base/api/system/version" | jq .version
echo 'JCR EULA'
api -X POST "$base/ui/jcr/eula/accept"
echo 'Docker repositories'
api "$base/api/repositories" | jq -r '.[]|[.key,.type,.packageType]|@tsv'
docker compose exec -T artifactory cat "$conf/artifactory.repository.config.latest.json" | python3 configure.py > "$RUNNER_TEMP/repos.json"
jq '.. | objects | to_entries[] | select(.key|test("^(key|url|repositories|enableTokenAuthentication|registryUrl)$";"i"))' "$RUNNER_TEMP/repos.json"
docker compose exec -T artifactory sh -c 'cd "$1"; cp artifactory.config.latest.xml artifactory.config.import.xml; cat > artifactory.repository.config.import.json' sh "$conf" < "$RUNNER_TEMP/repos.json"
docker compose restart artifactory
docker compose up -d --wait --wait-timeout 420
api "$base/api/repositories" | jq -r '.[]|[.key,.type,.packageType]|@tsv'
echo password | docker login localhost:18081 -u admin --password-stdin
echo password | jf c add pipeline-lab --url=http://localhost:18082 --user=admin --password-stdin --interactive=false --overwrite
jf c use pipeline-lab
jf rt ping

