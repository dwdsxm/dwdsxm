# Tiered Skills · 把家里的机器变成朋友能连的服务器

一套**阶梯式**的 Agent 技能包（Agent Skills），按读者能力分四层。
每层都能独立使用，上一层是下一层的输入。

```
T1  把服务发出去          所有人可用（点快捷方式就行）
T2  双机远程协作与自动化   需要能敲命令
T3  Minecraft 服务器运维   需要懂服务端 / 端口 / 日志
T4  整合包与模组合并       需要懂 Java / 字节码 / 构建
```

## 目录

| 路径 | 说明 |
|---|---|
| [`skills/_shared/`](skills/_shared/) | 共享资产：11 个可直接用的脚本 + 四层说明 |
| [`skills/tier1-publish-home-service/`](skills/tier1-publish-home-service/) | 公网 IP 判断、动态域名、端口放行、一键开关 |
| [`skills/tier2-remote-automation/`](skills/tier2-remote-automation/) | SSH 隧道、跨系统脚本陷阱、计划任务、双系统启动 |
| [`skills/tier3-minecraft-server-ops/`](skills/tier3-minecraft-server-ops/) | NeoForge 服务端、mods 一致性、Chunky A/B、RCON、systemd |
| [`skills/tier4-modpack-merge/`](skills/tier4-modpack-merge/) | 多模组真合并进单一 jar + A/B 性能验证 |
| [skills/coo-mc-kb/](skills/coo-mc-kb/) | Minecraft 1.21.1 Mojmap 知识库（文档+脚本；索引数据见 Releases） |
入口文档：[`skills/_shared/README.md`](skills/_shared/README.md)

## 共享脚本资产

| 资产 | 用途 |
|---|---|
| `verify-mc-status.ps1` | Minecraft 状态握手，输出 `version= / players=`，可直接做验收 |
| `ddns-selfheal.ps1` | DuckDNS 跟随动态 IP；**只在 IP 变化或距上次 24h 时才请求** |
| `portproxy.ps1` | Windows `netsh portproxy` 的增删查封装（内核级 TCP 转发） |
| `minecraft.service` | systemd 开机自启模板（`KillSignal=SIGINT`，正常保存世界） |
| `boot-gate.service` | 只有特定 GRUB 菜单项（`aevopt.server=1`）才自动开服 |
| `mc-start.sh` / `mc-stop.sh` | 无交互启停，兼容 systemd 与 nohup 两种部署 |
| `one-click-start.bat` / `one-click-stop.bat` | 桌面双击（通过 SSH 调用远端脚本） |
| `rcon.py` | 零依赖 RCON 客户端，用于 `/stop`、`list`、`whitelist` 等 |

## 实测数据（同机对比，非估算）

| 项目 | 结果 |
|---|---|
| 预生成 4225 区块：无 c2me | 47 s（Windows）/ 47 s（Linux） |
| 预生成 4225 区块：有 c2me | 20 s（Windows）/ **17 s**（Linux） |
| 服务端启动 `Done` | 4.6 s（Windows）/ **3.1 s**（Linux） |
| 双机局域网吞吐 | 950 Mbps 双向 |
| 双机局域网延迟 | 0.3 ms |

## 使用方式

这些是 **Agent Skills**：把 `skills/` 目录放进你 Agent 的技能搜索路径，或直接把对应层的 `SKILL.md` 喂给模型。

判断用户在哪一层，只加载对应那一层——**不要给非程序员看 T3/T4 的细节**。

> 本仓库是**面向发布**的四层包；日常会话里另有一套**用户级技能**（`~/.dsh/skills/`）自动加载，
> 目前有 `mc-server-ops`（RCON + SSH 生命周期）和 `mod-sourcing`（Modrinth/GitHub/一致性检查）。
> 两者职责不同：四层包给读者，用户级技能给当前 Agent 直接调用；新增能力时先判断该进哪一边。

## 仓库自检（CI）

推送时自动跑三项检查（`.github/workflows/validate.yml`）：

| 检查 | 脚本 | 失败条件 |
|---|---|---|
| SKILL.md frontmatter | `scripts/validate-frontmatter.py` | 缺 `name`/`description`、`name` 与目录名不符、用 tab 缩进 |
| 敏感信息 | `scripts/pii-scan.py` | 私钥、GitHub Token、明文 token/密码、非 noreply 邮箱 |
| PowerShell 语法 | `scripts/check-powershell.ps1` | 任一 `.ps1` 解析报错 |

本地跑同一条命令即可：
```bash
python scripts/validate-frontmatter.py
python scripts/pii-scan.py
pwsh -File scripts/check-powershell.ps1
```
公网 IP、DuckDNS 域名、内网网段属于**有意公开**的信息，扫描只提示不阻断。

## 关于 MCP

不建议把这些包成 MCP：它们本质是「判断 + 流程 + 脚本」，没有跨请求状态。
如果确实需要多客户端复用，只包 5 个原子操作（`mc_status / mc_start / mc_stop / ddns_update / portproxy_apply`），
**不要把 SSH 凭据、提权、装包放进 MCP**——那属于 Agent 编排职责。
详见 [`skills/_shared/README.md`](skills/_shared/README.md)。

## 许可

本仓库内的技能文档与脚本为原创内容，采用 MIT 许可，可自由使用与修改。
脚本中出现的第三方模组名称仅作事实描述，不包含其代码。
