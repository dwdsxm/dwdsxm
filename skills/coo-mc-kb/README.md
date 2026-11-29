# coo-mc-kb · Minecraft 1.21.1 Mojmap 知识库

把本地的 Minecraft 1.21.1 源码扫描成可查询的索引，让 Agent 能快速定位类/方法/字段，而不是每次都全文搜索。

## 仓库里有什么 / 没什么

| 内容 | 在哪里 |
|---|---|
| 7 篇结构文档（`references/**/*.md`） | ✅ 本仓库 |
| 3 个构建/查询脚本（`scripts/*.py`） | ✅ 本仓库 |
| **索引数据（68 MB）** | ⬇️ 通过 [Releases](../../releases) 下载，**不进 git 历史** |

数据文件：`minecraft-1.21.1.sqlite`（40.6 MB）、`members.jsonl`（20.2 MB）、`class-index.json`（6.6 MB）、`package-index.json`、`manifest.json`、`topic-routes.json`。

## 数据里到底有什么

只包含**元数据**，不包含 Minecraft 源码正文：

```json
{"owner":"com.mojang.blaze3d.Blaze3D","side":"client","system":"rendering",
 "kind":"method","name":"process","return_type":"void",
 "parameters":"RenderPipeline p_166119_, float p_166120_",
 "modifiers":["public","static"],"signature":"void process(...)","line":12}
```

- `classes` 表：FQN、简单名、包名、`source_path`（**相对** java 路径）、侧（client/server）、系统分类、声明行号、行数、字节数、继承/实现/导入/注解、方法数/字段数
- `members` 表：方法/字段签名（**无方法体**）
- `summary` 字段最长 168 字符，是生成的元数据摘要，不含源码
- FTS5 全文索引（`class_search` / `member_search`）

## 怎么重建

```bash
python3 scripts/mc1211_build_kb.py --help     # 指向你自己的 Minecraft 源码目录
```

脚本会让你提供本地 Mojmap 源码路径，索引输出到 `references/minecraft-1.21.1/data/`。

## 怎么查询

```bash
python3 scripts/mc1211_query.py --sqlite references/minecraft-1.21.1/data/minecraft-1.21.1.sqlite search "Blaze3D"
python3 scripts/find_callers.py --sqlite ... --method net.minecraft.world.entity.Entity#tick
```

> `mc1211_query.py` 的 `source` 命令需要你本地的源码 zip，仓库不提供。

## 归属与许可

- Minecraft 及其 Java 源码版权归 **Mojang Studios / Microsoft** 所有。本索引是从**使用者本地的源码**提取的元数据（类名、方法签名、位置），不包含源码正文；使用前请确保你持有合法的 Minecraft 副本。
- 结构文档与脚本为本仓库原创整理，MIT 许可。
- 若你是权利人并认为本索引不当，请提 issue，我们会移除相关数据。
