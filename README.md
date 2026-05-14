# Vine Monitor

Automated Amazon Vine queue monitoring. This repository contains the installer
for the self-hosted version. The application image is pulled from
`ghcr.io/aporzio1/vine-monitor`.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh | bash
```

You'll be prompted for your license key. To install in **unlicensed mode** and
add a key later, just press Enter at the prompt. For unattended installs with
a key:

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh \
  | VINE_LICENSE_KEY=your-key-here bash
```

After the script finishes, open `http://<your-server>:8088` and click
**Connect Amazon** to sign in to Vine through the in-app VNC flow.

### Don't have a license key yet?

Press Enter at the license prompt to install in unlicensed mode. The dashboard
will still come up, but licensed features will be locked. To request a key:

> Email **vinemonitor@aporzio.com**

When you receive a key, set it without reinstalling Docker:

```bash
docker rm -f vine && \
  curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh \
    | VINE_LICENSE_KEY=your-key bash
```

## Requirements

- A Vine Monitor license key
- Outbound network access to `ghcr.io` and `amazon.com`
- Ports `8088` (dashboard) and `6080` (in-app Amazon login) available
- Docker 20.10+ — **the installer will auto-install Docker on Linux** if it isn't already present (using Docker's official `get.docker.com` script). On macOS, install [Docker Desktop](https://www.docker.com/products/docker-desktop/) first and launch it once before running the installer.

### Auto-install Docker on Linux

If Docker isn't present, the installer prompts before installing. For unattended runs, pre-accept:

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh \
  | sudo VINE_INSTALL_DOCKER=1 VINE_LICENSE_KEY=your-key-here bash
```

Linux Docker auto-install requires running the script as root (`sudo`).

## Audit before piping to bash

Best practice: open the script in your browser and read it first.

- [install.sh](./install.sh)
- [uninstall.sh](./uninstall.sh)

## Manual install (no installer script)

```bash
docker volume create vine-data
docker run -d \
  --name vine \
  --restart unless-stopped \
  -p 8088:8088 \
  -p 6080:6080 \
  -v vine-data:/data \
  -e PYTHONUNBUFFERED=1 \
  -e VINE_LICENSE_KEY=your-key-here \
  ghcr.io/aporzio1/vine-monitor:latest
```

## Compose install

Prefer Docker Compose? See [docker-compose.yml](./docker-compose.yml).

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/docker-compose.yml -o docker-compose.yml
echo "VINE_LICENSE_KEY=your-key-here" > .env
docker compose up -d
```

## Upgrade

Re-run the installer. It stops the existing container, pulls the latest image,
and starts a new container. Your data volume is preserved.

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/install.sh | bash
```

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | bash
```

The data volume is kept by default. To also delete your Amazon session and
database:

```bash
curl -fsSL https://raw.githubusercontent.com/aporzio1/vine/main/uninstall.sh | PURGE=1 bash
```

## Troubleshooting

| Symptom | Fix |
|---|---|
| `Cannot connect to the Docker daemon` | Start Docker Desktop, or on Linux: `sudo systemctl start docker` and add yourself to the `docker` group. |
| `manifest unknown` / `denied` when pulling | The GHCR package is not yet public. Contact support. |
| Dashboard reachable but Amazon login won't open | Confirm port `6080` is open between your browser and the server. |
| License rejected | Confirm `VINE_LICENSE_KEY` is set on the container: `docker exec vine env \| grep VINE_LICENSE_KEY`. |

## Support

- License + billing questions: contact support
- Bug reports: file an issue on this repository
