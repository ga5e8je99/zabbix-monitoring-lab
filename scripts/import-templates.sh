#!/usr/bin/env bash
# Imports the templates in ../templates into a running Zabbix 7.0 server through the web API.
#
#   ZABBIX_URL=http://localhost:8080 ZABBIX_API_TOKEN=xxxx ./scripts/import-templates.sh
#   ./scripts/import-templates.sh            # asks for a user name and password instead
#
# Create an API token in the web UI: Users > API tokens. Needs python3 and curl.
# The token or password is read from the environment or typed in; it is never written to a file.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

URL="${ZABBIX_URL:-http://localhost:8080}"
API="$URL/api_jsonrpc.php"
command -v curl >/dev/null || { echo "curl is required" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required" >&2; exit 1; }

TOKEN="${ZABBIX_API_TOKEN:-}"
if [ -z "$TOKEN" ]; then
    read -r -p "Zabbix user: " ZUSER
    read -r -s -p "Zabbix password: " ZPASS; echo
    TOKEN="$(ZUSER="$ZUSER" ZPASS="$ZPASS" python3 - "$API" <<'PY'
import json, os, sys, urllib.request
req = urllib.request.Request(sys.argv[1], data=json.dumps({"jsonrpc": "2.0", "method": "user.login",
    "params": {"username": os.environ["ZUSER"], "password": os.environ["ZPASS"]}, "id": 1}).encode(),
    headers={"Content-Type": "application/json-rpc"})
r = json.load(urllib.request.urlopen(req, timeout=30))
if "result" not in r:
    sys.exit("Login failed: " + json.dumps(r.get("error")))
print(r["result"])
PY
)"
fi

for f in templates/*.yaml; do
    echo "Importing $f"
    ZTOKEN="$TOKEN" python3 - "$API" "$f" <<'PY'
import json, os, sys, urllib.request
api, path = sys.argv[1], sys.argv[2]
rules = {k: {"createMissing": True, "updateExisting": True} for k in
         ("template_groups", "templates", "items", "discoveryRules", "triggers", "graphs", "templateDashboards")}
rules.update({"discoveryRules": {"createMissing": True, "updateExisting": True, "deleteMissing": False},
              "templateLinkage": {"createMissing": True}})
body = {"jsonrpc": "2.0", "method": "configuration.import", "id": 1,
        "params": {"format": "yaml", "rules": rules, "source": open(path, encoding="utf-8").read()}}
req = urllib.request.Request(api, data=json.dumps(body).encode(), headers={
    "Content-Type": "application/json-rpc", "Authorization": "Bearer " + os.environ["ZTOKEN"]})
r = json.load(urllib.request.urlopen(req, timeout=120))
if "error" in r:
    sys.exit("Import failed: " + json.dumps(r["error"]))
print("  OK")
PY
done
echo "Done. Link the templates to hosts in Data collection > Hosts."
