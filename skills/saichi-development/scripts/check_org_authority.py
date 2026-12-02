#!/usr/bin/env python3
"""赛齿全仓「组织架构唯一延伸铁律」自动拦截门禁脚本。

检查仓库相对基准分支（默认 origin/main 或 github/main）新增/修改的生产代码行，拦截：
1. 写死真人员工姓名（测试文件、历史迁移与文档除外）；
2. 新建以 person TEXT PRIMARY KEY 为主键且无 user_id 的孤立名单表；
3. 新增 *_MANAGERS / *_EDITORS / *_APPROVERS 等环境变量人名白名单读取；
4. 写死部门数量或岗位数量（如 len(x.Departments) != 9）。
"""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys

FORBIDDEN_REAL_NAMES = (
    "潘煜达",
    "李铭燚",
    "俞建龙",
    "俞萧安",
    "李光耀",
    "姬传硕",
    "郑强",
    "黄艳红",
    "黄小艺",
    "阳志雄",
    "李意龙",
    "芦可依",
    "田盛",
    "童燕萍",
    "舒郭锋",
    "叶淑萍",
    "钱青青",
    "俞利红",
    "桂佳乐",
    "刘金晓",
    "赵芷琪",
    "郭廿栖",
)

CODE_SUFFIXES = {".py", ".go", ".ts", ".tsx", ".js", ".jsx", ".html", ".sql", ".json"}

SKIP_PARTS = (
    "/tests/",
    "/test/",
    "/testdata/",
    "/__tests__/",
    "/docs/",
    "/design/",
    "/migrations/",
    "/.git/",
    "/node_modules/",
)

ENV_ROSTER_RE = re.compile(
    r"""(?:os\.Getenv|os\.getenv|_parse_env_names)\(\s*["'][A-Z0-9_]*(?:_MANAGERS|_EDITORS|_APPROVERS|_VIEWERS|_OWNERS|_HANDLERS|_HEIRS)["']"""
)
PERSON_PK_RE = re.compile(r"""\bperson\s+TEXT\s+PRIMARY\s+KEY\b""", re.IGNORECASE)
HARDCODED_ORG_LEN_RE = re.compile(
    r"""\blen\([^)]*\.(?:Departments|Depts|Roles)\)\s*(?:!=|==)\s*[1-9]\d*"""
)


def is_checked_prod_file(rel_path: str) -> bool:
    norm = "/" + rel_path.replace("\\", "/").lstrip("/")
    name = pathlib.PurePosixPath(norm).name
    suffix = pathlib.PurePosixPath(norm).suffix.lower()
    if suffix not in CODE_SUFFIXES:
        return False
    if any(p in norm for p in SKIP_PARTS):
        return False
    if (
        name.endswith("_test.go")
        or name.endswith("_test.py")
        or name.startswith("test_")
        or ".test." in name
        or ".spec." in name
        or name in {"package.json", "pnpm-lock.yaml", "tsconfig.json", "check_org_authority.py"}
    ):
        return False
    if "seed" in name.lower() or "flat_middle" in name.lower() or "legacy" in name.lower():
        return False
    return True


def strip_comment(line: str, suffix: str) -> str:
    s = line.strip()
    if suffix == ".py" and s.startswith("#"):
        return ""
    if suffix in {".go", ".ts", ".tsx", ".js", ".jsx"} and (
        s.startswith("//") or s.startswith("/*") or s.startswith("*")
    ):
        return ""
    if suffix == ".sql" and s.startswith("--"):
        return ""
    return line


def detect_base_ref(repo: pathlib.Path, explicit_base: str | None) -> str | None:
    if explicit_base:
        return explicit_base
    for candidate in ("origin/main", "github/main", "HEAD~1"):
        res = subprocess.run(
            ["git", "-C", str(repo), "rev-parse", "--verify", candidate],
            capture_output=True,
            text=True,
        )
        if res.returncode == 0:
            return candidate
    return None


def scan_diff(repo: pathlib.Path, base_ref: str) -> list[str]:
    mb = subprocess.run(
        ["git", "-C", str(repo), "merge-base", base_ref, "HEAD"],
        capture_output=True,
        text=True,
    )
    diff_target = mb.stdout.strip() if mb.returncode == 0 and mb.stdout.strip() else base_ref
    cmd = ["git", "-C", str(repo), "diff", "--unified=0", diff_target, "--"]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        return []
    violations: list[str] = []
    cur_file = ""
    cur_line = 0
    for raw in res.stdout.splitlines():
        if raw.startswith("+++ b/"):
            cur_file = raw[6:].strip()
            continue
        if raw.startswith("@@ "):
            m = re.search(r"\+(\d+)", raw)
            cur_line = int(m.group(1)) if m else 0
            continue
        if not cur_file or not is_checked_prod_file(cur_file):
            continue
        if raw.startswith("+") and not raw.startswith("+++"):
            added = raw[1:]
            suffix = pathlib.PurePosixPath(cur_file).suffix.lower()
            code = strip_comment(added, suffix)
            if code:
                check_line(cur_file, cur_line, code, violations)
            cur_line += 1
    return violations


def check_line(rel_path: str, line_no: int, code: str, out: list[str]) -> None:
    if "org-authority: allow" in code:
        return
    for name in FORBIDDEN_REAL_NAMES:
        if name in code:
            out.append(
                f"{rel_path}:{line_no}: 严禁在生产代码中写死真人员工姓名「{name}」，请改从组织架构席位或权限中心动态读取"
            )
    if ENV_ROSTER_RE.search(code):
        out.append(
            f"{rel_path}:{line_no}: 严禁新增环境变量人名白名单（*_MANAGERS/*_EDITORS 等），请改走组织架构席位或统一权限"
        )
    if PERSON_PK_RE.search(code):
        out.append(
            f"{rel_path}:{line_no}: 严禁新建以 person TEXT PRIMARY KEY 为主键的表，必须绑定稳定 user_id"
        )
    if HARDCODED_ORG_LEN_RE.search(code):
        out.append(
            f"{rel_path}:{line_no}: 严禁写死部门或岗位数量校验，必须动态兼容组织架构调整"
        )


def scan_files(repo: pathlib.Path, rel_paths: list[str]) -> list[str]:
    violations: list[str] = []
    for rel in rel_paths:
        if not is_checked_prod_file(rel):
            continue
        fp = repo / rel
        if not fp.is_file():
            continue
        suffix = fp.suffix.lower()
        for idx, raw in enumerate(fp.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
            code = strip_comment(raw, suffix)
            if code:
                check_line(rel, idx, code, violations)
    return violations


def main() -> int:
    parser = argparse.ArgumentParser(description="检查组织架构唯一延伸铁律")
    parser.add_argument("--repo", default=".", help="目标 Git 仓库目录")
    parser.add_argument("--base", default=None, help="对比基准引用（如 origin/main）")
    parser.add_argument("--files", nargs="*", help="指定直接全量扫描的相对文件路径")
    args = parser.parse_args()

    repo = pathlib.Path(args.repo).resolve()
    violations: list[str] = []
    if args.files:
        violations.extend(scan_files(repo, args.files))
    else:
        base = detect_base_ref(repo, args.base)
        if base:
            violations.extend(scan_diff(repo, base))

    if violations:
        sys.stderr.write("违反《组织架构唯一延伸铁律》（共 %d 处）：\n" % len(violations))
        for v in violations:
            sys.stderr.write("  - " + v + "\n")
        return 1
    print("组织架构唯一延伸铁律检查通过。")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
