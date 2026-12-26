#!/bin/sh
# Run by Start-Mac.command after package verification. No head unit writes.
set -eu
umask 077
cd "$(dirname "$0")"
base="$HOME/F15-FSC-Backups"
[ ! -L "$base" ] || exit 1
mkdir -p "$base"
chmod 700 "$base"
dir=$(mktemp -d "$base/$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
trap 'rc=$?; if [ "$rc" != 0 ]; then echo "FSC snapshot incomplete. Stop. Keep partial data private in $dir" >&2; fi' EXIT
echo "Reading both FSC stores twice. Local destination $dir"
remote=$(cat F15-PowerShell/fsc-read.txt)
cd "$dir"
if [ -n "${CPA_SOCKET:-}" ]; then set -- -S "$CPA_SOCKET" -o BatchMode=yes; else set --; fi
ssh "$@" -T -o ConnectTimeout=10 -o HostKeyAlgorithms=+ssh-rsa -o MACs=+hmac-sha1 root@169.254.199.99 "$remote" > transfer.partial
export LC_ALL=C
exec 3<transfer.partial
total=0
store() {
  IFS= read -r header <&3
  if [ "$1" = KISS ]; then
    [ "$header" = 'F15FSC1 KISS PAIR' ] || exit 1
    bytes=$(wc -c < transfer.partial)
    pair=$((bytes - total - ${#header} - 1 - 11))
    [ "$pair" -gt 0 ] && [ $((pair % 2)) -eq 0 ] || exit 1
    n=$((pair / 2))
    total=$((total + 6))
  else
    n=${header#"F15FSC1 $1 "}
  fi
  case "$n" in ''|0*|*[!0-9]*) exit 1;; esac
  [ "${#n}" -le 8 ] && [ "$n" -le 67108864 ] || exit 1
  total=$((total + ${#header} + 1 + 2*n + 5))
  for copy in first second; do
    if [ "$1" = KISS ] && [ "$copy" = second ]; then
      IFS= read -r midpoint <&3
      [ "$midpoint" = NEXT2 ] || exit 1
    fi
    dd bs="$n" count=1 <&3 > "$2.$copy" 2>/dev/null
    [ "$(wc -c < "$2.$copy")" -eq "$n" ] || exit 1
  done
  IFS= read -r footer <&3
  [ "$footer" = "$3" ] || exit 1
  cmp -s "$2.first" "$2.second" || exit 1
  tr -d '\000\377' < "$2.first" > check.partial
  [ -s check.partial ] || exit 1
  rm check.partial "$2.second"
}
store OMAP pers_NBTCarHUSwt END1
store KISS SWT END2
exec 3<&-
[ "$(wc -c < transfer.partial)" -eq "$total" ] || exit 1
for f in pers_NBTCarHUSwt SWT; do mv "$f.first" "$f"; done
shasum -a 256 pers_NBTCarHUSwt SWT > SHA256SUMS
shasum -a 256 -c SHA256SUMS
rm transfer.partial
printf '%s\n' 'F15 v1.1.0 raw FSC snapshot (two matching reads). Keep private.' 'hu-omap /var/opt/sys/persistence/early/pers_NBTCarHUSwt' 'KISS /var/opt/sys/persistence/kiss/SWT' 'Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations. Option 7 saves raw stores. E-Sys cannot import those files directly. Raw restoration is unproven.' > COMPLETE.txt
echo "Both FSC stores verified at $dir. Keep private. Restore unproven. Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations. E-Sys cannot import raw snapshots directly."
