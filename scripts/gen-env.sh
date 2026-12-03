#!/usr/bin/env bash
# Creates .env with a random database password. Does nothing if .env already exists.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [ -f .env ]; then echo ".env already exists, not changing it."; exit 0; fi
command -v openssl >/dev/null || { echo "openssl is required" >&2; exit 1; }
umask 077
{
    echo "POSTGRES_PASSWORD=$(openssl rand -hex 24)"
    echo "WEB_PORT=8080"
    echo "PHP_TZ=UTC"
} > .env
echo "Created .env (readable by you only). It is ignored by git."
