#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
[[ $EUID != 0 ]] || { echo 'Run as your desktop user, not root.' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && ( $VERSION_ID == 26.04 || $VERSION_ID == 26.10 ) && $(uname -m) == x86_64 ]] || { echo 'Only Ubuntu 26.04 or 26.10 x86_64 is implemented.' >&2; exit 1; }
phase=both
if [[ ${1:-} == --system-only ]]; then phase=system; shift; elif [[ ${1:-} == --user-only ]]; then phase=user; shift; fi
for arg in "$@"; do
  case "$arg" in -K|--ask-become-pass|-b|--become|--become=*|--become-user*|--become-method*) echo 'Do not use become flags with split phases.' >&2; exit 1;; esac
done
if [[ ! -x /usr/bin/ansible-playbook ]]; then
  for arg in "$@"; do [[ $arg != --check && $arg != -C ]] || { echo 'Install ansible-core first for check mode.' >&2; exit 1; }; done
  sudo apt-get update
  sudo apt-get install -y ansible-core
fi
if [[ $phase != user ]]; then
  echo 'System phase: reviewed repository code will execute as root. Authenticate with sudo.'
  sudo -H /usr/bin/ansible-playbook -i localhost, -c local ansible/system.yml "$@" -e "desktop_user=$(id -un)"
fi
if [[ $phase != system ]]; then
  echo 'User phase: restoring desktop-user configuration.'
  /usr/bin/ansible-playbook -i localhost, -c local ansible/user.yml "$@"
fi
