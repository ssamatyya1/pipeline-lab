import json
import sys

# Используем только шаблоны Docker, созданные самим JCR на новом стенде.
cfg = json.load(sys.stdin)


def rename(item, old, new):
    return json.loads(json.dumps(item).replace(old, new))


def select(items, name):
    return items[name] if isinstance(items, dict) else next(
        item for item in items if item["key"] == name
    )


def group(items, *repos):
    if isinstance(items, dict):
        return {r["key"]: r for r in repos}
    return list(repos)


def configure(item):
    if isinstance(item, list):
        for v in item:
            configure(v)
    if isinstance(item, dict):
        for k, v in item.items():
            if k.lower() == "url":
                item[k] = "https://ghcr.io"
            elif k.lower() in ["enabletokenauthentication", "tokenauthentication", "tokenauthenticationenabled"]:
                item[k] = True
            elif k.lower() == "registryurl":
                item[k] = "https://ghcr.io"
            elif isinstance(v, str) and ("docker.io" in v or "docker.com" in v):
                item[k] = "https://ghcr.io"
            else:
                configure(v)


local = cfg["localRepoConfigs"]
template = select(local, "docker-local")
cfg["localRepoConfigs"] = group(local, *[
    rename(template, "docker-local", "docker-" + stage + "-local")
    for stage in ["staging", "release"]
])
cfg = rename(cfg, "docker-remote", "docker-ghcr")
cfg = rename(cfg, "docker-local", "docker-staging-local")
configure(cfg["remoteRepoConfigs"])
json.dump(cfg, sys.stdout)

