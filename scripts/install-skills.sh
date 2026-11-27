#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
skill_name=saichi-development
source_dir="$repo_root/skills/$skill_name"
marker=.saichi-code-guidline-managed

case "${1:-all}" in
  all) target_roots=("$HOME/.agents/skills" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills") ;;
  codex) target_roots=("$HOME/.agents/skills") ;;
  claude) target_roots=("${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills") ;;
  *) printf '用法：bash scripts/install-skills.sh [all|codex|claude]\n' >&2; exit 2 ;;
esac

if [[ ! -f "$source_dir/SKILL.md" ]]; then
  printf '找不到 Skill 源文件：%s/SKILL.md\n' "$source_dir" >&2
  exit 1
fi

for target_root in "${target_roots[@]}"; do
  destination="$target_root/$skill_name"
  if [[ -L "$destination" ]] ||
    { [[ -e "$destination" ]] && [[ ! -f "$destination/$marker" ]]; }; then
    printf '已有独立安装，请先检查并移开：%s\n' "$destination" >&2
    exit 1
  fi
done

install_skill() (
  target_root="$1"
  destination="$target_root/$skill_name"
  mkdir -p -- "$target_root"
  staging="$(mktemp -d "$target_root/.saichi-development.XXXXXX")"
  cleanup() {
    if [[ -d "$staging/previous" ]] && [[ ! -e "$destination" ]]; then
      mv -- "$staging/previous" "$destination" ||
        printf '旧版本备份保留在：%s/previous\n' "$staging" >&2
    fi
    rm -rf -- "$staging/new"
    rmdir -- "$staging" 2>/dev/null || true
  }
  trap cleanup EXIT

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
