#!/usr/bin/env bash
set -euo pipefail

case "${1:-all}" in
  all) target_roots=("$HOME/.agents/skills" "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" "$HOME/.gemini/config/skills") ;;
  codex) target_roots=("$HOME/.agents/skills") ;;
  claude) target_roots=("${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills") ;;
  antigravity) target_roots=("$HOME/.gemini/config/skills") ;;
  *) printf '用法：bash scripts/install-skills.sh [all|codex|claude|antigravity] [--update]\n' >&2; exit 2 ;;
esac

mode="${2:-}"
if [[ -n "$mode" && "$mode" != --update ]]; then
  printf '用法：bash scripts/install-skills.sh [all|codex|claude|antigravity] [--update]\n' >&2
  exit 2
fi

script_root="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
checkout_parent="$HOME/.local/share"
mkdir -p -- "$checkout_parent"
checkout_parent="$(cd -P -- "$checkout_parent" && pwd)"
checkout="$checkout_parent/saichi-code-guidline"
lock="$checkout.lock"
repo_url=https::https://github.com/zhejiangsaichi/saichi-code-guidline.git
legacy_marker=.saichi-code-guidline-managed

create_checkout() (
  local staging staged_checkout revision
  revision="$(git -C "$script_root" rev-parse --verify HEAD)"
  staging="$(mktemp -d "$checkout_parent/.saichi-checkout.XXXXXX")"
  trap 'rm -rf -- "$staging"' EXIT
  staged_checkout="$staging/${checkout##*/}"
  git clone --no-hardlinks -- "$script_root" "$staged_checkout"
  git -C "$staged_checkout" checkout -B main "$revision"
  git -C "$staged_checkout" remote set-url origin "$repo_url"
  git -C "$staged_checkout" config branch.main.remote origin
  git -C "$staged_checkout" config branch.main.merge refs/heads/main
  mv -n -- "$staged_checkout" "$checkout_parent/"
  if [[ -e "$staged_checkout" ]]; then
    printf '技能仓库路径已被占用，请先检查：%s\n' "$checkout" >&2
    exit 1
  fi
)

pull_checkout() (
  cd -- "$checkout"
  if [[ "$(git symbolic-ref --quiet --short HEAD)" != main ]]; then
    printf '请先将技能仓库切回 main：%s\n' "$checkout" >&2
    exit 1
  fi
  if ! GIT_TERMINAL_PROMPT=0 GIT_ALLOW_PROTOCOL=https git -c credential.helper= \
    pull --rebase --no-autostash origin main; then
    if [[ -d "$(git rev-parse --git-path rebase-merge)" || -d "$(git rev-parse --git-path rebase-apply)" ]]; then
      git rebase --abort
    fi
    printf '无法更新技能仓库：%s\n' "$checkout" >&2
    exit 1
  fi
)

check_destination() {
  local source_dir="$1" destination="$2"
  if [[ -L "$destination" ]]; then
    [[ "$destination" -ef "$source_dir" ]] && return 0
  elif [[ ! -e "$destination" || -f "$destination/$legacy_marker" ]]; then
    return 0
  fi
  printf '已有独立安装，请先检查并移开：%s\n' "$destination" >&2
  return 1
}

install_links() (
  local target_root="$1" staging backup= source_dir skill_name destination link previous
  shift
  mkdir -p -- "$target_root"
  staging="$(mktemp -d "$target_root/.saichi-skills.XXXXXX")"
  trap 'rm -rf -- "$staging"' EXIT

  for source_dir in "$@"; do
    skill_name="${source_dir##*/}"
    if [[ -L "$target_root/$skill_name" ]]; then
      continue
    fi
    if ! MSYS=winsymlinks:nativestrict ln -s -- "$source_dir" "$staging/$skill_name" ||
       [[ ! -L "$staging/$skill_name" ]]; then
      printf '无法创建技能目录的符号链接：%s/%s\n' "$target_root" "$skill_name" >&2
      exit 1
    fi
  done

  for link in "$staging"/*; do
    [[ -L "$link" ]] || continue
    skill_name="${link##*/}"
    destination="$target_root/$skill_name"
    check_destination "$checkout/skills/$skill_name" "$destination"
    [[ ! -L "$destination" ]] || continue
    previous=
    if [[ -f "$destination/$legacy_marker" ]]; then
      if [[ -z "$backup" ]]; then
        backup="$(mktemp -d "${target_root%/}.saichi-backup.XXXXXX")"
        printf '旧版 Skill 备份目录：%s\n' "$backup"
      fi
      previous="$backup/$skill_name"
      mv -- "$destination" "$previous"
    fi
    if ! mv -n -- "$link" "$target_root/" ||
       [[ ! -L "$destination" || ! "$destination" -ef "$checkout/skills/$skill_name" ]]; then
      if [[ -n "$previous" && ! -e "$destination" && ! -L "$destination" ]]; then
        mv -n -- "$previous" "$target_root/"
      fi
      printf '无法创建技能链接，请先检查目标：%s\n' "$destination" >&2
      exit 1
    fi
    printf '已链接 %s\n' "$destination/SKILL.md"
  done
)

main() {
  local prefix origin target_root source_dir
  local -a skill_dirs=()

  if [[ "$mode" == --update && "$script_root" != "$checkout" ]]; then
    printf '请从已安装的技能仓库运行同步：%s\n' "$checkout" >&2
    exit 1
  fi
  if ! mkdir -- "$lock" 2>/dev/null; then
    printf '技能仓库正在安装或更新，请稍后重试：%s\n' "$lock" >&2
    exit 1
  fi
  trap 'rmdir -- "$lock"' EXIT

  if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
    create_checkout
  fi
  if [[ -L "$checkout" ]] ||
     ! prefix="$(git -C "$checkout" rev-parse --show-prefix 2>/dev/null)" || [[ -n "$prefix" ]] ||
     ! origin="$(git -C "$checkout" remote get-url --all origin)" ||
     [[ "$origin" != "$repo_url" ]]; then
    printf '技能仓库路径已被占用，请先检查：%s\n' "$checkout" >&2
    exit 1
  fi

  if [[ "$mode" == --update ]]; then
    pull_checkout
  elif [[ "$script_root" != "$checkout" ]]; then
    printf '安装使用共享 Skill 仓库：%s\n' "$checkout"
  fi

  for source_dir in "$checkout/skills"/*; do
    if [[ -d "$source_dir" && -f "$source_dir/SKILL.md" ]]; then
      skill_dirs+=("$source_dir")
    fi
  done
  if [[ "${#skill_dirs[@]}" -eq 0 ]]; then
    printf '找不到 Skill 源文件：%s/skills/*/SKILL.md\n' "$checkout" >&2
    exit 1
  fi
  for target_root in "${target_roots[@]}"; do
    for source_dir in "${skill_dirs[@]}"; do
      check_destination "$source_dir" "$target_root/${source_dir##*/}"
    done
  done
  for target_root in "${target_roots[@]}"; do
    install_links "$target_root" "${skill_dirs[@]}"
  done

  printf '共享规范提交 %s\n' "$(git -C "$checkout" rev-parse --short HEAD)"
}

main
