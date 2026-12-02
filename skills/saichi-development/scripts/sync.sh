#!/usr/bin/env bash
set -euo pipefail

case "${1:-all}" in
  all|codex|claude|antigravity) tool="${1:-all}" ;;
  *) printf '用法：bash sync.sh [all|codex|claude|antigravity]\n' >&2; exit 2 ;;
esac

source_repo=zhejiangsaichi/saichi-code-guidline.git
checkout="$(mktemp -d)"
trap 'rm -rf -- "$checkout"' EXIT

if command -v gh >/dev/null &&
  GIT_TERMINAL_PROMPT=0 git -c 'credential.https://github.com.helper=' \
    -c 'credential.https://github.com.helper=!gh auth git-credential' \
    clone --depth 1 --branch main "https://github.com/$source_repo" "$checkout/guidelines"; then
  :
elif ! GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND='ssh -o BatchMode=yes -o ConnectTimeout=8' \
  git clone --depth 1 --branch main "git@github.com:$source_repo" "$checkout/guidelines"; then
  printf '无法从 GitHub 获取最新开发规范；已安装版本仍可读取。\n' >&2
  exit 1
fi

# Release the installed script before the installer replaces its directory.
exec bash -s -- "$checkout" "$tool" <<'INSTALL'
set -euo pipefail
checkout="$1"
trap 'rm -rf -- "$checkout"' EXIT
bash "$checkout/guidelines/scripts/install-skills.sh" "$2"
printf '已核对共享规范提交 %s\n' "$(git -C "$checkout/guidelines" rev-parse --short HEAD)"
INSTALL
