#!/usr/bin/env bash
set -euo pipefail
version=${1:?Укажите версию в формате 1.0.0}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
registry=localhost:18081
source="$registry/docker/ssamatyya1/pipeline-lab:$version"
stage="$registry/docker-staging-local/pipeline-lab:$version"
docker pull "$source"
docker tag "$source" "$stage"
docker push "$stage"
docker run -d --rm --name lab-check -p 127.0.0.1:18000:8000 "$stage"
trap 'docker stop lab-check' EXIT
curl -fsS --retry 5 --retry-all-errors localhost:18000/health | jq -e '.status=="ok"'
curl -fsS localhost:18000/ | jq -e --arg v "$version" '.version==$v'
jf rt docker-promote pipeline-lab docker-staging-local docker-release-local --source-tag="$version" --copy
jf rt s "docker-release-local/pipeline-lab/$version/manifest.json"
docker pull "$registry/docker-release-local/pipeline-lab:$version"
test "$(docker inspect -f '{{.Id}}' "$stage")" = "$(docker inspect -f '{{.Id}}' "$registry/docker-release-local/pipeline-lab:$version")"
