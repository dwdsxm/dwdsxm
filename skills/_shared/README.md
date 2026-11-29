# 阶梯式技能包（Tiered Skills）

把「把家里的机器变成朋友能连的服务器」这件事，拆成四层，按读者能力递进。
每层都能独立使用；上一层的产物是下一层的输入。

```
T1  把服务发出去          → 所有人可用（点快捷方式就行）
T2  双机远程协作与自动化   → 需要能敲命令
T3  Minecraft 服务器运维   → 需要懂服务端/端口/日志
T4  整合包与模组合并      → 需要懂 Java/字节码/构建
```

| 层 | 技能 | 读者 | 主要产出 |
|---|---|---|---|
| T1 | `tier1-publish-home-service` | 不懂命令行 | 域名 + 可连地址 + 一键开关 |
| T2 | `tier2-remote-automation` | 程序员 | SSH 通道 + 计划任务 + 避坑清单 |
| T3 | `tier3-minecraft-server-ops` | 服主/运维 | 能跑、能测、能自愈的服务端 |
| T4 | `tier4-modpack-merge` | 模组开发者 | 单 jar 合并 + A/B 性能证据 |

## 怎么用

1. **先判断用户在哪一层**：问一句"你平时会自己敲命令吗 / 会不会改 Java 代码"。
2. **只加载对应那一层**，不要给非程序员看 T3/T4 的细节；需要时向上引用。
3. 需要脚本时从 `_shared/assets/` 取，**不要重写**：

| 资产 | 用途 | 用到的层 |
|---|---|---|
| `verify-mc-status.ps1` | Minecraft 状态握手（验收） | T1 T3 |
| `ddns-selfheal.ps1` + `ddns.conf.example` | 动态域名跟随 | T1 T2 |
| `portproxy.ps1` | Windows 内核级端口转发 | T2 T3 |
| `minecraft.service` | systemd 开机自启 | T3 |
| `boot-gate.service` | 只有特定 GRUB 项才开服 | T2 T3 |
| `mc-start.sh` / `mc-stop.sh` | 无交互启停（可被一键脚本调用） | T3 |
| `one-click-start.bat` / `-stop.bat` | 桌面双击 | T1 |
| `rcon.py` | 无依赖的 RCON 客户端 | T3 |

## 设计原则（这一路总结出来的）

1. **验收必须机器可判定**：不要问"你能连吗"，跑 `verify-mc-status.ps1` 看 `version=`。
2. **一次只改一个变量**：调优（尤其性能）必须做 A/B，重复取中位数。
3. **改动必须可回滚**：每个脚本注释里写撤销命令。
4. **默认最小权限**：免密 sudo 只开放需要的命令；token 放 `C:\ProgramData\<app>\` 并收紧 ACL。
5. **不要和无视规则的东西硬碰**：固件无视 NVRAM 启动顺序时，改 Windows Boot Manager 指向 GRUB。
6. **别为小收益上复杂方案**：先测延迟/带宽，再决定要不要买中转。

## 关于 MCP

这套东西**用 Skills 表达更合适**：它们是"判断 + 流程 + 脚本"，不是一个有状态的 API 服务。
但如果要做成 MCP，建议只包一层薄壳，暴露这几个**有明确输入输出**的操作：

```
mc_status(host, port)                 -> {version, players, latency_ms}      对应 verify-mc-status.ps1
mc_start(host)                        -> {ok, port_listening, ms}            对应 mc-start.sh
mc_stop(host)                         -> {ok}                                 对应 mc-stop.sh
ddns_update(domain)                   -> {ip, changed, provider_response}     对应 ddns-selfheal.ps1
portproxy_apply(listen, target)       -> {ok}                                 对应 portproxy.ps1
```

不要把 SSH 凭据、sudo 提权、包安装这类"环境相关"的动作塞进 MCP 工具——那属于 Agent 的编排职责。

实现方式（任选）：

- **stdio MCP**：用 Node/Python 写 5 个 handler，内部调上面这些脚本，`content` 返回文本/JSON
- **不用 MCP**：把同样的能力做成一个 CLI（`mcctl status|start|stop|ddns`），Agent 通过 shell 调用即可（更简单、更可测）

推荐先做 CLI；只有当多个不同 Agent 客户端都需要复用同一份能力时，再包 MCP。
