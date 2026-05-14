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

c_red()    { printf '\033[31m%s\033[0m\n' "$*"; }
c_green()  { printf '\033[32m%s\033[0m\n' "$*"; }
c_blue()   { printf '\033[34m%s\033[0m\n' "$*"; }
c_yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
c_dim()    { printf '\033[2m%s\033[0m\n' "$*"; }

fail() { c_red "ERROR: $*"; exit 1; }

# --- preflight: docker ------------------------------------------------------
detect_os() {
  case "$(uname -s)" in
    Linux)  echo "linux"  ;;
    Darwin) echo "macos"  ;;
    *)      echo "other"  ;;
  esac
}

install_docker_linux() {
  c_dim "Installing Docker via https://get.docker.com (Docker's official install script)..."
  curl -fsSL https://get.docker.com | sh
  # On systemd hosts make sure the daemon is up + persistent
  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now docker >/dev/null 2>&1 || true
  fi
}

if ! command -v docker >/dev/null 2>&1; then
  os="$(detect_os)"
  case "$os" in
    linux)
      if [[ $EUID -ne 0 ]]; then
        fail "Docker is not installed. Re-run this script as root to auto-install (e.g. 'sudo bash install.sh'), or install Docker yourself first: https://docs.docker.com/engine/install/"
      fi
      if [[ "${VINE_INSTALL_DOCKER:-}" != "1" ]]; then
        if [[ -r /dev/tty ]]; then
          c_yellow "Docker is not installed."
          printf "Install Docker now via Docker's official get.docker.com script? [y/N] "
          read -r yn < /dev/tty
          [[ "$yn" =~ ^[Yy]$ ]] || fail "Aborted. Install Docker first, then re-run."
        else
          fail "Docker is not installed and no terminal is available for a prompt. Re-run with VINE_INSTALL_DOCKER=1 to auto-install: 'curl ... | VINE_INSTALL_DOCKER=1 bash'"
        fi
      fi
      install_docker_linux
      ;;
    macos)
      fail "Docker is not installed. On macOS, install Docker Desktop manually:
  https://www.docker.com/products/docker-desktop/
After installing, launch Docker.app once (so the daemon is running) and re-run this installer."
      ;;
    *)
      fail "Docker is not installed. See https://docs.docker.com/get-docker/ for install instructions for your OS."
      ;;
  esac
fi

# Daemon reachable?
if ! docker info >/dev/null 2>&1; then
  case "$(detect_os)" in
    macos)
      fail "Docker is installed but the daemon isn't running. Launch Docker.app and wait for the whale icon in the menu bar to settle, then re-run."
      ;;
    linux)
      fail "Docker is installed but the daemon isn't running (or you don't have permission). Try: 'sudo systemctl start docker' — or add yourself to the 'docker' group: 'sudo usermod -aG docker \$USER' then log out/in."
      ;;
    *)
      fail "Docker is installed but the daemon isn't running."
      ;;
  esac
fi

# --- license key ------------------------------------------------------------
if [[ -z "${VINE_LICENSE_KEY:-}" ]]; then
  if [[ -r /dev/tty ]]; then
    echo
    c_blue "Enter your Vine license key (or press Enter to install in unlicensed mode):"
    read -r VINE_LICENSE_KEY < /dev/tty
  fi
fi

if [[ -z "${VINE_LICENSE_KEY:-}" ]]; then
  echo
  c_yellow "No license key provided. Continuing in UNLICENSED mode."
  echo "  To request a license key, email: vinemonitor@aporzio.com"
  echo "  Once you have a key, set it without reinstalling Docker:"
  echo "    docker rm -f vine && curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh | VINE_LICENSE_KEY=your-key bash"
  echo
fi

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
license_env_arg=()
if [[ -n "${VINE_LICENSE_KEY:-}" ]]; then
  license_env_arg=( -e "VINE_LICENSE_KEY=${VINE_LICENSE_KEY}" )
fi
docker run -d \
  --name "$CONTAINER" \
  --restart unless-stopped \
  -p "${APP_PORT}:8088" \
  -p "${VNC_PORT}:6080" \
  -v "${VOLUME}:/data" \
  -e PYTHONUNBUFFERED=1 \
  "${license_env_arg[@]}" \
  "$IMAGE" >/dev/null

# --- done -------------------------------------------------------------------
HOST="$(hostname -f 2>/dev/null || hostname)"
echo
c_green "Vine Monitor is running."
echo "  Dashboard: http://${HOST}:${APP_PORT}"
if [[ -z "${VINE_LICENSE_KEY:-}" ]]; then
  c_yellow "  License:   UNLICENSED — email vinemonitor@aporzio.com to request a key"
fi
echo "  Next:      open the dashboard and click 'Connect Amazon' to sign in via the VNC flow."
echo
c_dim "Logs:      docker logs -f vine"
c_dim "Stop:      docker stop vine"
c_dim "Uninstall: curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | bash"
