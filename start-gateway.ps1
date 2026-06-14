# mobilerun 本地网关启动器 (Windows, PowerShell)
# 需要 Windows 10+ 自带 OpenSSH(ssh.exe)和 adb.exe 在 PATH 中。
# 1) 手机无线 adb 连接  2) 反向 SSH 隧道  自动重连。Ctrl-C 退出。

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

# 读取 config.env(KEY=VALUE),忽略注释/空行
$cfg = @{}
Get-Content ".\config.env" | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
        $k, $v = $line.Split("=", 2)
        $cfg[$k.Trim()] = $v.Trim()
    }
}

$ADB = if ($env:ADB) { $env:ADB } else { "adb" }
$SSH = if ($env:SSH) { $env:SSH } else { "ssh" }

Write-Host "[gateway] 连接手机无线 adb $($cfg.PHONE_IP):$($cfg.PHONE_PORT) ..."
& $ADB connect "$($cfg.PHONE_IP):$($cfg.PHONE_PORT)"
& $ADB devices

# 清理云端被占的转发端口(常因上次隧道残留的 sshd 监听未释放)
function Free-RemotePort {
    $remotePort = $cfg['ADB_REMOTE_PORT']
    $cmd = "`$PID=(ss -tlnp 2>/dev/null | grep '127.0.0.1:$remotePort ' | grep -o 'pid=[0-9]*' | head -1 | cut -d= -f2); [ -n `"`$PID`" ] && { echo `"[remote] 释放 $remotePort 的进程 `$PID`"; kill -9 `"`$PID`"; } || true"
    & $SSH -i $cfg.SSH_KEY -p $cfg.SERVER_SSH_PORT `
        -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new `
        "$($cfg.SERVER_USER)@$($cfg.SERVER_HOST)" $cmd 2>$null | Out-Null
}

Write-Host "[gateway] 反向隧道: 云端 127.0.0.1:$($cfg.ADB_REMOTE_PORT) -> 本地 $($cfg.ADB_LOCAL_PORT)"
Write-Host "[gateway] 目标: $($cfg.SERVER_USER)@$($cfg.SERVER_HOST):$($cfg.SERVER_SSH_PORT)  (Ctrl-C 退出)"

while ($true) {
    Free-RemotePort
    & $SSH -i $cfg.SSH_KEY -p $cfg.SERVER_SSH_PORT `
        -o ServerAliveInterval=30 -o ServerAliveCountMax=3 `
        -o ExitOnForwardFailure=yes -o StrictHostKeyChecking=accept-new `
        -N -R "$($cfg.ADB_REMOTE_PORT):localhost:$($cfg.ADB_LOCAL_PORT)" `
        "$($cfg.SERVER_USER)@$($cfg.SERVER_HOST)"
    Write-Host "[gateway] 隧道断开，3 秒后重连 ..." -ForegroundColor Yellow
    Start-Sleep -Seconds 3
}
