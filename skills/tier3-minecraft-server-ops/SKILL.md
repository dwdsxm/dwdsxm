---
name: tier3-minecraft-server-ops
description: "Minecraft 1.21.x NeoForge 专用服务器搭建与运维：服务端安装、mods 一致性、Chunky 预生成 A/B 基准、RCON 开停、systemd 开机自启、DDNS 与端口转发链路。Use when building, tuning, or troubleshooting a modded Minecraft dedicated server (NeoForge/Forge/Fabric) that friends connect to."
---

# 第三层：Minecraft 专用服务器运维（服务器搭建可用）

适用范围：NeoForge/Forge/Fabric 的 **1.21.x** 专用服务器（dedicated server）。
实测环境：NeoForge 21.1.268 + Create 6.0.10 + Sable 2.0.6 + Aeronautics 1.3.3。

## 一、装服务端（无 GUI，纯命令行）

```bash
mkdir -p ~/mc && cd ~/mc
curl -sL -o installer.jar "https://maven.neoforged.net/releases/net/neoforged/neoforge/21.1.268/neoforge-21.1.268-installer.jar"
java -jar installer.jar --installServer .
# 之后启动：
java @user_jvm_args.txt @libraries/net/neoforged/neoforge/21.1.268/unix_args.txt nogui
```

要点：

- **不要用 `java -jar`**，NeoForge 生成的 `unix_args.txt`/`win_args.txt` 才是正确入口
- `user_jvm_args.txt` 里写 `-Xmx<大小>G`
- 首次启动生成 `eula.txt`，改成 `eula=true` 再启动
- 启动成功的标志是日志里的 `Done (x.xxx s)!`

## 二、mods 一致性（客户端连不上最常见的原因）

规则：**服务端有的模组，客户端必须有且版本一致**；客户端多出来的纯客户端模组无所谓。

| 类别 | 例子 | 服务端需要？ |
|---|---|---|
| 内容模组（加方块/物品/维度） | Create、Aeronautics、Deep Seas、Atmospherics | ✅ 必须 |
| 性能模组（双端） | Lithium、c2me、Krypton | ✅ 建议同版本 |
| 纯客户端模组 | Sodium、Iris、Colorwheel、JEI | ❌ 不需要 |
| 服务端工具 | Chunky、spark | ❌ 客户端不需要 |

排查口诀：客户端报 `Incompatible mod set` 或进服后缺注册项 → 对比两边 `mods/` 目录清单。

## 三、Chunky 预生成基准（A/B 方法论）

想验证一个世界生成优化到底快多少，**必须量化**，别凭感觉：

```text
1. 固定 seed，删除旧 world
2. RCON: chunky radius 512 ; chunky start
3. 等日志出现 "Task finished ... Processed: N chunks ... Total time: 0:00:SS"
4. 只改一个变量（如换 c2me 版本），重复 3 次取中位数
```

实测数据（4225 区块，同机对比）：

| 配置 | Windows | Linux |
|---|---|---|
| 无 c2me | 47 s | 47 s |
| + c2me | 20 s | **17 s** |
| 启动 `Done` | 4.6 s | **3.1 s** |

结论：c2me 的收益集中在并发路径，Linux 上更明显（2.76× vs 2.35×）。

## 四、RCON 开停（比 kill 安全）

`server.properties`：

```properties
enable-rcon=true
rcon.port=25575
rcon.password=<随机串>
```

关服：`/stop`（保存世界）而不是 `kill -9`。
无 `mcrcon` 依赖的实现：`_shared/assets/rcon.py`。

## 五、开机自启（推荐 systemd）

```bash
sudo cp _shared/assets/minecraft.service /etc/systemd/system/minecraft-<name>.service
# 改 User/WorkingDirectory/ExecStart 后
sudo systemctl daemon-reload && sudo systemctl enable --now minecraft-<name>
```

`KillSignal=SIGINT` 让服务端走 Ctrl+C 的正常退出（会保存世界）；

## 六、把服务器暴露给朋友

完整链路（实测可用）：

```
朋友 → 公网 IP:25565（前置机 portproxy）
          → 内网游戏机:25565（服务端）
```

- 前置机 Windows：`netsh interface portproxy add v4tov4 listenport=25565 connectaddress=<游戏机IP> connectport=25565`
- 再加一条 443 的转发，应对只放行 80/443 的校园网
- 游戏机用**静态 IP**（`nmcli ... ipv4.method manual`），否则重启后 portproxy 指向失效
- 公网 IP 动态 → 配 DuckDNS，见 tier1

## 七、验收清单（每项都要机器可判定）

```text
[ ] 服务端日志有 "Done (...)"
[ ] ss -ltn 显示 0.0.0.0:25565
[ ] 前置机 portproxy 规则存在
[ ] 前置机 → 游戏机 25565 可建立 TCP
[ ] 公网 IP:25565 的 Minecraft 状态握手返回 version=<目标版本>
[ ] 域名解析到当前公网 IP（TTL 60s）
[ ] 客户端 mods 与服务端内容模组版本一致
```

握手脚本：`_shared/assets/verify-mc-status.ps1`

## 八、性能诊断顺序

1. `mspt` / TPS（>50 mspt 说明服务端算力不足）
2. 视距 `view-distance`（每降 2 格区块加载量显著下降）
3. 区块生成并发（c2me 一类）
4. 实体数量（刷怪塔、载具聚集）
5. 最后才怀疑网络

## 九、已知限制

- Sable 的原生库没有 **macOS ARM64**，Apple Silicon 上无法运行
- c2me 与 dynview/betterchunkloading 同服会崩（需 cupboard），不要无脑叠加
- 部分优化模组对客户端/服务端 dist 敏感，服务端包要排除 client-only 模组
