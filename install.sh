#!/bin/bash
# Links the plugin into the shell's plugins folder and turns it on.
# ./install.sh --remove undoes it.
set -euo pipefail
here="$(dirname "$(readlink -f "$0")")"
id="$(jq -r .id "$here/manifest.json")"
link="$HOME/.config/omarchy/plugins/$id"

if [[ ${1:-} == --remove ]]; then
  omarchy-plugin-disable "$id" 2>/dev/null || true
  [[ -L $link ]] && rm "$link"
  exit 0
fi

mkdir -p "$(dirname "$link")"
ln -sfn "$here" "$link"
for (( attempt = 0; attempt < 40; attempt++ )); do
  omarchy-plugin-list --json | jq -e --arg id "$id" 'any(.[]; .id == $id)' >/dev/null && break
  sleep 0.05
done
omarchy-plugin-enable "$id"
