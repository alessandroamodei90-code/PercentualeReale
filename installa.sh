#!/bin/bash
# Adds PercentualeReale.kext to OpenCore. Saves config.plist before changing it.
#   bash installa.sh chiavetta             USB stick mounted as /Volumes/TAHOE, for a first test
#   sudo bash installa.sh interna          internal EFI (disk0s1)
#   bash installa.sh prova "" /path/to/OC  any OpenCore folder
#   ... --annulla                              removes the kext and its entry
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; K="$H/build/PercentualeReale.kext"
case "${1:-}" in
  chiavetta) U=/Volumes/TAHOE/EFI/OC ;;
  interna)
    [ "$(id -u)" = 0 ] || { echo "sudo needed"; exit 1; }
    D=disk0s1
    diskutil info $D | grep -q 'Device Location: *Internal' || { echo "$D is not internal: stopping"; exit 1; }
    mp() { diskutil info $D | sed -n 's/^ *Mount Point: *//p'; }
    [ -n "$(mp)" ] || diskutil mount $D >/dev/null
    U="$(mp)/EFI/OC" ;;
  prova) U="${3:?OC folder}" ;;
  *) sed -n 2,6p "$0"; exit 1 ;;
esac
[ -f "$U/config.plist" ] || { echo "OpenCore not found in $U"; exit 1; }
[ -d "$K" ] || { echo "$K is missing: run kext/build.sh"; exit 1; }
C="$U/config-prima-PercentualeReale.plist"
[ -f "$C" ] || cp -X "$U/config.plist" "$C"
python3 -I - "$U/config.plist" "${2:-}" <<'P'
import os, plistlib, sys
path, mode = sys.argv[1:]
with open(path, 'rb') as f: c = plistlib.load(f)
kexts = c['Kernel']['Add']
kexts[:] = [k for k in kexts if k['BundlePath'] != 'PercentualeReale.kext']
if mode != '--annulla':
    kexts.append(dict(Arch='x86_64', BundlePath='PercentualeReale.kext', Comment='Real battery percentage', Enabled=True,
        ExecutablePath='Contents/MacOS/PercentualeReale', MaxKernel='25.99.99', MinKernel='25.0.0', PlistPath='Contents/Info.plist'))
with open(path + '.new', 'wb') as f: plistlib.dump(c, f, sort_keys=False)
P
plutil -lint "$U/config.plist.new" >/dev/null
rm -rf "$U/Kexts/PercentualeReale.kext"
[ "${2:-}" = --annulla ] || COPYFILE_DISABLE=1 cp -RX "$K" "$U/Kexts/"
mv "$U/config.plist.new" "$U/config.plist"
sync
[ "${2:-}" = --annulla ] && echo "Removed from $U. Reboot." || echo "Installed in $U. Reboot."
