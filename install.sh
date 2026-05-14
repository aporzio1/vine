#!/usr/bin/env bash
# Vine Monitor - one-line installer
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh | bash
#
# Non-interactive (recommended for CI / scripted installs):
#   curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh \
#     | VINE_LICENSE_KEY=your-key-here bash
#
# Re-run safely — the script stops + removes any prior `vine` container before
# starting the new one. The `vine-data` volume (which holds your Amazon session
# and database) is preserved.

set -euo pipefail

IMAGE="ghcr.io/aporzio1/vine-monitor:latest"
CONTAINER="vine"
VOLUME="vine-data"
APP_PORT="${VINE_APP_PORT:-8088}"
VNC_PORT="${VINE_VNC_PORT:-6080}"

c_red()   { printf '\033[31m%s\033[0m\n' "$*"; }
c_green() { printf '\033[32m%s\033[0m\n' "$*"; }
c_blue()  { printf '\033[34m%s\033[0m\n' "$*"; }
c_dim()   { printf '\033[2m%s\033[0m\n' "$*"; }

fail() { c_red "ERROR: $*"; exit 1; }

# --- preflight --------------------------------------------------------------
command -v docker >/dev/null 2>&1 \
  || fail "Docker is not installed. Get it at https://docs.docker.com/get-docker/"

docker info >/dev/null 2>&1 \
  || fail "Docker is installed but the daemon isn't running (or you don't have permission). Start Docker Desktop, or add yourself to the 'docker' group: 'sudo usermod -aG docker \$USER' and log out/in."

# --- license key ------------------------------------------------------------
if [[ -z "${VINE_LICENSE_KEY:-}" ]]; then
  if [[ -t 0 ]]; then
    echo
    c_blue "Enter your Vine license key (or press Ctrl-C to abort):"
    read -r VINE_LICENSE_KEY
  else
    fail "VINE_LICENSE_KEY is not set. Re-run with: VINE_LICENSE_KEY=your-key bash install.sh"
  fi
fi
[[ -n "${VINE_LICENSE_KEY:-}" ]] || fail "License key is empty."

# --- clean prior install ----------------------------------------------------
if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER"; then
  c_dim "Removing existing '$CONTAINER' container..."
  docker rm -f "$CONTAINER" >/dev/null
fi

# --- volume -----------------------------------------------------------------
if ! docker volume inspect "$VOLUME" >/dev/null 2>&1; then
  c_dim "Creating volume '$VOLUME'..."
  docker volume create "$VOLUME" >/dev/null
fi

# --- pull image -------------------------------------------------------------
c_dim "Pulling $IMAGE..."
docker pull "$IMAGE" >/dev/null

# --- run --------------------------------------------------------------------
c_dim "Starting '$CONTAINER'..."
docker run -d \
  --name "$CONTAINER" \
  --restart unless-stopped \
  -p "${APP_PORT}:8088" \
  -p "${VNC_PORT}:6080" \
  -v "${VOLUME}:/data" \
  -e PYTHONUNBUFFERED=1 \
  -e "VINE_LICENSE_KEY=${VINE_LICENSE_KEY}" \
  "$IMAGE" >/dev/null

# --- done -------------------------------------------------------------------
HOST="$(hostname -f 2>/dev/null || hostname)"
echo
c_green "Vine Monitor is running."
echo "  Dashboard: http://${HOST}:${APP_PORT}"
echo "  Next:      open the dashboard and click 'Connect Amazon' to sign in via the VNC flow."
echo
c_dim "Logs:      docker logs -f vine"
c_dim "Stop:      docker stop vine"
c_dim "Uninstall: curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | bash"
