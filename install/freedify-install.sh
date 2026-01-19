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
$STD apt-get install -y \
  curl \
  sudo \
  mc \
  git \
  ffmpeg \
  python3 \
  python3-pip \
  python3-venv \
  ca-certificates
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

msg_info "Setting up Python Virtual Environment"
python3 -m venv /opt/freedify/venv
source /opt/freedify/venv/bin/activate
msg_ok "Created Virtual Environment"

msg_info "Installing Python Dependencies"
pip install --upgrade pip
pip install --no-cache-dir -r app/requirements.txt
deactivate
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
cat <<EOF >/etc/systemd/system/freedify.service
[Unit]
Description=Freedify Music Streaming Service
Documentation=https://github.com/tanujdargan/Freedify
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/freedify
EnvironmentFile=/opt/freedify/.env
ExecStart=/opt/freedify/venv/bin/python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
systemctl enable --now freedify
msg_ok "Created Service"

motd_ssh
customize

msg_info "Cleaning up"
$STD apt-get -y autoremove
$STD apt-get -y autoclean
msg_ok "Cleaned"
