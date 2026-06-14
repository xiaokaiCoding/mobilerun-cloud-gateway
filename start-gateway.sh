#!/usr/bin/env bash
# mobilerun 本地网关启动器 (Mac / Linux)
# 1) 把手机切到无线 adb 并连接  2) 起反向 SSH 隧道，把本地 adb server 暴露到云端 localhost
# 自动重连。Ctrl-C 退出。
set -euo pipefail
cd "$(dirname "$0")"
set -a; source ./config.env; set +a

ADB="${ADB:-adb}"
SSH="${SSH:-ssh}"

echo "[gateway] 连接手机无线 adb ${PHONE_IP}:${PHONE_PORT} ..."
"$ADB" connect "${PHONE_IP}:${PHONE_PORT}" || true
"$ADB" devices

# 清理云端被占的转发端口(常因上次隧道残留的 sshd 监听未释放)
free_remote_port() {
  "$SSH" -i "$SSH_KEY" -p "$SERVER_SSH_PORT" \
    -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new \
    "${SERVER_USER}@${SERVER_HOST}" \
    "PID=\$(ss -tlnp 2>/dev/null | grep '127.0.0.1:${ADB_REMOTE_PORT} ' | grep -o 'pid=[0-9]*' | head -1 | cut -d= -f2); [ -n \"\$PID\" ] && { echo \"[remote] 释放占用 ${ADB_REMOTE_PORT} 的进程 \$PID\"; kill -9 \"\$PID\"; } || true" \
    2>/dev/null || true
}

echo "[gateway] 反向隧道: 云端 127.0.0.1:${ADB_REMOTE_PORT} -> 本地 ${ADB_LOCAL_PORT}"
echo "[gateway] 目标: ${SERVER_USER}@${SERVER_HOST}:${SERVER_SSH_PORT}  (Ctrl-C 退出)"

while true; do
  free_remote_port
  "$SSH" -i "$SSH_KEY" -p "$SERVER_SSH_PORT" \
    -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
    -o ExitOnForwardFailure=yes -o StrictHostKeyChecking=accept-new \
    -N -R "${ADB_REMOTE_PORT}:localhost:${ADB_LOCAL_PORT}" \
    "${SERVER_USER}@${SERVER_HOST}" || true
  echo "[gateway] 隧道断开，3 秒后重连 ..." >&2
  sleep 3
done
