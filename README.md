# PercentualeReale

🇬🇧 **English** · 🇮🇹 [Italiano](README.it.md)

A small kext that makes **macOS show the real battery percentage** on Intel hackintosh laptops
("percentuale reale" is Italian for "real percentage").

With many Intel MacBook models in SMBIOS, macOS shows a few points more than the BIOS, Windows or Linux:

| Real charge | macOS shows | With this kext |
|---|---|---|
| 20% | 20% | 20% |
| 50% | 52% | 50% |
| 70% | 73% | 70% |
| 80% | 84% | 80% |
| 95% | 100% | 95% |

## Do you need it?

```bash
ioreg -rw0 -d1 -c IOPMrootDomain | grep IOPMBatteryPercentageFactors
```

- `24340`: yes, macOS is stretching the percentage.
- Nothing, or another value: this kext would do nothing.

`pmset -g rawbatt` shows the real figures: `Cap` divided by `FCC`.

## ⚠️ Read this first

**Tested on one laptop only:** Huawei MateBook D16 2024 (i5-12450H), SMBIOS MacBookPro16,2, macOS 26.7.5 (Darwin 25.6.0),
OpenCore. It booted correctly from a USB stick and from the internal disk, with the menu bar matching the real charge.

- **Not checked:** sleep and wake, other laptops, other macOS versions.
- **One unexplained event:** in one of the boots with this kext the I2C trackpad was not detected; a restart fixed it.
  Nothing links it to the kext, but the cause was not found.
- Try it from a USB stick first. Reports are welcome in the issues.

You will see 100% only when the battery is really full.

## How it works

1. The board file of many MacBooks (in `X86PlatformPlugin.kext`) has `PublishBatteryFactors = true`.
2. With it, X86PlatformPlugin publishes `IOPMBatteryPercentageFactors = 0x5F14` on `IOPMrootDomain`: 0x14 = 20 and
   0x5F = 95.
3. `powerd` reads the two numbers once and stretches the range 20–95% to 20–100%.

The kext waits for X86PlatformPlugin to be published and replaces `0x5F14` with `0x6400` (0 and 100) before `powerd`
reads it. With those numbers the formula changes nothing. Any value other than `0x5F14` is left alone.

It changes that one registry property: no Lilu, no code patching, no hardware access. Battery health and capacity
are not altered.

This was worked out from the binaries of macOS 26.7.5. The `PublishBatteryFactors` key is also described in VirtualSMC's
[SMCKeys.txt](https://github.com/acidanthera/VirtualSMC/blob/master/Docs/SMCKeys.txt).

### Why not CPUFriend?

[CPUFriend](https://github.com/acidanthera/CPUFriend) can load a board file with `PublishBatteryFactors = false`, and that
did remove the stretching. On this laptop, though, the battery disappeared in both boots tried with it: ECEnabler was
loaded but not working, and it may not happen on yours. (Found later: its hook on `AppleACPIEC` was sometimes missing; this
laptop now reads the battery through an SSDT instead.)

## Build and install

Needs the Xcode Command Line Tools.

```bash
./fetch-deps.sh     # MacKernelSDK (commit 05094e5) into deps/
./kext/build.sh     # -> build/PercentualeReale.kext
```

The compiled kext is also in the [Releases](../../releases) page.

1. Copy `PercentualeReale.kext` to `EFI/OC/Kexts` and add it to `Kernel → Add` in `config.plist`. The script does both and
   saves the old `config.plist`:
   ```bash
   bash installa.sh prova "" /path/to/EFI/OC
   ```
   The `chiavetta` (USB stick) and `interna` (internal disk) shortcuts have this machine's volume name and `disk0s1`
   written in: check them before using them.
2. Reboot and run `bash controlla.sh`: every line should start with `ok`.

To remove it: `bash installa.sh prova --annulla /path/to/EFI/OC`.

The script limits the kext to Darwin 25 (macOS 26), the only version it was tested on.

## Credits

- [MacKernelSDK](https://github.com/acidanthera/MacKernelSDK) by Acidanthera: kernel headers.
- Apple's published [PowerManagement](https://github.com/apple-oss-distributions/PowerManagement) sources, used to
  understand `powerd`. No code was taken from them.

Written for the [Hackintosh-Tahoe-Matebook-D16-2024](https://github.com/alessandroamodei90-code/Hackintosh-Tahoe-Matebook-D16-2024)
project with the help of Claude (Anthropic). Not affiliated with Apple or Huawei.

## Licence

MIT – see [LICENSE](LICENSE).
