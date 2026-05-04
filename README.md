#  Warpgate — Self-Hosted Bastion Host via Docker Compose

> A simple way to run your own **bastion / jump host** for SSH, HTTP, and MySQL —
> no complex VPN setup required, just Docker.

[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)](https://docs.docker.com/compose/)
[![Warpgate](https://img.shields.io/badge/Warpgate-latest-6C47FF)](https://github.com/warp-tech/warpgate)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

##  What is Warpgate?

**Warpgate** is an open-source **smart SSH / HTTP / MySQL bastion host**. It acts as a
secure intermediary between users and target servers: you connect to Warpgate, and it
proxies the connection forward — enforcing access control, recording sessions, and
providing a clean Web Admin UI.

### Key Features

| Feature | Description |
|---|---|
|  **SSH Bastion** | Proxies SSH connections to internal servers |
|  **HTTP/HTTPS Proxy** | Exposes internal web apps without direct internet access |
|  **MySQL Bastion** | Proxies MySQL connections through a secure gateway |
|  **Roles & Users** | Fine-grained access control — who can reach what |
|  **Session Recording** | All SSH sessions are recorded and replayable in the UI |
|  **MFA / OTP** | TOTP support (Google Authenticator compatible) |
| ️ **Web UI** | Browser-based SSH terminal and admin dashboard |
|  **SSO (OIDC)** | Single sign-on via OpenID Connect providers |

---

##  Architecture

```
User
 │
 ├── SSH (port 2222) ──────────────────────────────┐
 │                                                  │
 ├── HTTPS (port 8888) ─────────────  Warpgate  ───┼──► Target Server A  (SSH :22)
 │    └── Admin UI              (Docker Container)  │
 │    └── Web SSH Terminal                          ├──► Target Server B  (HTTP :3000)
 │                                                  │
 └── MySQL (port 3306) ────────────────────────────┘──► MySQL Database   (:3306)
```

**Warpgate never exposes your internal servers directly to the internet.**
You only need to open Warpgate's ports — everything else stays behind it.

---

##  Project Structure

```
warpgate-docker/
├── docker-compose.yml       # Main Docker Compose configuration
├── .env.example             # Environment variable template
├── .gitignore
├── config/
│   └── warpgate.yaml        # Warpgate config: listeners, targets, roles
├── scripts/
│   └── setup.sh             # One-command setup script
└── docs/
    ├── ssh-target.md        # How to add an SSH target
    └── troubleshooting.md   # Common issues and fixes
```

---

##  Quick Start

### Requirements

- **Docker** ≥ 24.x
- **Docker Compose** v2 (`docker compose`, not `docker-compose`)
- Open firewall ports on your server: `2222`, `8888` (and `3306` if MySQL is needed)

### 1. Clone the repository

```bash
git clone https://github.com/<your-username>/warpgate-docker.git
cd warpgate-docker
```

### 2. Configure environment variables

```bash
cp .env.example .env
# Edit .env if you need different ports
```

`.env` contents:

```dotenv
SSH_PORT=2222        # SSH Bastion port
HTTPS_PORT=8888      # Admin UI + Web SSH port
MYSQL_PORT=3306      # MySQL Bastion port
LOG_LEVEL=info       # Logging verbosity
```

> **Note:** `.env` is listed in `.gitignore` — never commit it to your repository.

### 3. Start Warpgate

```bash
# One-command setup:
bash scripts/setup.sh

# Or manually:
docker compose up -d
```

### 4. Create the first admin user

```bash
docker exec -it warpgate warpgate \
  --config /data/warpgate.yaml \
  create-user --username admin --role admin
```

Warpgate will prompt you to set a password interactively.

### 5. Open the Admin UI

Navigate to `https://<your-server-ip>:8888`

> On first visit your browser will warn about a self-signed certificate — this is
> expected. Accept the exception or replace it with a Let's Encrypt certificate.

---

##  Configuration

### `config/warpgate.yaml`

The main configuration file. Controls listeners (ports), the database path, and TLS settings.

```yaml
database_url: sqlite:/data/db   # SQLite DB stored inside the Docker volume

ssh:
  enable: true
  listen: 0.0.0.0:2222

http:
  enable: true
  listen: 0.0.0.0:8888
  certificate: /data/tls/cert.pem   # Auto-generated on first run
  key: /data/tls/key.pem

mysql:
  enable: false   # Enable if you need MySQL proxying
  listen: 0.0.0.0:3306
```

Targets and users are managed via the **Admin UI** or CLI — not in this file.

---

##  User Management

### Create a user

```bash
docker exec -it warpgate warpgate \
  --config /data/warpgate.yaml \
  create-user --username alice --role developers
```

### Add an SSH key to a user

In **Admin UI → Users → alice → Credentials**, paste the user's public key
(e.g. the contents of `~/.ssh/id_ed25519.pub`).

### Roles

Roles are access groups. Each target defines an `allow_roles` list. A user can reach
a target if at least one of their roles is in that list.

---

##  Targets

Targets are created in **Admin UI → Targets → Add**.

### SSH Target

| Field | Example |
|---|---|
| Name | `prod-web` |
| Host | `192.168.1.10` |
| Port | `22` |
| Username | `ubuntu` |
| Roles | `admins`, `developers` |

**Connect as a user:**

```bash
# Warpgate will prompt you to pick from available targets
ssh -p 2222 alice@warpgate@<warpgate-ip>

# Or specify the target directly
ssh -p 2222 alice:prod-web@<warpgate-ip>
```

### HTTP Target

| Field | Example |
|---|---|
| Name | `internal-dashboard` |
| URL | `http://192.168.1.20:3000` |
| Roles | `developers` |

Once added, the app is available through the Warpgate Web UI at:
`https://<warpgate-ip>:8888/targets/internal-dashboard`

### MySQL Target

| Field | Example |
|---|---|
| Name | `production-db` |
| Host | `192.168.1.30` |
| Port | `3306` |
| Roles | `dba` |

**Connect:**

```bash
mysql -h <warpgate-ip> -P 3306 -u alice#production-db -p
```

---

##  Session Recording

All SSH sessions are recorded automatically. Playback is available in:

**Admin UI → Sessions → [select a session] → Play**

Recordings are stored in the `warpgate_data` Docker volume and are accessible to
administrators only.

---

##  Authentication Methods

Warpgate supports multiple methods, configurable per user:

| Method | Description |
|---|---|
| **Password** | Standard password login |
| **Public Key** | SSH public key (recommended) |
| **TOTP / OTP** | Time-based one-time passwords (Google Authenticator) |
| **SSO / OIDC** | Single sign-on via an external identity provider |

For production use, the recommended combination is **SSH Key + TOTP**.

---

##  Useful Commands

```bash
# Start
docker compose up -d

# Stop
docker compose stop

# Stream logs
docker compose logs -f

# Restart
docker compose restart warpgate

# Check status
docker compose ps

# Remove everything (including volume data!)
docker compose down -v
```

### CLI inside the container

```bash
# List all users
docker exec -it warpgate warpgate \
  --config /data/warpgate.yaml list-users

# Reset a user's password
docker exec -it warpgate warpgate \
  --config /data/warpgate.yaml \
  set-user-password --username alice
```

---

## ️ Security Recommendations

- **Close direct SSH (port 22)** on production servers, leaving access only through Warpgate.
- **Use SSH public keys** instead of passwords for user authentication.
- **Enable TOTP (MFA)** for all admin accounts.
- **Replace the self-signed TLS certificate** with a Let's Encrypt cert (via `certbot` or Caddy).
- **Keep the Docker network isolated** — only add services to `warpgate_net` that need to communicate with Warpgate.
- **Review session recordings** regularly in the Admin UI.

---

##  Troubleshooting

See [docs/troubleshooting.md](docs/troubleshooting.md) for a full list of common issues.

**Container won't start:**
```bash
docker compose logs warpgate
```

**Port already in use:**
```bash
sudo ss -tlnp | grep 2222
# Change the port in .env, then:
docker compose up -d --force-recreate
```

**Can't open Admin UI:**
- Make sure port `8888` is allowed in your firewall: `sudo ufw allow 8888/tcp`
- Confirm the container is running: `docker compose ps`
- Use **https**, not http.

---

##  Resources

- [Warpgate GitHub Repository](https://github.com/warp-tech/warpgate)
- [Warpgate Wiki / Docs](https://github.com/warp-tech/warpgate/wiki)
- [Docker Documentation](https://docs.docker.com/)

---

##  License

MIT © [Your Name](https://github.com/your-username)
