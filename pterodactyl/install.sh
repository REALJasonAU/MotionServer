#!/bin/bash
# Motion Server - Pterodactyl install script (runs in ghcr.io/pterodactyl/installers:debian, server files in /mnt/server).
# Downloads the linux-x64 release zip from github.com/REALJasonAU/MotionServer, checks its SHA-256 against the
# release's SHA256SUMS.txt, and unpacks it. It never accepts Mojang's EULA: eula.txt is created with eula=false.
set -euo pipefail
REPO="REALJasonAU/MotionServer"
SERVER_DIR="${SERVER_DIR:-/mnt/server}"
VERSION="${VERSION:-latest}"

if ! command -v jq >/dev/null || ! command -v unzip >/dev/null || ! command -v curl >/dev/null; then
    apt-get update -qq && apt-get install -y -qq curl jq unzip ca-certificates >/dev/null
fi

mkdir -p "$SERVER_DIR"
cd "$SERVER_DIR"
API="${MOTION_RELEASE_API:-https://api.github.com/repos/$REPO/releases}" # overridable for dry runs
if [ -z "$VERSION" ] || [ "$VERSION" = "latest" ]; then
    RELEASE_JSON="$(curl -fsSL "$API?per_page=1" | jq '.[0]')" # newest release, pre-releases included
else
    RELEASE_JSON="$(curl -fsSL "$API/tags/$VERSION")"
fi

TAG="$(echo "$RELEASE_JSON" | jq -r '.tag_name')"
ZIP_URL="$(echo "$RELEASE_JSON" | jq -r '.assets[] | select(.name | test("linux-x64\.zip$")) | .browser_download_url' | head -n1)"
SUMS_URL="$(echo "$RELEASE_JSON" | jq -r '.assets[] | select(.name == "SHA256SUMS.txt") | .browser_download_url' | head -n1)"
if [ -z "$ZIP_URL" ] || [ "$ZIP_URL" = "null" ] || [ -z "$SUMS_URL" ] || [ "$SUMS_URL" = "null" ]; then
    echo "Release $TAG has no linux-x64 zip or SHA256SUMS.txt" >&2
    exit 1
fi

ZIP_NAME="$(basename "$ZIP_URL")"
echo "Installing Motion Server $TAG ($ZIP_NAME)"
curl -fsSL -o "$ZIP_NAME" "$ZIP_URL"
curl -fsSL -o SHA256SUMS.txt "$SUMS_URL"
EXPECTED="$(grep " $ZIP_NAME\$" SHA256SUMS.txt | awk '{print $1}')"
ACTUAL="$(sha256sum "$ZIP_NAME" | awk '{print $1}')"
if [ -z "$EXPECTED" ] || [ "$EXPECTED" != "$ACTUAL" ]; then
    echo "SHA-256 mismatch for $ZIP_NAME (expected '$EXPECTED', got '$ACTUAL')" >&2
    rm -f "$ZIP_NAME" SHA256SUMS.txt
    exit 1
fi

unzip -o -q "$ZIP_NAME" -d .
rm -f "$ZIP_NAME" SHA256SUMS.txt start.bat
chmod +x motion-server
# The operator accepts Mojang's EULA themselves (the EULA variable, or eula.txt); the installer never does.
if [ ! -f eula.txt ]; then
    printf '#Set eula=true only if you agree to https://aka.ms/MinecraftEULA\neula=false\n' > eula.txt
fi

echo "Motion Server $TAG installed"
