---
name: tier2-remote-automation
description: "跨机器远程协作与自动化：SSH 免密与隧道、远程执行、Windows/Linux 脚本陷阱、计划任务、从浏览器/桌面读取信息。Use when automating across two machines (Windows + Linux), setting up SSH access, writing scheduled tasks, or when scripts mysteriously fail (encoding, read-only variables, self-killing processes)."
---

# 第二层：双机远程协作与自动化（程序员可用）

前提：你愿意敲命令、看得懂脚本。

## 一、建立远程通道（按 NAT 方向选）

| 场景 | 方案 |
|---|---|
| 两台机同局域网 | 直接 `ssh user@ip` |
| 目标在 NAT 后 | 由**内网那台主动**发起：`ssh -R 2222:127.0.0.1:22 公网机` |
| 要给公网开放某端口 | 只有 `GatewayPorts yes` 才能绑 `0.0.0.0`，否则只绑 `127.0.0.1` |

要点：

- **NAT 只能由内向外建立连接**，别指望从公网"敲开"一台 NAT 后的机器
- 反向隧道要加 `ServerAliveInterval=30`，否则闲置会被中间设备回收
- 密钥**不要设口令**，否则批量脚本（`BatchMode=yes`）会卡在密码提示

## 二、踩过的坑（都是真实故障，节省你半天）

### 1. `pkill -f <pattern>` 会杀掉自己

`pkill -f` 匹配**完整命令行**，而你的 `bash -c '...pkill -f foo...'` 里就含 `foo`。
→ 用 `pkill -x <进程名>`，或用 `pkill -f 'f[o]o'` 这种括号写法。

### 2. Windows PowerShell 5.1 按 ANSI 读脚本

脚本里有中文注释/中文字符串时，先保存成 **UTF-8 with BOM**，或干脆让脚本**纯 ASCII**。
否则变量会莫名变成空字符串，报错信息指向完全无关的行。

### 3. `$host` 是只读自动变量

```powershell
function F($host) { }   # ❌ Cannot overwrite variable host
```

→ 参数改名 `$target`。

### 4. `netsh interface ip add address` 会把 DHCP 关掉

给一块走 DHCP 的网卡"追加"静态 IP，会让它从 DHCP 变成静态，**公网租约直接丢**。
→ 恢复：`netsh interface ip set address name="以太网" source=dhcp` + `ipconfig /renew`

### 5. `ip addr add` 加的是临时地址

Linux 上 `ip addr add` 之后一旦 `nmcli connection up`，这个地址会被清掉。
→ 正确流程：`nmcli connection modify <conn> ipv4.method manual ipv4.addresses ...`，**再** `up`。

### 6. 手工 `Invoke-WebRequest` 的 `.Content` 可能是 `byte[]`

`.Content.Trim()` 会抛 `[System.Byte] does not contain a method named 'Trim'`。
→ 先判类型再转字符串。

### 7. 子进程 stdout 用管道会写满缓冲区卡死

→ 重定向到文件，或 `ReadToEndAsync()` 排空。

### 8. 目标程序只对浏览器 UA 响应

用 `curl` 探测路由器/面板时可能收到空响应。→ 别据此断定"服务没开"，看端口是否 listening。

## 三、读取"只能看"的界面（无 API 的面板）

浏览器页面：

```text
1. 聚焦窗口 → Ctrl+A → Ctrl+C → 读剪贴板（比截图 OCR 准）
2. 若剪贴板只拿到 URL，说明焦点还在地址栏：先在页面空白处点一下
```

原生/远程桌面窗口：

```text
1. 截图 → 按已知偏移裁切放大 → 读图
2. 点击前先 FocusWindow，否则合成点击可能被忽略
3. 按钮坐标 = 截图内坐标 + 窗口左上角偏移（注意 DPI 缩放）
```

Windows 可用 `mcp__winremote__*`（Snapshot / Click / Type / GetClipboard / FocusWindow）。

## 四、计划任务

Windows（SYSTEM 运行，无需登录）：

```powershell
schtasks /create /tn "job-name" /tr "powershell.exe -NoProfile -File C:\path\job.ps1" `
         /sc daily /st 06:00 /ru SYSTEM /rl HIGHEST /f
```

注意：`/change` **不能改触发器**，要改频率必须 `/delete` 后重新 `/create`。

Linux：

```bash
sudo systemctl enable --now myservice.service
```
模板见 `_shared/assets/minecraft.service`（含 `Restart=on-failure`、`KillSignal=SIGINT`）。

## 五、双系统机器

| 目标 | 做法 |
|---|---|
| 让 Linux 优先启动 | `sudo efibootmgr -o <ubuntu编号>,<windows编号>` |
| 固件无视启动顺序 | 让 Windows Boot Manager 去加载 GRUB：`bcdedit /set {bootmgr} path \EFI\ubuntu\shimx64.efi` |
| 想在 GRUB 里区分"要不要自动开服务" | 自定义菜单项传内核参数 + 一个 oneshot 服务判断 `/proc/cmdline` |

注意：Windows 更新/快速启动可能把启动顺序抢回去；`powercfg /h off` 能减少干扰。

## 六、写这类脚本的验收标准

1. **幂等**：重复执行不产生副作用（先检查再动作）
2. **可回滚**：每个改动都有对应的撤销命令，并写在注释里
3. **留日志**：`C:\ProgramData\<name>\*.log`，包含时间戳与结果
4. **不用人工判断成功**：脚本自己 grep 关键指标（端口 listening、`Done (`、`version=`）
5. **不把密码写进命令行**：会被 `ps`/日志记录下来
