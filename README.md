# Linux Deploy

Small Bash utility for initial Linux VPS setup and SSH hardening.

## Features

- Updates system packages
- Installs UFW firewall
- Changes SSH port
- Creates SSH configuration backup
- Validates SSH configuration before restart
- Configures firewall rules
- Provides recovery if SSH configuration is invalid

## Requirements

- Debian/Ubuntu Linux
- Root access
- OpenSSH server installed

## Installation

Clone repository:

```bash
git clone https://github.com/USERNAME/linux-deploy.git
cd linux-deploy
```

Make script executable:

```bash
chmod +x ssh-port-change.sh
```

Run:

```bash
sudo ./ssh-port-change.sh
```

## Example

The script will ask for a new SSH port:

```
Input new SSH port: 2222
```

Then it will:

1. Backup `/etc/ssh/sshd_config`
2. Change SSH port
3. Check SSH configuration
4. Configure UFW
5. Restart SSH service

## Safety

Before changing SSH settings, the script creates a backup:

```
/etc/ssh/sshd_config.backup
```

If the SSH configuration is invalid, the original configuration is restored.

## Tested on

- Debian 12 (Bookworm)
- Ubuntu Server

## License

MIT License
