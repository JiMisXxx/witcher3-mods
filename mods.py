#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""巫师3 MOD 仓库索引查询工具（只读查询与 git 状态查看）。"""
import argparse
import json
import os
import subprocess
import sys

BASE = os.path.dirname(os.path.abspath(__file__))
INDEX_PATH = os.path.join(BASE, "mods-index.json")


def load_index():
    with open(INDEX_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


def match_text(entry, keyword):
    kw = keyword.lower()
    fields = [
        entry.get("name", ""),
        entry.get("mod_id", ""),
        entry.get("branch", ""),
        entry.get("worktree", ""),
        entry.get("source_dir", ""),
        entry.get("vortex_mod_dir") or "",
        entry.get("game_mod_dir") or "",
        entry.get("notes") or "",
    ] + list(entry.get("keywords", []))
    return any(kw in str(x).lower() for x in fields)


def find_mods(index, keyword):
    if not keyword:
        return index["mods"]
    return [m for m in index["mods"] if match_text(m, keyword)]


def one_mod(index, keyword):
    hits = find_mods(index, keyword)
    if not hits:
        raise SystemExit("未找到匹配的 MOD: " + keyword)
    if len(hits) > 1:
        print("匹配到多个 MOD，请使用更精确的关键词：", file=sys.stderr)
        for m in hits:
            print("  %s | %s | %s" % (m["name"], m["mod_id"], m["branch"]), file=sys.stderr)
        raise SystemExit(2)
    return hits[0]


def git(entry, args):
    p = subprocess.run(
        ["git", "-C", entry["worktree"]] + args,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if p.returncode != 0:
        print(p.stdout)
        print(p.stderr, file=sys.stderr)
        raise SystemExit(p.returncode)
    return p.stdout.rstrip()


def print_entry(m):
    print("名称:     %s" % m["name"])
    print("MOD ID:   %s" % m["mod_id"])
    print("分支:     %s" % m["branch"])
    print("Worktree: %s" % m["worktree"])
    print("源目录:   %s" % m["source_dir"])
    print("Vortex:   %s" % (m.get("vortex_mod_dir") or "(无)"))
    print("游戏目录: %s" % m.get("game_mod_dir", ""))
    print("优先级:   %s  启用: %s" % (m.get("priority"), m.get("enabled")))
    if m.get("keywords"):
        print("关键词:   %s" % ", ".join(m["keywords"]))
    if m.get("notes"):
        print("备注:     %s" % m["notes"])


def cmd_list(index, args):
    print("%-28s %-38s %-9s %-7s %s" % ("MOD ID", "分支", "优先级", "启用", "Worktree"))
    for m in index["mods"]:
        print("%-28s %-38s %-9s %-7s %s" % (
            m["mod_id"], m["branch"], m.get("priority"), m.get("enabled"), m["worktree"]
        ))


def cmd_find(index, args):
    hits = find_mods(index, " ".join(args.keyword))
    if not hits:
        print("未找到匹配的 MOD")
        return
    for m in hits:
        print("%s | %s | %s" % (m["name"], m["mod_id"], m["branch"]))
        print("  worktree: %s" % m["worktree"])
        print("  source:   %s" % m["source_dir"])
        print("  vortex:   %s" % (m.get("vortex_mod_dir") or "(无)"))


def cmd_show(index, args):
    print_entry(one_mod(index, " ".join(args.keyword)))


def cmd_path(index, args):
    m = one_mod(index, " ".join(args.keyword))
    print("worktree=%s" % m["worktree"])
    print("source=%s" % m["source_dir"])
    print("vortex=%s" % (m.get("vortex_mod_dir") or ""))
    print("game=%s" % (m.get("game_mod_dir") or ""))


def cmd_status(index, args):
    mods = find_mods(index, " ".join(args.keyword)) if args.keyword else index["mods"]
    for m in mods:
        print("=== %s (%s)" % (m["name"], m["branch"]))
        print(git(m, ["status", "--short", "--branch"]))


def cmd_diff(index, args):
    mods = find_mods(index, " ".join(args.keyword)) if args.keyword else index["mods"]
    for m in mods:
        print("=== %s (%s)" % (m["name"], m["branch"]))
        out = git(m, ["diff", "--stat"])
        print(out if out else "(无未提交改动)")


def cmd_log(index, args):
    m = one_mod(index, " ".join(args.keyword))
    print(git(m, ["log", "--oneline", "-n", str(args.number)]))


def main():
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    parser = argparse.ArgumentParser(description="巫师3 MOD 索引与 git 状态查询")
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("list", help="列出全部 MOD 与分支/worktree")
    p = sub.add_parser("find", help="按关键词搜索 MOD")
    p.add_argument("keyword", nargs="+")
    p = sub.add_parser("show", help="显示单个 MOD 的完整路径映射")
    p.add_argument("keyword", nargs="+")
    p = sub.add_parser("path", help="输出单个 MOD 的 worktree/source/vortex/game 路径")
    p.add_argument("keyword", nargs="+")
    p = sub.add_parser("status", help="查看一个或全部 worktree 的 git 状态")
    p.add_argument("keyword", nargs="*")
    p = sub.add_parser("diff", help="查看一个或全部 worktree 的未提交差异统计")
    p.add_argument("keyword", nargs="*")
    p = sub.add_parser("log", help="查看单个 MOD 的最近提交")
    p.add_argument("keyword", nargs="+")
    p.add_argument("-n", "--number", type=int, default=5)

    args = parser.parse_args()
    index = load_index()
    handlers = {
        "list": cmd_list,
        "find": cmd_find,
        "show": cmd_show,
        "path": cmd_path,
        "status": cmd_status,
        "diff": cmd_diff,
        "log": cmd_log,
    }
    handlers[args.cmd](index, args)


if __name__ == "__main__":
    main()
