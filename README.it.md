# PercentualeReale

🇬🇧 [English](README.md) · 🇮🇹 **Italiano**

Un piccolo kext che fa mostrare a **macOS la percentuale reale della batteria** sui portatili hackintosh Intel.

Con molti modelli di MacBook Intel nello SMBIOS, macOS mostra qualche punto in più di BIOS, Windows o Linux:

| Carica reale | macOS mostra | Con questo kext |
|---|---|---|
| 20% | 20% | 20% |
| 50% | 52% | 50% |
| 70% | 73% | 70% |
| 80% | 84% | 80% |
| 95% | 100% | 95% |

## Ti serve?

```bash
ioreg -rw0 -d1 -c IOPMrootDomain | grep IOPMBatteryPercentageFactors
```

- `24340`: sì, macOS sta ritoccando la percentuale.
- Niente, o un altro valore: questo kext non farebbe nulla.

`pmset -g rawbatt` mostra i dati reali: `Cap` diviso `FCC`.

## ⚠️ Da leggere prima

**Provato su un solo portatile:** Huawei MateBook D16 2024 (i5-12450H), SMBIOS MacBookPro16,2, macOS 26.7.5
(Darwin 25.6.0), OpenCore. Si è avviato correttamente da chiavetta e dal disco interno, con la barra dei menu uguale
alla carica reale.

- **Non verificato:** stop e risveglio, altri portatili, altre versioni di macOS.
- **Un episodio non spiegato:** in uno degli avvii con questo kext il trackpad I2C non è stato rilevato; è bastato
  riavviare. Nulla lo collega al kext, ma la causa non è stata trovata.
- Provalo prima da una chiavetta. Segnalazioni benvenute nelle issue.

Vedrai 100% solo a batteria davvero piena.

## Come funziona

1. Il file di modello di molti MacBook (dentro `X86PlatformPlugin.kext`) contiene `PublishBatteryFactors = true`.
2. Con quell'opzione X86PlatformPlugin pubblica `IOPMBatteryPercentageFactors = 0x5F14` su `IOPMrootDomain`:
   0x14 = 20 e 0x5F = 95.
3. `powerd` legge i due numeri una volta sola e stira l'intervallo 20–95% su 20–100%.

Il kext aspetta che X86PlatformPlugin venga pubblicato e sostituisce `0x5F14` con `0x6400` (0 e 100) prima che `powerd`
lo legga. Con quei numeri la formula non cambia nulla. Qualsiasi valore diverso da `0x5F14` non viene toccato.

Cambia solo quella proprietà del registro: niente Lilu, nessuna modifica al codice, nessun accesso all'hardware.
Salute e capacità della batteria non vengono alterate.

Tutto questo è stato ricavato dai binari di macOS 26.7.5. La chiave `PublishBatteryFactors` è descritta anche in
[SMCKeys.txt](https://github.com/acidanthera/VirtualSMC/blob/master/Docs/SMCKeys.txt) di VirtualSMC.

### Perché non CPUFriend?

[CPUFriend](https://github.com/acidanthera/CPUFriend) può caricare un file di modello con `PublishBatteryFactors = false`,
e così il ritocco spariva davvero. Su questo portatile però la batteria è sparita in entrambi gli avvii provati:
ECEnabler era caricato ma non funzionava, e sul tuo potrebbe non succedere. (Scoperto dopo: a volte mancava il suo aggancio ad
`AppleACPIEC`; ora questo portatile legge la batteria con un SSDT.)

## Compilazione e installazione

Servono gli Xcode Command Line Tools.

```bash
./fetch-deps.sh     # MacKernelSDK (commit 05094e5) in deps/
./kext/build.sh     # -> build/PercentualeReale.kext
```

Il kext già compilato è anche nella pagina [Releases](../../releases).

1. Copia `PercentualeReale.kext` in `EFI/OC/Kexts` e aggiungilo a `Kernel → Add` in `config.plist`. Lo script fa entrambe
   le cose e salva il vecchio `config.plist`:
   ```bash
   bash installa.sh prova "" /percorso/EFI/OC
   ```
   Le scorciatoie `chiavetta` e `interna` contengono il nome del volume e il `disk0s1` di questo computer: controllale
   prima di usarle.
2. Riavvia e lancia `bash controlla.sh`: ogni riga deve iniziare con `ok`.

Per toglierlo: `bash installa.sh prova --annulla /percorso/EFI/OC`.

Lo script limita il kext a Darwin 25 (macOS 26), l'unica versione su cui è stato provato.

## Crediti

- [MacKernelSDK](https://github.com/acidanthera/MacKernelSDK) di Acidanthera: header del kernel.
- I sorgenti [PowerManagement](https://github.com/apple-oss-distributions/PowerManagement) pubblicati da Apple, usati per
  capire `powerd`. Non ne è stato copiato codice.

Scritto per il progetto
[Hackintosh-Tahoe-Matebook-D16-2024](https://github.com/alessandroamodei90-code/Hackintosh-Tahoe-Matebook-D16-2024)
con l'aiuto di Claude (Anthropic). Non affiliato ad Apple o Huawei.

## Licenza

MIT – vedi [LICENSE](LICENSE).
