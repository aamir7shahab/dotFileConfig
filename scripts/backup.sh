#!/usr/bin/env bash
# Collect a private review snapshot; never pushes or changes system configuration.
set -euo pipefail
umask 077
. /etc/os-release
[[ "$ID" == ubuntu ]] || { echo 'This collector is for Ubuntu only.' >&2; exit 1; }
out=$(mktemp -d "$HOME/dotfiles-review-ubuntu.XXXXXXXX")
mkdir -p "$out"/{common,os/ubuntu/{gnome,apt,inventory},hardware/thinkpad-e14-gen7}
copy() {
  local src=$1 dest=$2
  if [[ -f "$src" ]]; then mkdir -p "$(dirname "$out/$dest")"; cp -L -- "$src" "$out/$dest"; fi
}
copy "$HOME/.config/ghostty/config" common/ghostty/config
copy "$HOME/.config/starship.toml" common/starship/starship.toml
copy "$HOME/.zshrc" os/ubuntu/zsh/.zshrc
copy "$HOME/.config/mimeapps.list" os/ubuntu/mimeapps.list
for f in init.lua lazy-lock.json lazyvim.json .neoconf.json stylua.toml LICENSE README.md .gitignore; do
 copy "$HOME/.config/nvim/$f" "common/nvim/$f"
done
for dir in lua plugin; do
 if [[ -d "$HOME/.config/nvim/$dir" ]]; then
  while IFS= read -r -d '' f; do copy "$f" "common/nvim/${f#"$HOME/.config/nvim/"}"; done < <(find "$HOME/.config/nvim/$dir" -type f -name '*.lua' -print0)
 fi
done
for f in settings.json keybindings.json tasks.json; do copy "$HOME/.config/Code/User/$f" "common/vscode/$f"; done
if [[ -d "$HOME/.config/Code/User/snippets" ]]; then
 while IFS= read -r -d '' f; do copy "$f" "common/vscode/snippets/${f#"$HOME/.config/Code/User/snippets/"}"; done < <(find "$HOME/.config/Code/User/snippets" -type f \( -name '*.json' -o -name '*.code-snippets' \) -print0)
fi
for f in settings.ini gtk.css; do copy "$HOME/.config/gtk-3.0/$f" "os/ubuntu/gtk-3.0/$f"; done
copy "$HOME/.config/lazygit/config.yml" common/lazygit/config.yml
# Keep device serials out of the shareable snapshot. Exact file remains on source machine.
if [[ -f "$HOME/.config/monitors.xml" ]]; then
 python3 - "$HOME/.config/monitors.xml" "$out/hardware/thinkpad-e14-gen7/monitors.redacted.xml" <<'PY'
import sys, xml.etree.ElementTree as E
root=E.parse(sys.argv[1]);
for el in root.iter('serial'): el.text='REDACTED'
root.write(sys.argv[2], encoding='unicode')
PY
fi
for name in chatgpt.sources google-chrome.sources mkasberg-ubuntu-ghostty-ubuntu-stonking.sources vscode.sources; do copy "/etc/apt/sources.list.d/$name" "os/ubuntu/apt/$name"; done
for path in desktop/interface desktop/peripherals/touchpad desktop/peripherals/mouse desktop/wm mutter shell/extensions settings-daemon/plugins/media-keys; do
 dconf dump "/org/gnome/$path/" > "$out/os/ubuntu/gnome/${path//\//_}.dconf"
done
# Record current effective preferences and app lists, not credentials or session state.
inv="$out/os/ubuntu/inventory"
cp /etc/os-release "$inv/os-release"
apt-mark showmanual > "$inv/apt-manual.txt"
dpkg-query -W -f='${Package}\t${Version}\n' > "$inv/dpkg-versions.tsv"
gnome-extensions list --enabled > "$inv/extensions-enabled.txt"
gnome-extensions list --user > "$inv/extensions-user.txt"
gnome-shell --version > "$inv/gnome-version.txt"
for device in touchpad mouse; do gsettings list-recursively "org.gnome.desktop.peripherals.$device" > "$inv/$device-effective.txt"; done
if command -v snap >/dev/null; then snap list > "$inv/snap.txt"; fi
if command -v code >/dev/null; then code --list-extensions --show-versions > "$out/common/vscode/extensions.txt"; fi
{
 for tool in ghostty starship zsh fzf zoxide lazygit nvim node npm python3 git; do
  if command -v "$tool" >/dev/null; then printf '\n=== %s ===\n' "$tool"; "$tool" --version 2>&1 || true; fi
 done
} > "$inv/tool-versions.txt"
for repo in "$HOME/.config/nvim" "$HOME/.config/zsh/plugins/fzf-tab"; do
 if git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  name=$(basename "$repo"); git -C "$repo" rev-parse HEAD > "$inv/$name-revision.txt"
  git -C "$repo" status --short > "$inv/$name-status.txt"
 fi
done
fc-list : family | sort -u | grep -i JetBrains > "$inv/nerd-fonts.txt" || true
cat > "$out/REVIEW-FIRST.txt" <<'TXT'
PRIVATE REVIEW SNAPSHOT — not ready for public GitHub.
Inspect every file for tokens, private URLs, usernames, company data, and secrets.
APT source files may contain private URLs. No keyrings are included.
Monitor serials are redacted; do not restore the redacted XML as-is.
No credentials, histories, app storage, Git metadata, binaries or biometrics intentionally collected.
TXT
printf 'Private snapshot: %s\n' "$out"
printf 'Review all files before sharing. No upload or Git operation was performed.\n'
