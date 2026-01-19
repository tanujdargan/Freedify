#!/usr/bin/env bash
source <(curl -fsSL https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/misc/build.func)
# Copyright (c) 2021-2026 community-scripts ORG
# Author: Freedify Contributors
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
# Source: https://github.com/tanujdargan/Freedify

APP="Freedify"
var_tags="music;streaming;audio"
var_cpu="2"
var_ram="2048"
var_disk="4"
var_os="debian"
var_version="13"
var_unprivileged="1"

header_info "$APP"
variables
color
catch_errors

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -d /opt/freedify ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  RELEASE=$(curl -fsSL https://api.github.com/repos/tanujdargan/Freedify/releases/latest | grep "tag_name" | awk '{print substr($2, 3, length($2)-4) }')
  if [[ -z "${RELEASE}" ]]; then
    RELEASE="latest"
  fi

  msg_info "Stopping ${APP}"
  systemctl stop freedify
  msg_ok "Stopped ${APP}"

  msg_info "Creating Backup"
  BACKUP_DIR="/opt/freedify.backup.$(date +%Y%m%d_%H%M%S)"
  cp -r /opt/freedify "$BACKUP_DIR"
  msg_ok "Backup created at $BACKUP_DIR"

  msg_info "Updating ${APP} to ${RELEASE}"
  cd /opt/freedify
  git fetch origin
  git reset --hard origin/main
  msg_ok "Updated Repository"

  msg_info "Updating Python Dependencies"
  source /opt/freedify/venv/bin/activate
  pip install --upgrade --no-cache-dir -r app/requirements.txt
  deactivate
  msg_ok "Updated Python Dependencies"

  msg_info "Clearing Cache"
  rm -rf /opt/freedify/cache/*
  msg_ok "Cleared Cache"

  msg_info "Starting ${APP}"
  systemctl start freedify
  msg_ok "Started ${APP}"

  msg_ok "Updated Successfully"
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW} Access it using the following URL:${CL}"
echo -e "${TAB}${GATEWAY}${BGN}http://${IP}:8000${CL}"
