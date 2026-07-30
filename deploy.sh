#!/bin/bash

set -e

if [ "$EUID" -ne 0 ]; then
    echo "[ERROR] Run this script as root"
    exit 1
fi

echo "[+] Setting timezone"

timedatectl set-timezone Europe/Moscow

echo "[+] Timezone set to:"
timedatectl | grep "Time zone"

if ! command -v sshd &> /dev/null; then
    echo "[ERROR] OpenSSH server is not installed"
    exit 1
fi

echo "[+] Updating system..."
apt update -y
apt full-upgrade -y

echo "[+] Installing UFW..."
apt install ufw -y

read -p "Input new SSH port: " NEW_PORT

if ! [[ "$NEW_PORT" =~ ^[0-9]+$ ]] || [ "$NEW_PORT" -lt 1 ] || [ "$NEW_PORT" -gt 65535 ]; then
    echo "[ERROR] Invalid port"
    exit 1
fi

if [ "$NEW_PORT" -eq 22 ]; then
    echo "[INFO] Port is already 22"
fi

echo "[+] Creating SSH backup..."
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup

echo "[+] Changing SSH port..."

if grep -qE "^#?Port [0-9]+" /etc/ssh/sshd_config; then
    sed -i -E "s/^#?Port [0-9]+/Port $NEW_PORT/" /etc/ssh/sshd_config
else
    echo "Port $NEW_PORT" >> /etc/ssh/sshd_config
fi


echo "[+] Checking SSH configuration..."

if sshd -t; then
    echo "[+] SSH configuration is valid"
else
    echo "[ERROR] SSH configuration failed!"
    echo "[+] Restoring backup..."
    cp /etc/ssh/sshd_config.backup /etc/ssh/sshd_config
    exit 1
fi


echo "[+] Configuring firewall..."

ufw allow "$NEW_PORT"/tcp

read -p "Keep old SSH port 22 open? (y/N): " KEEP_OLD

if [[ "$KEEP_OLD" =~ ^[Yy]$ ]]; then
    ufw allow 22/tcp
    echo "[INFO] Port 22 kept open"
else
    ufw delete allow 22/tcp || true
    echo "[INFO] Port 22 closed"
fi


ufw --force enable


echo "[+] Restarting SSH service..."

systemctl restart ssh || systemctl restart sshd


echo ""
echo "================================="
echo " SUCCESS!"
echo " SSH port changed to: $NEW_PORT"
echo " Backup saved:"
echo "/etc/ssh/sshd_config.backup"
echo "================================="

sleep 1

echo ""
echo "[+] Installing Fail2Ban"

apt install -y fail2ban

echo "[+] Configuring Fail2Ban"

cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]

bantime = 1h

findtime = 10m

maxretry = 5


[sshd]

enabled = true

port = $NEW_PORT

filter = sshd

logpath = /var/log/auth.log

maxretry = 5
EOF


echo "[+] Restarting Fail2Ban"

systemctl enable fail2ban
systemctl restart fail2ban


echo "[+] Fail2Ban status"

fail2ban-client status

sleep 1

echo "[+] Installing base programs"
apt install -y \
curl \
wget \
git \
vim \
htop \
net-tools \
unzip \
ca-certificates \
tree \
tmux

echo "[+] Installing sudo"
apt install -y sudo

echo ""
echo "[+] Installing unattended upgrades"

apt install -y unattended-upgrades apt-listchanges

echo "[+] Enabling automatic security updates"

cat > /etc/apt/apt.conf.d/20auto-upgrades <<EOF
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

systemctl enable apt-daily-upgrade.timer

echo "[+] Automatic updates enabled"

echo ""
echo "================================="
echo " SERVER READY"
echo "================================="
echo "SSH port: $NEW_PORT"
echo "Firewall: enabled"
echo "Fail2Ban: enabled"
echo "Timezone: Europe/Moscow"
echo "Automatic updates: enabled"
echo "================================="
