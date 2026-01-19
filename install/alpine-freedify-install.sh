#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Freedify Contributors
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/tanujdargan/Freedify

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apk add --no-cache \
  curl \
  git \
  ffmpeg \
  python3 \
  py3-pip \
  ca-certificates \
  tzdata
msg_ok "Installed Dependencies"

msg_info "Setting up Freedify"
mkdir -p /opt/freedify
cd /opt/freedify

RELEASE=$(curl -fsSL https://api.github.com/repos/tanujdargan/Freedify/releases/latest | grep "tag_name" | awk '{print substr($2, 3, length($2)-4) }')
if [[ -z "${RELEASE}" ]]; then
  msg_info "No release found, cloning main branch"
  git clone https://github.com/tanujdargan/Freedify.git .
else
  msg_info "Downloading Freedify ${RELEASE}"
  wget -q "https://github.com/tanujdargan/Freedify/archive/refs/tags/v${RELEASE}.tar.gz"
  tar -xzf "v${RELEASE}.tar.gz" --strip-components=1
  rm -f "v${RELEASE}.tar.gz"
fi

msg_ok "Downloaded Freedify"

msg_info "Installing Python Dependencies"
pip3 install --no-cache-dir -r app/requirements.txt --break-system-packages
msg_ok "Installed Python Dependencies"

msg_info "Creating Cache Directory"
mkdir -p /opt/freedify/cache
chmod 755 /opt/freedify/cache
msg_ok "Created Cache Directory"

msg_info "Creating Environment Configuration"
cat <<EOF >/opt/freedify/.env
PORT=8000
MP3_BITRATE=320k
CACHE_DIR=/opt/freedify/cache
MAX_CACHE_SIZE_MB=500
CACHE_TTL_HOURS=24
# Add your API keys below:
# GEMINI_API_KEY=
# GENIUS_ACCESS_TOKEN=
# LISTENBRAINZ_TOKEN=
# DAB_SESSION=
# DAB_VISITOR_ID=
EOF
msg_ok "Created Environment Configuration"

msg_info "Creating Service"
cat <<EOF >/etc/init.d/freedify
#!/sbin/openrc-run

name="Freedify"
description="Freedify Music Streaming Service"

command="/usr/bin/python3"
command_args="-m uvicorn app.main:app --host 0.0.0.0 --port 8000"
command_background=true
pidfile="/run/freedify.pid"
directory="/opt/freedify"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 --owner root:root /opt/freedify/cache
    export \$(cat /opt/freedify/.env | xargs)
}
EOF
chmod +x /etc/init.d/freedify
rc-update add freedify default
rc-service freedify start
msg_ok "Created Service"

motd_ssh
customize

msg_info "Cleaning up"
$STD apk cache clean
msg_ok "Cleaned"
