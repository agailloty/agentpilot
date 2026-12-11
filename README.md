# AgentPilot

Control the CLI coding agents installed on your homelab machines (Copilot CLI, Antigravity CLI, Mistral CLI) from your phone or laptop over LAN or Tailscale.

- **Server** (Docker) — serves the web UI, REST API, and WebSocket hub.
- **Runner** (single binary, Linux / Windows) — runs on each machine with your CLI agents and connects outbound to the server (no open ports needed).

## Quick Start

### 1. Start the server (Docker Compose)

Download [`docker-compose.yml`](docker-compose.yml) and [`.env.example`](.env.example) (or clone this repo):

```sh
curl -fsSLO https://raw.githubusercontent.com/agailloty/agentpilot/main/docker-compose.yml
curl -fsSLO https://raw.githubusercontent.com/agailloty/agentpilot/main/.env.example
cp .env.example .env
```

Edit `.env` — set your server's Tailscale or LAN IP (never `0.0.0.0`) and generate two secrets with `openssl rand -hex 32`:

```env
AGENTPILOT_BIND_IP=100.64.0.10
AGENTPILOT_PORT=8080
MOBILE_TOKEN=<secret-1>
RUNNER_TOKEN=<secret-2>
```

Start the server:

```sh
docker compose up -d
```

### 2. Install & start the runner

Run on each machine that hosts your CLI agents:

**Linux (amd64 / arm64):**

```sh
curl -fsSL https://raw.githubusercontent.com/agailloty/agentpilot/main/scripts/install-runner.sh | sh
```

**Windows (PowerShell):**

```powershell
irm https://raw.githubusercontent.com/agailloty/agentpilot/main/scripts/install-runner.ps1 | iex
```

Start the runner:

```sh
agentpilot-runner --server http://<SERVER_IP>:8080 --token <RUNNER_TOKEN> --roots ~/projects
```

*(On Windows, pass e.g. `--roots C:\projects`. Multiple roots can be comma-separated.)*

### 3. Open the web UI

Open `http://<SERVER_IP>:8080` in your browser and sign in with `MOBILE_TOKEN`.

To add tokens for more machines or revoke existing ones, open **Settings** in the web UI.

## Upgrading

- **Server**: `docker compose pull && docker compose up -d`
- **Runner**: re-run the install command above (overwrites the binary cleanly). To pin a version, set `AGENTPILOT_VERSION=v0.2.0`.

## Security

- **LAN / Tailscale only** — never expose AgentPilot to the public Internet and never bind `0.0.0.0` on the host.
- **Mandatory Bearer auth** — all `/api/*`, `/ws/*`, and `/healthz` routes require a valid scoped token (`mobile` for the web UI, `runner` for machines). Secrets are stored only as SHA-256 hashes in SQLite.
- **Outbound runner** — `agentpilot-runner` opens no listening socket and never touches your CLI agents' credentials.

## Reference

- Environment variables, `/data` volume, and local Docker builds: [deploy/README.md](deploy/README.md)
- Agent manifests: [docs/AgentManifests/](docs/AgentManifests/)
