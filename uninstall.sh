#!/usr/bin/env bash
# Vine Monitor - uninstaller
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | bash
#
# Removes the `vine` container. Your `vine-data` volume (Amazon session,
# database, license) is kept by default. To also delete the data, run with:
#   curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | PURGE=1 bash

set -euo pipefail

CONTAINER="vine"
VOLUME="vine-data"

c_dim()   { printf '\033[2m%s\033[0m\n' "$*"; }
c_green() { printf '\033[32m%s\033[0m\n' "$*"; }
c_yellow(){ printf '\033[33m%s\033[0m\n' "$*"; }

if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  c_dim "Stopping and removing '$CONTAINER'..."
  docker rm -f "$CONTAINER" >/dev/null
else
  c_dim "No '$CONTAINER' container found."
fi

if [[ "${PURGE:-0}" == "1" ]]; then
  if docker volume inspect "$VOLUME" >/dev/null 2>&1; then
    c_yellow "PURGE=1 set — deleting volume '$VOLUME' (Amazon session + database will be lost)."
    docker volume rm "$VOLUME" >/dev/null
  fi
else
  c_dim "Volume '$VOLUME' preserved. Run again with PURGE=1 to delete data."
fi

c_green "Vine Monitor uninstalled."
