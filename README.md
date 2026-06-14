# mobilerun 本地网关

把本地手机(无线 adb)通过反向 SSH 隧道暴露给云服务器上的 mobilerun。
算力/Agent 在云端，手机在本地。

```
[云服务器]                                  [本机=网关]            [手机]
 mobilerun + LLM                            adb server :5037 ──无线adb──> Portal
 ANDROID_ADB_SERVER_HOST=127.0.0.1                  ▲
 ANDROID_ADB_SERVER_PORT=5037                       │
        └──── 反向SSH隧道 -R ───────────────────────┘
```

## 用法

1. 编辑 `config.env`(手机IP、服务器、SSH私钥路径)。
2. 启动网关:
   - Mac/Linux: `./start-gateway.sh`
   - Windows:   右键 `start-gateway.ps1` → 用 PowerShell 运行，或 `powershell -ExecutionPolicy Bypass -File start-gateway.ps1`
3. 云服务器上运行 mobilerun:
   ```bash
   export ANDROID_ADB_SERVER_HOST=127.0.0.1
   export ANDROID_ADB_SERVER_PORT=5037
   mobilerun devices                 # 应看到 <手机IP>:5555
   mobilerun run -d <手机IP>:5555 "你的指令"
   ```

## 迁移到另一台电脑(如旧 Windows)

只需 3 件事：
1. 拷贝整个 `mobilerun-gateway` 文件夹。
2. 新机装好 **adb** 和 **OpenSSH**(Windows 10+ 自带 ssh.exe；adb 需放进 PATH)。
3. 改 `config.env` 里的 `SSH_KEY` 为新机上的私钥路径(必要时改 `PHONE_IP`)。
   然后跑对应平台的 `start-gateway` 脚本即可。

## 注意
- 手机重启后无线 adb(tcpip 5555)会失效，需插一次线重开：`adb tcpip 5555`。
  MIUI 建议保留开发者选项里的「无线调试」常开。
- 5037 仅通过 SSH 隧道走，**不要**在云服务器开公网端口。
- 手机上的 Portal APK 已安装(v0.7.16)，云端无需再装。
