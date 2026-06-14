# mobilerun-cloud-gateway

把本地手机(无线 adb)通过反向 SSH 隧道暴露给云服务器上的 **mobilerun** 自动化框架。
云端跑算力/LLM Agent,手机在本地,全程无线。

```
[云服务器]                                  [本机=网关]            [手机]
 mobilerun + LLM                            adb server :5037 ──无线adb──> Portal APK
 ANDROID_ADB_SERVER_HOST=127.0.0.1                  ▲
 ANDROID_ADB_SERVER_PORT=5037                       │
        └──── 反向SSH隧道(-R) ───────────────────────┘
```

## 适用场景

- 手机不想/不能插数据线,想无线被电脑驱动
- 想把 mobilerun 的运行服务端(算力+LLM)放到云服务器
- 手机在 NAT 后面(家庭/公司网络),云服务器在公网,需要隧道穿透

## 快速开始

### 前提条件

| 组件 | 本地(网关) | 云服务器 |
|------|-----------|---------|
| 软件 | `adb` + `ssh`(OpenSSH) | `mobilerun` + `adb` + Python 3 |
| 网络 | 能和手机同一 WiFi/局域网 | 能被本地 SSH 连接 |
| 手机 | 已开启「USB 调试」「无线调试」 | 已装 Portal APK |

### 1. 本地(网关机器)

```bash
# a) 配置
cp config.env.example config.env
vim config.env  # 改手机IP、服务器地址、SSH私钥路径

# b) 启动网关(无线adb + 反向隧道,自动重连)
# Mac/Linux:
./start-gateway.sh

# Windows(右键用PowerShell运行,或):
powershell -ExecutionPolicy Bypass -File start-gateway.ps1
```

### 2. 云服务器(一键部署)

```bash
# 一键安装 mobilerun + adb + 环境变量
curl -sL https://raw.githubusercontent.com/<你的用户名>/mobilerun-cloud-gateway/main/setup-cloud.sh | bash

# 验证
mobilerun doctor   # 应全绿
mobilerun devices  # 应看到 手机IP:5555
```

### 3. 执行指令

```bash
# 自然语言驱动
mobilerun run -d 192.168.1.18:5555 "打开微信,给张三发消息说你好"

# 直接控制
mobilerun device screenshot -d 192.168.1.18:5555
mobilerun device tap -d 192.168.1.18:5555 500 1000
mobilerun device press -d 192.168.1.18:5555 home
mobilerun device type -d 192.168.1.18:5555 "hello"
```

### 4. 日常使用

保持两个终端:
- 终端 1(本地):跑 `start-gateway.sh`(保持 SSH 隧道)
- 终端 2(云端):SSH 到服务器执行 `mobilerun` 命令

## 文件说明

```
mobilerun-cloud-gateway/
├── config.env.example   # 配置模板(复制为 config.env 后编辑)
├── start-gateway.sh     # Mac/Linux 网关脚本(无线adb + 隧道)
├── start-gateway.ps1    # Windows 网关脚本(同逻辑,PowerShell)
├── setup-cloud.sh       # 云端一键部署脚本(uv + mobilerun + adb)
├── README.md            # 本文档
└── .gitignore           # 忽略敏感配置
```

## 迁移到另一台电脑

只需 3 步(如从 Mac 换到旧 Windows):

1. 拷贝整个 `mobilerun-cloud-gateway` 文件夹
2. 新机装好 **adb**(放进 PATH)和 **OpenSSH**(Windows 10+ 自带 `ssh.exe`)
3. 改 `config.env` 的 `SSH_KEY` 为新机私钥路径,必要时改 `PHONE_IP`,然后跑对应平台的 `start-gateway` 脚本

## 故障排查

### `remote port forwarding failed for listen port 5037`

云端 5037 被残留的 sshd 进程占用。**脚本已内置自动清理**,每次起隧道前会自动 `kill` 占用进程。如仍有问题,手动执行:
```bash
ssh root@<服务器> "killall -9 sshd; exit"  # 注意会断开所有SSH连接!
# 或只杀 adb:
ssh root@<服务器> "killall adb"
```

### 手机重启后找不到设备

MIUI 重启后 `tcpip 5555` 失效。解决方法(任选一):
- 插一次数据线重新 `adb tcpip 5555`
- 保持开发者选项里「无线调试」常开,重启后重新连接 WiFi

### 云端 `mobilerun doctor` 显示 adb not found

确认云端已安装 adb 二进制文件(在 `setup-cloud.sh` 中已自动安装)。

### LLM 调用失败

确认 `~/.config/droidrun/config.yaml` 中的 LLM provider 配置正确(API Key / Base URL)。

## 安全提醒

- ADB 5037 端口是明文、无认证的,通过 SSH 隧道走,**不要在云服务器开公网端口**
- `config.env` 包含服务器 IP 和私钥路径,已加入 `.gitignore`,勿提交到公开仓库
- Portal APK 已在手机上安装,云端无需再装
