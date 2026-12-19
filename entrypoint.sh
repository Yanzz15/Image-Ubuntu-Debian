#!/bin/bash
set -e
USER_NAME="${USER_NAME:-dev}"
USER_PASSWORD="${USER_PASSWORD:-}"
SUDO_ACCESS="${SUDO_ACCESS:-false}"
UID_="${PUID:-1000}"
GID_="${PGID:-1000}"

# bikin user
if ! id -u "$USER_NAME" >/dev/null 2>&1; then
  groupadd -g "$GID_" "$USER_NAME" 2>/dev/null || true
  useradd -m -u "$UID_" -g "$GID_" -s /bin/bash "$USER_NAME"
fi
if [ -n "$USER_PASSWORD" ]; then
  echo "$USER_NAME:$USER_PASSWORD" | chpasswd
fi
if [ "$SUDO_ACCESS" = "true" ]; then
  if [ -n "$USER_PASSWORD" ]; then
    echo "$USER_NAME ALL=(ALL) ALL" > "/etc/sudoers.d/$USER_NAME"
  else
    echo "$USER_NAME ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$USER_NAME"
  fi
  chmod 0440 "/etc/sudoers.d/$USER_NAME"
fi
mkdir -p "/home/$USER_NAME/.ssh" && chown -R "$UID_:$GID_" "/home/$USER_NAME/.ssh"
sed -i 's/#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
echo "Port 2222" >> /etc/ssh/sshd_config
mkdir -p /run/sshd
if [ -f /config/keepalive2.sh ] || [ -f /config/keepalive-db.sh ] || ls /config/keepalive*.sh >/dev/null 2>&1; then
  for K in /config/keepalive*.sh; do
    [ -f "$K" ] && setsid bash "$K" </dev/null >/dev/null 2>&1 &
  done
fi
exec /usr/sbin/sshd -D -e
