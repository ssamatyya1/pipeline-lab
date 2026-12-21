#!/usr/bin/env bash
set -euo pipefail
export VERSION=${1:?Укажите версию в формате 1.0.0}
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
compose=(docker compose -f docker-compose.deploy.yml)
SECONDS=0
"${compose[@]}" pull
"${compose[@]}" up -d --no-build --wait --wait-timeout 60
"${compose[@]}" ps
curl -fsS localhost:8080/health | tee /dev/stderr | jq -e '.status == "ok"'
curl -fsS localhost:8080/ | tee /dev/stderr | jq -e --arg v "$VERSION" '.version == $v'
echo "deploy $VERSION in $SECONDS s"
