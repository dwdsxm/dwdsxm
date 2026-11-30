#!/usr/bin/env python3
"""敏感信息扫描（失败项阻断，提示项仅告警）。

失败项（会让 CI 红）：
  * OpenSSH / RSA 私钥正文
  * GitHub Token（ghp_ / github_pat_）
  * DuckDNS 等服务的 token= 明文
  * 非 noreply 的邮箱地址（提交历史里出现过泄漏事故）
  * 密码赋值（password= / passwd= 后跟非占位值）

提示项（仅打印，不阻断；本项目**有意公开**的部分网络信息）：
  * 公网 IP、DuckDNS 域名、内网网段、MAC 地址
"""
from __future__ import annotations

import re
import sys

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKIP_DIRS = {".git", "node_modules", "__pycache__", ".venv"}
SKIP_SUFFIX = {".zip", ".png", ".jpg", ".jpeg", ".gif", ".jar", ".zst", ".lz4", ".db", ".idx", ".bin"}
SKIP_PATH_PARTS = {"coo-mc-kb/references"}  # 大体积索引数据

FAIL_PATTERNS = [
    ("OpenSSH 私钥", re.compile(r"-----BEGIN (?:OPENSSH|RSA|EC|DSA) PRIVATE KEY-----")),
    ("GitHub Token", re.compile(r"\b(?:ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})")),
    ("明文 token", re.compile(r"(?i)\btoken\s*=\s*[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")),
    ("明文密码", re.compile(r"(?i)\b(?:password|passwd)\s*[:=]\s*[\"'](?!\$\{|<|xxx|YOUR|CHANGE|example|test123|changeme)[^\"']{6,}[\"']")),
    ("非 noreply 邮箱", re.compile(r"\b[A-Za-z0-9._%+-]+@(?!users\.noreply\.github\.com)[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b")),
]

HINT_PATTERNS = [
    ("公网 IP", re.compile(r"\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b")),
    ("DuckDNS 域名", re.compile(r"\b[A-Za-z0-9-]+\.duckdns\.org\b")),
    ("MAC 地址", re.compile(r"\b(?:[0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2}\b")),
]

ALLOW_EMAILS = {"noreply@github.com", "users.noreply.github.com"}


def iter_files():
    for p in ROOT.rglob("*"):
        if not p.is_file():
            continue
        rel = p.relative_to(ROOT)
        rel_posix = rel.as_posix()
        if any(part in SKIP_DIRS for part in rel.parts):
            continue
        if any(part in rel_posix for part in SKIP_PATH_PARTS):
            continue
        if p.suffix.lower() in SKIP_SUFFIX:
            continue
        if rel_posix in {"scripts/pii-scan.py", "scripts/validate-frontmatter.py"}:
            continue
        yield p, rel_posix


def main() -> int:
    failures = 0
    hints = 0
    scanned = 0
    for path, rel in iter_files():
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        scanned += 1
        for lineno, line in enumerate(text.splitlines(), 1):
            for label, rx in FAIL_PATTERNS:
                m = rx.search(line)
                if not m:
                    continue
                if label == "非 noreply 邮箱" and m.group(0) in ALLOW_EMAILS:
                    continue
                print(f"::error file={rel},line={lineno}::{label}: {m.group(0)[:60]}")
                failures += 1
            for label, rx in HINT_PATTERNS:
                if rx.search(line):
                    hints += 1

    print(f"scanned {scanned} files, {failures} blocking, {hints} informational (public network info is expected)")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())

