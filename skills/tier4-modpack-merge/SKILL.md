---
name: tier4-modpack-merge
description: "把多个 Minecraft 优化模组真合并成单一 jar 的工程方法：ASM 剥离 @Mod、吸收嵌套 jarjar、注册 mixin 配置与 AccessTransformer、合并 META-INF/services；以及用可复现 A/B 测量证明合并后没有性能回退。Use when merging/absorbing mods into one jar, building a standalone optimization mod, or validating that a merge did not regress performance or compatibility."
---

# 第四层：整合包模组合并工程（MC 模组开发可用）

背景：NeoForge 21.1.268（MC 1.21.1），目标是把多个优化模组**合并进一个 jar**，同时不破坏兼容性与性能。

## 一、先判断：能不能合并

| 情况 | 能否真合并 | 处理 |
|---|---|---|
| 纯 mixin/工具类模组 | ✅ | 吸收类 + 注册其 mixin config |
| 带 `META-INF/services` | ✅ | 合并同名 service 文件内容 |
| 带 AccessTransformer | ✅ | 提取 `.cfg` 并在 `neoforge.mods.toml` 注册 |
| 自身是 JarJar 嵌套（`META-INF/jarjar/*.jar`） | ✅ | 递归处理嵌套 jar |
| **注册了自定义网络 payload**（`modid:xxx`） | ❌ | 保持 JarJar 内嵌（payload 命名空间绑定 modId） |
| 依赖自身 modId 做配置/数据文件路径 | ⚠️ | 需验证，通常可保留内嵌 |
| AGPL / ARR 许可 | ❌ | 只能外置分发 |

实测教训：

- ModernFix 的 payload `modernfix:mark_client_load_finished` 合并后客户端直接断开
- FerriteCore 合并后触发 ModernFix 的"缺少性能模组"警告页，且吞掉 quickPlay

**结论**：这两个只能内嵌（JarJar），不要强行吸收。

## 二、真合并的实现步骤

```text
1. 解压待吸收 jar → 得到 .class / .json / META-INF
2. 用 ASM 删除类上的 @Mod 注解（否则 FML 报 dangling_entrypoint）
   —— 只处理被吸收的 jar，不要动自己的主类
3. 把类复制进目标 jar（注意包名冲突）
4. 递归处理吸收包里的 META-INF/jarjar/*.jar
5. 合并 META-INF/services/*（同名文件按行合并去重）
6. 提取 accesstransformer.cfg → 在 mods.toml 注册 [[accessTransformers]]
7. 自动发现 *.mixins.json / *.mixin.json（排除 *.fabric.* 与 client 专属），
   在 mods.toml 注册 [[mixins]]，side 按内容判定
8. 复制 LICENSE 到 licenses/<modid>/
```

关键坑：

- 只剥离**被吸收**模组的 `@Mod`；把自己也剥了会导致模组不加载
- mixin 配置文件名大小写与单复数都要覆盖（`*.mixins.json` / `*.mixin.json`）
- service 文件漏合并 → 运行时报 `No implementation found for ...PlatformService`
- AT 漏注册 → 运行时 `IllegalAccessError`

## 三、A/B 性能验证（这部分比合并更难）

原则：**一次只改一个变量，重复取中位数，场景必须幂等**。

```text
[环境] 固定世界、固定镜头、固定时长（30–40 s）、关闭全屏
[采样] 每秒写一行指标（FPS/实体/区块/内存）到日志
[判定] 取中位数与 p10，不用单点读数（同配置两次可差 200 FPS）
[重置] 每次测试前从 pristine 世界复制，避免实体累积
```

实测结论（供参考量级）：

| 改动 | 收益 |
|---|---|
| createbetterfps（物品场景，开光影） | +3.9% |
| 同上（静态动能场景） | 0%，无可测差异 |
| Lithium | 中位数 +12.9%，p10 +46% |
| 光影本身 | 约 −60% FPS |

**负面结果同样是结果**：测不出差异就写"无可测差异"，不要编造百分比。

## 四、产物变体

```text
build.ps1 -Version 1.6.0            # 双端
build.ps1 -Side server              # 服务端（剔除 client-only 模组）
build.ps1 -Exclude createbetterfps  # 单模块剔除，用于 A/B
```

服务端产物验收：`Failed to select mixin config` 计数应为 0；
残留的 `Attempted to load class ... invalid dist` 一般来自第三方模组的可选兼容扫描，无害。

## 五、许可与分发

| 许可 | 允许合并？ | 义务 |
|---|---|---|
| MIT / Apache-2.0 | ✅ | 保留版权声明 |
| LGPL | ✅（动态链接式） | 保留声明、可替换 |
| AGPL | ❌ | 整个作品需 AGPL，通常不放 |
| All Rights Reserved | ❌ | 只能外置 jar |

合并后在 `licenses/` 保留各模组原始许可文件。

## 六、交付前检查

```text
[ ] 客户端启动无 mixin 报错（mixin failures = 0）
[ ] mod 列表里只出现目标 modId（被吸收的 modId 应消失）
[ ] 服务端产物能启动到 "Done"
[ ] 关键功能手测：物品栏、动能机器、载具物理、区块加载
[ ] 与已知不兼容版本互斥（如 Sodium 0.8.14-beta 与 Veil 4.3.2）
[ ] 每种合并/不合并的决定写进模块清单文档
```
