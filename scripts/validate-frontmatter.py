#!/usr/bin/env python3
"""校验 skills/*/SKILL.md 的 YAML frontmatter。

规则：
  * 每个 skills/<tier>/SKILL.md（不含 _shared、coo-mc-kb）必须有 frontmatter
  * 必须包含 name 与 description
  * name 必须等于所在目录名
  * frontmatter 不得使用 tab 缩进
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKILLS = ROOT / "skills"
EXCLUDE = {"_shared", "coo-mc-kb"}


def fail(msg: str) -> None:
    print(f"::error::{msg}")


def main() -> int:
    if not SKILLS.is_dir():
        fail("找不到 skills/ 目录")
        return 1

    errors = 0
    checked = 0
    for d in sorted(SKILLS.iterdir()):
        if not d.is_dir() or d.name in EXCLUDE:
            continue
        skill = d / "SKILL.md"
        if not skill.is_file():
            fail(f"{d.name}: 缺少 SKILL.md")
            errors += 1
            continue
        checked += 1
        text = skill.read_text(encoding="utf-8", errors="replace")
        if not text.startswith("---"):
            fail(f"{d.name}: SKILL.md 未以 frontmatter 开头")
            errors += 1
            continue
        end = text.find("\n---", 3)
        if end < 0:
            fail(f"{d.name}: frontmatter 未闭合")
            errors += 1
            continue
        block = text[3:end]
        if "\t" in block:
            fail(f"{d.name}: frontmatter 含 tab，请用空格")
            errors += 1
        name = re.search(r"(?m)^name:\s*(.+?)\s*$", block)
        desc = re.search(r"(?m)^description:\s*(.+?)\s*$", block)
        if not name:
            fail(f"{d.name}: frontmatter 缺少 name")
            errors += 1
        elif name.group(1).strip().strip('"').strip("'") != d.name:
            fail(f"{d.name}: name 与目录名不一致（{name.group(1).strip()}）")
            errors += 1
        if not desc or not desc.group(1).strip():
            fail(f"{d.name}: frontmatter 缺少 description")
            errors += 1

    print(f"checked {checked} skills, {errors} error(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
