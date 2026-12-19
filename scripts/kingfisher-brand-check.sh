#!/bin/sh
# Kingfisher fork: fails if built bundles or Swift sources still show "Silo".
# Usage: scripts/kingfisher-brand-check.sh <App.app | products dir>...
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
status=0

for target in "$@"; do
  bundles=$(find "$target" \( -name '*.app' -o -name '*.appex' \) -type d 2>/dev/null)
  [ -n "$bundles" ] || { echo "no .app or .appex under $target"; status=1; continue; }
  for b in $bundles; do
    /usr/bin/python3 "$root/scripts/kingfisher-brand-strings.py" --check "$b" | sed "s|^|$(basename "$b"): |" | grep . && status=1
  done
done

# Swift literals with the standalone word Silo. Allowed: protocol headers,
# notification names, device identity, licence text, power-assertion reason.
grep -rnE --include='*.swift' '"[^"]*\bSilo\b[^"]*"' "$root/iosApp/iosApp" "$root/iosApp/TopShelf" \
    "$root/iosApp/NotificationService" "$root/iosApp/DownloadsActivity" |
  grep -vE 'X-Silo-|Notification\.Name|[Ll]ogger[.(]|subsystem|^[^:]*:[0-9]+:[[:space:]]*///?' |
  grep -vE '/Shared/AppleDeviceIdentity\.swift:|/OpenSourceAcknowledgementsView\.swift:|reason: "Silo video playback"|Silo provides Jellyfin-compatible' &&
  status=1

[ "$status" -eq 0 ] && echo "kingfisher-brand-check: no Silo text found"
exit "$status"
