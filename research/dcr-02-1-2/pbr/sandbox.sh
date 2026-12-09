#!/bin/bash
# Root orchestration only on the hosted disposable runner. Worker never runs as root.
set -euo pipefail
[[ $# == 8 ]]
uid="$1"; gid="$2"; py="$3"; source="$4"; bridge="$5"; job="$6"; sentinel="$7"; hostnet="$8"
[[ "$uid" =~ ^[0-9]+$ && "$gid" =~ ^[0-9]+$ && "$uid" != 0 ]]
[[ "$(readlink /proc/self/ns/net)" != "$hostnet" ]]
[[ -f "$sentinel" && -d "$job" && -d "$source" && -d "$bridge" && -x "$py" ]]
[[ "$py" == /*/venv/bin/python ]]
venv="$(dirname "$(dirname "$py")")"
root="$(mktemp -d /tmp/apex-pbr-root.XXXXXXXX)"
cleanup() { umount -R "$root" || true; rmdir "$root" || true; }
trap cleanup EXIT
mount -t tmpfs -o nodev,nosuid,size=128m tmpfs "$root"
bind_ro() {
    mkdir -p "$root$2"
    mount --bind "$1" "$root$2"
    mount -o remount,bind,ro,nodev,nosuid "$root$2"
}
bind_ro /usr /usr
bind_ro /lib /lib
bind_ro /lib64 /lib64
bind_ro /opt/hostedtoolcache /opt/hostedtoolcache
bind_ro "$venv" "$venv"
bind_ro "$source" /source
bind_ro "$bridge" /bridge
mkdir -p "$root/job" "$root/tmp"
chmod 1777 "$root/tmp"
mount --bind "$job" "$root/job"
mount -o remount,bind,nodev,nosuid,noexec "$root/job"
# No /proc, /sys, host /etc, home, or inherited secrets mounted.
chroot "$root" /usr/bin/setpriv --reuid "$uid" --regid "$gid" --clear-groups \
  --no-new-privs --bounding-set=-all --inh-caps=-all --ambient-caps=-all \
  /usr/bin/env -i PATH=/usr/bin LANG=C.UTF-8 HOME=/tmp APEX_OUTSIDE_SENTINEL="$sentinel" \
  "$py" -I -B /bridge/pbr_bridge.py
