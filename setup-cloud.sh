#!/usr/bin/env bash
# 云端一键部署 mobilerun + adb
# 用法: curl -sL <脚本URL或Gist> | bash
#   或: ssh root@服务器 "bash -s" < setup-cloud.sh
set -euo pipefail

echo "[cloud-setup] 开始部署..."

# ---- 检测系统 ----
ARCH=$(uname -m)
if [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "aarch64" ]; then
  echo "[cloud-setup] 警告: 未测试的架构 $ARCH,继续尝试..."
fi

# ---- 安装 uv(如果还没有) ----
if ! command -v uv &>/dev/null; then
  echo "[cloud-setup] 安装 uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
else
  echo "[cloud-setup] uv 已安装: $(uv --version)"
  export PATH="$HOME/.local/bin:$PATH"
fi

# ---- 安装 mobilerun(如果还没有) ----
if ! command -v mobilerun &>/dev/null; then
  echo "[cloud-setup] 安装 mobilerun(首次较慢,约5-10分钟)..."
  UV_INDEX_URL=https://mirrors.tuna.tsinghua.edu.cn/pypi/web/simple uv tool install mobilerun
else
  echo "[cloud-setup] mobilerun 已安装: $(mobilerun --version 2>/dev/null)"
fi

# ---- 安装 adb(如果还没有) ----
if ! command -v adb &>/dev/null; then
  echo "[cloud-setup] 安装 adb..."
  cd /tmp
  curl -sL -o platform-tools.zip "https://dl.google.com/android/repository/platform-tools-latest-linux.zip"
  unzip -o platform-tools.zip platform-tools/adb
  mv platform-tools/adb /usr/local/bin/adb
  chmod +x /usr/local/bin/adb
  rm -rf platform-tools platform-tools.zip
  echo "[cloud-setup] adb 已安装: $(adb version | head -1)"
else
  echo "[cloud-setup] adb 已安装: $(adb version | head -1)"
fi

# ---- 写入环境变量到 .bashrc ----
if ! grep -q "ANDROID_ADB_SERVER_HOST" ~/.bashrc 2>/dev/null; then
  echo "[cloud-setup] 写入 ADB 环境变量到 ~/.bashrc..."
  echo "" >> ~/.bashrc
  echo "# mobilerun-cloud-gateway: 指向本地隧道端口(由本地 ssh -R 提供)" >> ~/.bashrc
  echo "export ANDROID_ADB_SERVER_HOST=127.0.0.1" >> ~/.bashrc
  echo "export ANDROID_ADB_SERVER_PORT=5037" >> ~/.bashrc
else
  echo "[cloud-setup] ADB 环境变量已在 .bashrc 中"
fi

# ---- 验证 ----
echo ""
echo "[cloud-setup] ===== 部署完成 ====="
echo "[cloud-setup] 请 source ~/.bashrc 或重新登录后执行:"
echo "[cloud-setup]   mobilerun doctor"
echo "[cloud-setup]   mobilerun devices"
