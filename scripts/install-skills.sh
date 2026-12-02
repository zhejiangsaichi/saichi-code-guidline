#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
skill_name=saichi-development
source_dir="$repo_root/skills/$skill_name"
marker=.saichi-code-guidline-managed

case "${1:-all}" in
  all) target_roots=("$HOME/.agents/skills" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" "$HOME/.gemini/config/skills") ;;
  codex) target_roots=("$HOME/.agents/skills") ;;
  claude) target_roots=("${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills") ;;
  antigravity) target_roots=("$HOME/.gemini/config/skills") ;;
  *) printf '用法：bash scripts/install-skills.sh [all|codex|claude|antigravity]\n' >&2; exit 2 ;;
esac

if [[ ! -f "$source_dir/SKILL.md" ]]; then
  printf '找不到 Skill 源文件：%s/SKILL.md\n' "$source_dir" >&2
  exit 1
fi

check_destination() {
  local path="$1"
  if [[ -L "$path" ]] ||
    { [[ -e "$path" ]] && [[ ! -f "$path/$marker" ]]; }; then
    printf '已有独立安装，请先检查并移开：%s\n' "$path" >&2
    return 1
  fi
}

for target_root in "${target_roots[@]}"; do
  check_destination "$target_root/$skill_name"
done

install_skill() (
  target_root="$1"
  destination="$target_root/$skill_name"
  mkdir -p -- "$target_root"

  lock="$target_root/.saichi-development.lock"
  for attempt in {1..10}; do
    if mkdir -- "$lock" 2>/dev/null; then
      break
    fi
    if [[ "$attempt" = 10 ]]; then
      printf 'Skill 正在更新或安装锁尚未释放，请稍后重试：%s\n' "$lock" >&2
      exit 1
    fi
    sleep 1
  done

  staging=
  cleanup() {
    if [[ -n "$staging" ]]; then
      if [[ -d "$staging/previous" ]] && [[ ! -e "$destination" ]]; then
        mv -- "$staging/previous" "$destination" ||
          printf '旧版本备份保留在：%s/previous\n' "$staging" >&2
      fi
      rm -rf -- "$staging/new"
      rmdir -- "$staging" 2>/dev/null || true
    fi
    rmdir -- "$lock"
  }
  trap cleanup EXIT

  check_destination "$destination"
  if [[ -d "$destination" ]] && diff -qr -x "$marker" "$source_dir" "$destination" >/dev/null; then
    printf '已是最新版 %s\n' "$destination/SKILL.md"
    exit 0
  fi

  staging="$(mktemp -d "$target_root/.saichi-development.XXXXXX")"
  cp -R -- "$source_dir" "$staging/new"
  touch -- "$staging/new/$marker"

  if [[ -d "$destination" ]]; then
    mv -- "$destination" "$staging/previous"
  fi
  mv -- "$staging/new" "$destination"
  rm -rf -- "$staging/previous"
  printf '已安装 %s\n' "$destination/SKILL.md"
)

for target_root in "${target_roots[@]}"; do
  install_skill "$target_root"
done
