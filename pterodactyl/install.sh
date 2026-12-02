#!/bin/bash
# Motion Server - Pterodactyl install script (runs in ghcr.io/pterodactyl/installers:debian, server files in /mnt/server).
# Downloads the linux-x64 release from github.com/REALJasonAU/MotionServer, checks its SHA-256 against the release's
# SHA256SUMS.txt, and unpacks it. It needs only bash, coreutils, grep, sed, tar and gzip, plus curl or wget: no package
# manager at install time (old installer images can't fetch packages any more). It never accepts Mojang's EULA:
# eula.txt is created with eula=false.
set -uo pipefail
REPO="REALJasonAU/MotionServer"
SERVER_DIR="${SERVER_DIR:-/mnt/server}"
VERSION="${VERSION:-latest}"
API="${MOTION_RELEASE_API:-https://api.github.com/repos/$REPO/releases}" # overridable for dry runs

fail() {
    echo "Motion Server install FAILED: $*" >&2
    exit 1
}

# curl or wget, with retries; nothing else to download with is a clear failure, not a half install.
fetch() {
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --retry 3 --retry-delay 2 -o "$2" "$1"
    elif command -v wget >/dev/null 2>&1; then
        wget -q --tries=3 -O "$2" "$1"
    else
        fail "the install container has neither curl nor wget"
    fi
}

for tool in grep sed tar gzip sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || fail "the install container is missing '$tool'"
done

mkdir -p "$SERVER_DIR" || fail "can't create $SERVER_DIR"
cd "$SERVER_DIR" || fail "can't enter $SERVER_DIR"

# The release's JSON from the GitHub API, read with grep and sed (no jq needed).
if [ -z "$VERSION" ] || [ "$VERSION" = "latest" ]; then
    fetch "$API?per_page=1" release.json || fail "couldn't reach the GitHub API at $API"
else
    fetch "$API/tags/$VERSION" release.json || fail "no release $VERSION at $API (check the Version variable)"
fi

TAG="$(grep -o '"tag_name": *"[^"]*"' release.json | head -n1 | sed 's/.*"\([^"]*\)"$/\1/')"
asset() { grep -o '"browser_download_url": *"[^"]*'"$1"'"' release.json | head -n1 | sed 's/.*"\([^"]*\)"$/\1/'; }
TAR_URL="$(asset 'linux-x64\.tar\.gz')"
ZIP_URL="$(asset 'linux-x64\.zip')"
SUMS_URL="$(asset 'SHA256SUMS\.txt')"
rm -f release.json
[ -n "$TAG" ] || fail "the release answer had no tag (GitHub API rate limit? try again later)"
[ -n "$SUMS_URL" ] || fail "release $TAG has no SHA256SUMS.txt"
[ -n "$TAR_URL" ] || [ -n "$ZIP_URL" ] || fail "release $TAG has no linux-x64 download"

URL="${TAR_URL:-$ZIP_URL}"
NAME="$(basename "$URL")"
echo "Installing Motion Server $TAG ($NAME)"
fetch "$URL" "$NAME" || fail "couldn't download $URL"
fetch "$SUMS_URL" SHA256SUMS.txt || fail "couldn't download $SUMS_URL"
EXPECTED="$(grep -E " [*]?$NAME$" SHA256SUMS.txt | head -n1 | sed 's/ .*//')" # "hash  name" or "hash *name"
ACTUAL="$(sha256sum "$NAME" | sed 's/ .*//')"
if [ -z "$EXPECTED" ] || [ "$EXPECTED" != "$ACTUAL" ]; then
    rm -f "$NAME" SHA256SUMS.txt
    fail "SHA-256 mismatch for $NAME (expected '$EXPECTED', got '$ACTUAL')"
fi

# A .tar.gz unpacks with tar everywhere; a .zip (older releases) with whatever the image has.
case "$NAME" in
    *.tar.gz) tar -xzf "$NAME" || fail "couldn't unpack $NAME" ;;
    *.zip)
        if command -v unzip >/dev/null 2>&1; then unzip -o -q "$NAME"
        elif command -v busybox >/dev/null 2>&1 && busybox unzip >/dev/null 2>&1; then busybox unzip -o -q "$NAME"
        elif command -v bsdtar >/dev/null 2>&1; then bsdtar -xf "$NAME"
        elif command -v python3 >/dev/null 2>&1; then python3 -m zipfile -e "$NAME" .
        else fail "release $TAG is a .zip and nothing here can unpack it (install v0.2.1 or later, which has a .tar.gz)"
        fi || fail "couldn't unpack $NAME" ;;
esac

rm -f "$NAME" SHA256SUMS.txt start.bat
[ -f motion-server ] || fail "the download didn't contain motion-server"
chmod +x motion-server start.sh 2>/dev/null
[ -x motion-server ] || fail "couldn't make motion-server executable"
# The operator accepts Mojang's EULA themselves (the EULA variable, or eula.txt); the installer never does.
if [ ! -f eula.txt ]; then
    printf '#Set eula=true only if you agree to https://aka.ms/MinecraftEULA\neula=false\n' > eula.txt
fi

echo "Motion Server $TAG installed in $SERVER_DIR"
