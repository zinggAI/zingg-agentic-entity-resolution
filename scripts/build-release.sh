#!/bin/sh
# Build the release downloads into dist/.
# Usage: scripts/build-release.sh <version> [source-dir]
#   e.g. scripts/build-release.sh 0.1.2
# source-dir is a checkout of the release tag (default: this repo). It lets the
# current scripts build an older tag. Fails if its manifests do not carry <version>.
set -eu

NAME=zingg-agentic-entity-resolution
VERSION=${1:?usage: $0 <version>}
VERSION=${VERSION#v}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SRC=$(cd "${2:-$ROOT}" && pwd)
DIST="$ROOT/dist"

cd "$SRC"

# Manifests must match the version being released.
check() {
  actual=$(jq -r "$2" "$1")
  if [ "$actual" != "$VERSION" ]; then
    echo "error: $1 has version $actual, expected $VERSION" >&2
    exit 1
  fi
}
check .claude-plugin/plugin.json .version
check .claude-plugin/marketplace.json '.plugins[0].version'
check gemini-extension.json .version

rm -rf "$DIST"
mkdir -p "$DIST"
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

# 1. The skill folder alone: claude.ai / Claude Desktop upload, or unzip into any agent's skills folder.
mkdir -p "$STAGE/skill"
cp -R "skills/$NAME" "$STAGE/skill/"
cp LICENSE "$STAGE/skill/$NAME/"
(cd "$STAGE/skill" && zip -qrX "$DIST/$NAME.zip" "$NAME")

# 2. Project bundle: unzip at a project root for AGENTS.md agents (Codex, Cursor, Grok, ...).
mkdir -p "$STAGE/project"
cp -R AGENTS.md skills LICENSE "$STAGE/project/"
(cd "$STAGE/project" && zip -qrX "$DIST/$NAME-project.zip" AGENTS.md skills LICENSE)

# 3. Gemini CLI extension, gemini-extension.json at the archive root.
#    Published under platform names because Gemini CLI picks a release file by
#    {platform}.{name}.{ext}; a generic file is only used when it is the only one.
mkdir -p "$STAGE/gemini"
cp -R gemini-extension.json GEMINI.md skills LICENSE "$STAGE/gemini/"
(cd "$STAGE/gemini" && zip -qrX "$STAGE/gemini.zip" gemini-extension.json GEMINI.md skills LICENSE)
for platform in darwin linux win32; do
  cp "$STAGE/gemini.zip" "$DIST/$platform.$NAME.zip"
done

# 4. SKILL.md on its own, for agents without skill support, and the installer.
cp "skills/$NAME/SKILL.md" "$DIST/SKILL.md"
cp "$ROOT/install.sh" "$DIST/install.sh"

# 5. Checksums.
(cd "$DIST" && if command -v sha256sum >/dev/null 2>&1; then sha256sum -- *; else shasum -a 256 -- *; fi > "$STAGE/SHA256SUMS")
mv "$STAGE/SHA256SUMS" "$DIST/SHA256SUMS"

echo "Built $NAME $VERSION:"
ls -1 "$DIST"
