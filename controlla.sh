#!/bin/bash
# After a reboot: did the kext act, and does the menu bar match the real charge? Writes nothing.
kextstat 2>/dev/null | grep -q local.PercentualeReale && echo "ok  PercentualeReale loaded" || echo "NO  PercentualeReale not loaded"
F=$(ioreg -rw0 -d1 -c IOPMrootDomain | sed -n 's/.*IOPMBatteryPercentageFactors" = //p')
[ "$F" = 25600 ] && echo "ok  factors 0-100: no stretching" || echo "NO  factors: ${F:-missing} (24340 = Apple's 20-95)"
S=$(date -r "$(sysctl -n kern.boottime | sed 's/.*{ sec = \([0-9]*\),.*/\1/')" '+%Y-%m-%d %H:%M:%S')
E=$(/usr/bin/log show --start "$S" --predicate 'process=="kernel" && eventMessage CONTAINS "BAT0._B"' --style compact 2>/dev/null | grep -c 'BAT0._B')
[ "$E" = 0 ] && echo "ok  no ACPI errors on the battery" || echo "NO  $E ACPI errors on the battery (is ECEnabler working?)"
B=$(pmset -g batt | grep -oE '[0-9]+%' | tr -d %)
if [ -z "$B" ]; then echo "NO  battery not seen"; else
pmset -g rawbatt | grep -oE 'Cap=[0-9]+: FCC=[0-9]+' | tr -dc '0-9\n:' | awk -F: -v b="$B" '$2>0{r=100*$1/$2; d=b-r; if(d<0)d=-d; printf "%s  menu bar %s%%, real %.1f%%\n", (d<=1.5?"ok":"NO"), b, r}'
fi
