#!/bin/sh
# Builds the web version and serves it on the local network, to try it on a phone.
set -eu

VERSION="4.8-stable"
SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"
FILE="Godot_v${VERSION}_export_templates.tpz"
URL="https://github.com/godotengine/godot/releases/download/${VERSION}/${FILE}"
PORT="${PORT:-8060}"

usage() {
    cat <<EOF
Usage: game/tools/web.sh COMMAND

  templates [FILE]  Get the official web template of Godot ${VERSION} (1.3 GB
                    download, or FILE if already on disk), check it, keep 10 MB.
  build [FOLDER]    Export the game (default game/build/web).
  serve [FOLDER]    Serve a build on this computer's local address only.

PORT changes the port (default 8060). Nothing is published online.
EOF
}

folder="${2:-}"
[ -z "$folder" ] || [ "$1" = templates ] || { mkdir -p "$folder" && folder="$(cd "$folder" && pwd)"; }
cd "$(dirname "$0")/.."
folder="${folder:-$PWD/build/web}"
case "${1:-}" in
templates)
    mkdir -p build/templates
    archive="${2:-}"
    if [ -z "$archive" ]; then
        archive="$(mktemp -d)/$FILE"
        trap 'rm -f "$archive"' EXIT
        curl -fL -o "$archive" "$URL"
    fi
    echo "$SHA512  $archive" | shasum -a 512 -c -
    unzip -ojq "$archive" "templates/web_nothreads_release.zip" -d build/templates
    ;;
build)
    [ -f build/templates/web_nothreads_release.zip ] || { echo "Run '$0 templates' first" >&2; exit 1; }
    mkdir -p "$folder" build
    touch build/.gdignore
    godot --headless --path . --import >/dev/null 2>&1
    godot --headless --path . --quiet --export-release Web "$folder/index.html"
    du -sh "$folder"
    ;;
serve)
    [ -f "$folder/index.html" ] || { echo "Run '$0 build' first" >&2; exit 1; }
    address="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || hostname -I 2>/dev/null | cut -d' ' -f1)"
    [ -n "$address" ] || { echo "No local network address found" >&2; exit 1; }
    echo "Open http://$address:$PORT on a phone connected to the same Wi-Fi. Ctrl+C stops."
    exec python3 -I tools/web_serve.py "$address" "$PORT" "$folder"
    ;;
*)
    usage
    [ "${1:-}" = "--help" ]
    ;;
esac
