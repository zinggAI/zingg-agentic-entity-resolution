#!/bin/sh
# Install the zingg-agentic-entity-resolution skill for the AI coding agents on this machine.
#
#   curl -fsSL https://github.com/zinggAI/zingg-agentic-entity-resolution/releases/latest/download/install.sh | sh
#
# Options (pass after `sh -s --` when piping):
#   --agent <list>    comma-separated: claude,codex,gemini,grok (default: every agent found)
#   --project         install into the current directory instead of your home directory
#   --version <tag>   a release tag such as v0.1.1 (default: latest)
#
# Claude Code users can also install with /plugin; see the README.
set -eu

NAME=zingg-agentic-entity-resolution
REPO=zinggAI/zingg-agentic-entity-resolution
AGENTS=""
PROJECT=0
VERSION=latest

while [ $# -gt 0 ]; do
  case "$1" in
    --agent) AGENTS=$(echo "${2:?--agent needs a value}" | tr ',' ' '); shift 2 ;;
    --agent=*) AGENTS=$(echo "${1#*=}" | tr ',' ' '); shift ;;
    --project) PROJECT=1; shift ;;
    --version) VERSION=${2:?--version needs a value}; shift 2 ;;
    --version=*) VERSION=${1#*=}; shift ;;
    -h|--help) sed -n '2,13p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "error: unknown option $1" >&2; exit 2 ;;
  esac
done

need() { command -v "$1" >/dev/null 2>&1 || { echo "error: $1 is required" >&2; exit 1; }; }
need curl
need unzip

if [ "$PROJECT" = 1 ]; then BASE=$(pwd); else BASE=$HOME; fi

skills_dir() {
  case "$1" in
    claude) echo "$BASE/.claude/skills" ;;
    codex)  echo "$BASE/.agents/skills" ;;
    gemini) echo "$BASE/.gemini/skills" ;;
    grok)   echo "$BASE/.grok/skills" ;;
    *) echo "error: unknown agent '$1' (use claude, codex, gemini or grok)" >&2; exit 2 ;;
  esac
}

found() {
  case "$1" in
    claude) [ -d "$HOME/.claude" ] || command -v claude >/dev/null 2>&1 ;;
    codex)  [ -d "$HOME/.codex" ]  || command -v codex  >/dev/null 2>&1 ;;
    gemini) [ -d "$HOME/.gemini" ] || command -v gemini >/dev/null 2>&1 ;;
    grok)   [ -d "$HOME/.grok" ]   || command -v grok   >/dev/null 2>&1 ;;
  esac
}

for a in $AGENTS; do skills_dir "$a" >/dev/null; done

if [ -z "$AGENTS" ]; then
  for a in claude codex gemini grok; do
    if found "$a"; then AGENTS="$AGENTS $a"; fi
  done
  if [ -z "$AGENTS" ]; then
    echo "error: no supported agent found. Pick one with --agent claude|codex|gemini|grok" >&2
    exit 1
  fi
fi

if [ -n "${ZINGG_SKILL_DOWNLOAD_URL:-}" ]; then
  URL=$ZINGG_SKILL_DOWNLOAD_URL   # for testing against a local build
elif [ "$VERSION" = latest ]; then
  URL="https://github.com/$REPO/releases/latest/download"
else
  URL="https://github.com/$REPO/releases/download/$VERSION"
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "Downloading $NAME ($VERSION)..."
curl -fsSL "$URL/$NAME.zip" -o "$TMP/$NAME.zip"
curl -fsSL "$URL/SHA256SUMS" -o "$TMP/SHA256SUMS"

expected=$(awk -v f="$NAME.zip" '$2 == f || $2 == "*"f { print $1 }' "$TMP/SHA256SUMS")
if command -v sha256sum >/dev/null 2>&1; then
  actual=$(sha256sum "$TMP/$NAME.zip" | awk '{print $1}')
else
  actual=$(shasum -a 256 "$TMP/$NAME.zip" | awk '{print $1}')
fi
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
  echo "error: checksum mismatch for $NAME.zip" >&2
  exit 1
fi

unzip -q "$TMP/$NAME.zip" -d "$TMP/unpacked"

for a in $AGENTS; do
  dir=$(skills_dir "$a")
  mkdir -p "$dir"
  rm -rf "${dir:?}/$NAME"
  cp -R "$TMP/unpacked/$NAME" "$dir/$NAME"
  echo "Installed for $a: $dir/$NAME"
done

echo "Done. Restart your agent, then ask it to find duplicates in your data with Zingg."
