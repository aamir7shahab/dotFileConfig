#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
[[ $EUID != 0 ]] || { echo 'Run as your desktop user, not root.' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 26.10 && $(uname -m) == x86_64 ]] || { echo 'Only Ubuntu 26.10 x86_64 is implemented.' >&2; exit 1; }
if ! command -v ansible-playbook >/dev/null; then
  for arg in "$@"; do [[ $arg != --check && $arg != -C ]] || { echo 'Install ansible-core first for check mode.' >&2; exit 1; }; done
  sudo apt-get update
  sudo apt-get install -y ansible-core
fi
exec ansible-playbook -i localhost, -c local ansible/site.yml --ask-become-pass "$@"
