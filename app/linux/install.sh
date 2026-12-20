#!/bin/sh
# Usage: ./linux/install.sh [path to Flutter release bundle]
set -eu
cd "$(dirname "$0")/.."
bundle=${1:-build/linux/x64/release/bundle}
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
id=org.xvgviewer.Viewer
dest="$data/$id"
test -x "$bundle/xvg_viewer" || { echo "Build the Linux release bundle first." >&2; exit 1; }
mkdir -p "$dest" "$data/applications" "$data/mime/packages"
cp -R "$bundle/." "$dest/"
install -Dm644 assets/xvg-viewer.png "$data/icons/hicolor/512x512/apps/$id.png"
install -m644 "linux/$id.xml" "$data/mime/packages/"
escaped=$(printf '%s' "$dest/xvg_viewer" | sed 's/[&|]/\\&/g; s/%/%%/g')
sed "s|^Exec=.*|Exec=\"$escaped\" %F|" "linux/$id.desktop" > "$data/applications/$id.desktop"
update-mime-database "$data/mime"
update-desktop-database "$data/applications"
