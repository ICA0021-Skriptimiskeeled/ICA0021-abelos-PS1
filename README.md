# ICA0021 — Anton Belosapkin / abelos

**Aine:** ICA0021 Skriptimiskeeled
**Projekt:** PS1
**Repository:** ICA0021-Skriptimiskeeled/ICA0021-abelos-PS1

---

## Kirjeldus

**LocalAdminAudit.ps1** — PowerShell skript, mis kontrollib Windowsi kohaliku `Administrators` grupi liikmeid, võrdleb neid lubatud nimekirjaga, koostab CSV-raporti ja vajadusel eemaldab liigsed liikmed.

### Funktsioonid
- Loeb kohaliku (või kaugarvuti) `Administrators` grupi liikmed
- Võrdleb neid lubatud nimekirjaga (`.txt`, `.csv`, `.json`)
- Kuvab iga liikme staatuse: `Allowed` / `Unknown` / `Removed` / `Failed`
- Salvestab tulemused CSV logifaili
- Toetab `DryRun` režiimi — näitab, mida tehtaks, ilma muudatusteta
- Toetab kaugarvuti kontrolli (`ComputerName`)

---

## Parameetrid

| Parameeter | Kirjeldus |
|---|---|
| `-AllowedListPath` | Tee lubatud nimekirjafailini (.txt/.csv/.json). Kui puudub, kasutatakse sisseehitatud nimekirja. |
| `-ComputerName` | Arvuti nimi (vaikimisi: kohalik). |
| `-RemoveUnknown` | Eemaldab tundmatud liikmed (kasutatakse koos `-DryRun` või ilma). |
| `-LogPath` | CSV logifaili asukoht (vaikimisi: `C:\Logs\LocalAdminAudit.csv`). |
| `-DryRun` | Näitab ainult muudatusi, ei tee neid. |

---

## Kiirjuhend

```bash
git clone https://github.com/ICA0021-Skriptimiskeeled/ICA0021-abelos-PS1.git
cd ICA0021-abelos-PS1
```

### Käivitamine

**DryRun — vaata, mis juhtuks:**
```powershell
.\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -DryRun
```

**DryRun koos eemaldamisega:**
```powershell
.\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -RemoveUnknown -DryRun
```

**Tõeline käivitamine (eemaldab tundmatud liikmed):**
```powershell
.\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -RemoveUnknown -LogPath C:\Logs\audit.csv
```

**Kaugarvuti kontroll:**
```powershell
.\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -ComputerName REMOTE-PC -DryRun
```

---

## Näidisväljund (DryRun)

```
═══════════════════════════════════════════════════════
   LocalAdminAudit.ps1  –  Kohaliku Admin grupi audit
═══════════════════════════════════════════════════════
DRY-RUN: kontrollin kohaliku Administrators grupi liikmeid

[INFO] Lubatud nimekiri: Administrator, Domain Admins, IT-Support

DRY-RUN: leitud liige Administrator -> Allowed
DRY-RUN: leitud liige Domain Admins -> Allowed
DRY-RUN: leitud liige test.user -> Unknown
DRY-RUN: eemaldaks grupist Administrators liikme test.user
DRY-RUN: kirjutaks raporti faili C:\Logs\LocalAdminAudit.csv

───────────────────────────────────────────────────────
Kokkuvõte:
  Checked      = 3
  Allowed      = 2
  Unknown      = 1
  WouldRemove  = 1
───────────────────────────────────────────────────────

DRY-RUN lõpetatud. Midagi ei muudetud.
```

---

## Lubatud nimekirja vormingud

**allowed.txt**
```
Administrator
Domain Admins
IT-Support
```

**allowed.csv**
```csv
Name
Administrator
Domain Admins
IT-Support
```

**allowed.json**
```json
["Administrator", "Domain Admins", "IT-Support"]
```

---

## Riskianalüüs

| Risk | Kirjeldus |
|---|---|
| Administraatoriõigused | Liikmete eemaldamine vajab admin-õigusi |
| Vale nimekiri | Vajalik kasutaja võib kogemata eemaldada |
| Domeenikeskkond | Grupinimed võivad erineda või olla kättesaamatud |
| Eemaldamine ebaõnnestub | Poliitikad või õiguste puudumine võivad takistada |
| Kaugarvuti | WinRM peab olema lubatud (`Enable-PSRemoting`) |
