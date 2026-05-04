# 🔌 Adding an SSH Target

This guide explains how to add a remote Linux server as an SSH target in Warpgate.

## Steps

### 1. Open the Admin UI

Go to `https://<warpgate-ip>:8888` and log in as an administrator.

### 2. Create the Target

**Targets → Add target → SSH**

Fill in the fields:

| Field | Value |
|---|---|
| Name | `my-server` (lowercase, no spaces) |
| Host | IP address or hostname of the target server |
| Port | `22` |
| Username | System user on the target (`ubuntu`, `root`, etc.) |
| Auth | Password or SSH Key (see below) |

### 3. Authentication: Warpgate → Target

Warpgate connects to the target server on behalf of the user. Two options:

**Option A — Password:**
Enter the system user's password in the Auth field when creating the target.

**Option B — SSH Key (recommended):**

1. Get Warpgate's public key:

```bash
docker exec warpgate cat /data/client_key.pub
```

2. Add it to the target server's authorized keys:

```bash
echo "ssh-ed25519 AAAA..." >> ~/.ssh/authorized_keys
```

3. In the target settings, set **Auth: SSH Key (auto)**.

### 4. Assign Roles

In the **Roles** section, select which roles are allowed to access this target.

### 5. Test the Connection

```bash
# Warpgate will prompt you to choose from available targets
ssh -p 2222 alice@warpgate@<warpgate-ip>

# Or specify the target directly
ssh -p 2222 alice:my-server@<warpgate-ip>
```

## Tips

- Use **descriptive names** for targets: `prod-web`, `staging-db`, `dev-server`.
- Create a **dedicated system user** on the target server for Warpgate — avoid using `root`.
- For multiple servers, create one target per server.
