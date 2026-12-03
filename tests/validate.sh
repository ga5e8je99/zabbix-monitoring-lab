#!/usr/bin/env bash
# Offline checks of the repository. Needs python3 with PyYAML (pip install pyyaml). No Zabbix needed.
# It checks the YAML, UUIDs, trigger expressions and compose file. It does NOT prove that Zabbix accepts the
# templates: that was tested separately against a real Zabbix 7.0 server (see README).
# Optional: CHECK_IMAGES=1 also asks the Docker registry whether the image tags exist.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
python3 - <<'PY'
import glob, re, sys, yaml
errors = []
for path in sorted(glob.glob("templates/*.yaml")):
    text = open(path, encoding="utf-8").read()
    doc = yaml.safe_load(text)["zabbix_export"]
    if doc["version"] != "7.0": errors.append(f"{path}: version is not 7.0")
    ids = re.findall(r"uuid: ([0-9a-f]{32})\b", text)
    if len(ids) != len(set(ids)): errors.append(f"{path}: duplicate uuid")
    for i in ids:
        if i[12] != "4" or i[16] not in "89ab": errors.append(f"{path}: uuid {i} is not a valid v4 uuid")
    name = doc["templates"][0]["template"]
    exprs = re.findall(r"expression: '([^']*)'", text)
    if not exprs: errors.append(f"{path}: no trigger expressions found")
    for e in exprs:
        for host in re.findall(r"/([^/,)]+)/", e):
            if host != name: errors.append(f"{path}: expression refers to '{host}', not '{name}'")
    if not doc["templates"][0].get("dashboards"): errors.append(f"{path}: no dashboard")
    print(f"ok  {path}: {len(ids)} uuids, {len(exprs)} expressions")
c = yaml.safe_load(open("docker-compose.yml"))
for svc in ("postgres", "zabbix-server", "zabbix-web", "zabbix-agent"):
    if svc not in c["services"]: errors.append(f"compose: missing service {svc}")
for svc, d in c["services"].items():
    for k, v in (d.get("environment") or {}).items():
        if "PASSWORD" in k and not str(v).startswith("${"): errors.append(f"compose: {svc}.{k} is hard-coded")
print("ok  docker-compose.yml parses, no hard-coded passwords")
if errors:
    print("\n".join("FAIL " + e for e in errors)); sys.exit(1)
PY
if command -v docker >/dev/null 2>&1; then
    POSTGRES_PASSWORD=x docker compose config -q && echo "ok  docker compose config"
else
    echo "skip docker compose config (docker not installed)"
fi
if [ "${CHECK_IMAGES:-0}" = 1 ]; then
    python3 - <<'PY'
import json, re, urllib.request, yaml
c = yaml.safe_load(open("docker-compose.yml"))
for svc, d in c["services"].items():
    repo, tag = d["image"].split(":")
    if "/" not in repo: repo = "library/" + repo
    tok = json.load(urllib.request.urlopen(f"https://auth.docker.io/token?service=registry.docker.io&scope=repository:{repo}:pull"))["token"]
    req = urllib.request.Request(f"https://registry-1.docker.io/v2/{repo}/manifests/{tag}", method="HEAD", headers={
        "Authorization": "Bearer " + tok,
        "Accept": "application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.docker.distribution.manifest.v2+json"})
    print("ok  image exists:", d["image"], urllib.request.urlopen(req).status)
PY
fi
echo "All offline checks passed."
