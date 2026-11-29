---
name: tier1-publish-home-service
description: "把家里电脑上的服务（Minecraft 服务器、文件共享、远程桌面）安全地分享给朋友，包括公网 IP 判断、动态域名、端口放行与一键开关。面向不懂命令行的用户。Use when a non-technical user asks 'how can my friends connect to my server' or 'why can't my friend reach my PC'."
---

# 第一层：把家里的服务分享出去（所有人可用）

读者：**不想碰命令行**。所有命令都可以让 AI 代跑，你只需要点快捷方式、告诉我几个事实。

## 第 0 步：先问清楚三件事

| 问题 | 为什么重要 |
|---|---|
| 你家宽带给的是**公网 IP** 还是运营商 NAT（大内网）？ | 决定能不能"直连"，还是必须走内网穿透 |
| 服务跑在哪台机器上？ | 决定放行端口的位置 |
| 朋友在**哪里**（同城 / 大陆 / 海外）？ | 决定延迟优化方向，不要为 20 ms 花钱 |

判断公网 IP 的最快办法：让用户打开 <https://api.ipify.org>，然后对比路由器 WAN 口显示的地址。
**两者一致 = 真公网**；差一个前缀（如 `10.`/`100.64.`/`172.`）= 运营商 NAT。

## 第 1 步：选路线（按优先级）

```
A. 有公网 IP          → 端口放行 + 动态域名（最省事，零成本）
B. 没有公网 IP        → 内网穿透服务（SakuraFrp / playit.gg / frp 自建）
C. 朋友分布于多个网络 → 直连 + 一个中转节点做备用入口
```

## 第 2 步：动态域名（IP 会变就必须做）

家庭宽带的公网 IP 是**动态**的，必须让一个域名跟着变：

1. 注册 DuckDNS（免费，第三方登录即可），建一个子域名
2. 复制面板上的 token
3. 用 `_shared/assets/ddns-selfheal.ps1` + `ddns.conf.example` 配好，注册为计划任务
4. 把它交给朋友的形式是：`你的名字.duckdns.org:端口`

**关键设计**：只在 IP **真的变了**时才请求 DDNS，另加每日一次保险刷新（见脚本注释）。
不要每 10 分钟无条件请求。

## 第 3 步：端口放行

Windows：

```powershell
netsh advfirewall firewall add rule name="mc" dir=in action=allow protocol=TCP localport=25565
```

Linux（`ufw`）：

```bash
sudo ufw allow 25565/tcp
```

如果是**校园网/公司网**的朋友连不上，再开一个 **443** 端口做备用入口（这类网络通常只放行 80/443）。

## 第 4 步：一键开关（不用懂命令）

给用户两个桌面上双击的文件，内容见 `_shared/assets/`：

- `one-click-start.bat` —— 启动服务、等就绪、打印连接地址
- `one-click-stop.bat` —— 正常关服（保存世界）

Linux 侧用 `mc-start.sh` / `mc-stop.sh`。

## 第 5 步：开机自动启动（可选）

三种方式，复杂度递增：

| 方式 | 需要登录桌面？ | 适用 |
|---|---|---|
| 桌面快捷方式 autostart | 要 | 偶尔用 |
| **systemd 系统服务** | **不要** | 推荐 |
| 路由器/task 计划任务 | 不要 | Windows |

模板：`_shared/assets/minecraft.service`。

## 第 6 步：验收（不要只问"你能连吗"）

用脚本做机器可判定的检查，而不是肉眼：

```powershell
powershell -File _shared/assets/verify-mc-status.ps1 -Target your-name.duckdns.org -Port 443
```

期望输出包含 `version=1.21.1 players=0/N`。这条命令同时验证了：域名解析 → 端口放行 → 服务端在线 → 协议可达。

## 常见失败对照表

| 现象 | 大概率原因 |
|---|---|
| `ping` 通但游戏连不上 | 端口没放行 / 服务端没启动 |
| 完全解析不到域名 | DNS 负缓存（新域名 30–60 分钟才全球生效） |
| 朋友那边一直"正在连接" | 运营商 NAT，需要内网穿透 |
| 能连但经常掉 | 家庭上传带宽不足，或 Wi-Fi 不稳 |
| 只有某些朋友连不上 | 对方网络封锁了非标准端口 → 试 443 |

## 不要做的事

1. 不要把 `online-mode=false` 且无白名单的服务器地址到处发
2. 不要为了 20 ms 延迟就买中转服务，先测
3. 不要在对话里贴服务器密码/token；让 AI 用 `type_secret` 或环境变量
