<#
.SYNOPSIS
    Audit skript Windowsi kohaliku Administrators grupi jaoks.

.DESCRIPTION
    Skript vaatab, kes on arvuti kohalikus Administrators grupis,
    võrdleb neid sinu lubatud nimekirjaga ja koostab CSV-raporti.
    Soovi korral eemaldab automaatselt kasutajad, keda nimekirjas pole.

    Kui lubatud nimekirja faili ei anta, kasutatakse vaikimisi nimekirja:
    Administrator, Domain Admins, IT-Support

.PARAMETER AllowedListPath
    Fail, kus on kirjas lubatud kasutajad/grupid.
    Toetatud formaadid: .txt (üks nimi real), .csv, .json

.PARAMETER ComputerName
    Millisel arvutil kontrollida. Kui jätad tühjaks, kontrollitakse kohalikku arvutit.

.PARAMETER RemoveUnknown
    Kui lisad selle lipu, eemaldatakse grupist kasutajad, keda lubatud nimekirjas pole.

.PARAMETER LogPath
    Kuhu salvestada CSV-raport. Vaikimisi: C:\Logs\LocalAdminAudit.csv

.PARAMETER DryRun
    Turvaline režiim — skript näitab mida ta teeks, aga ei tee midagi päriselt.

.EXAMPLE
    # Vaata mis juhtuks, ilma midagi muutmata
    .\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -DryRun

.EXAMPLE
    # Eemalda liigsed kasutajad ja salvesta raport
    .\LocalAdminAudit.ps1 -AllowedListPath .\allowed.txt -RemoveUnknown -LogPath C:\Logs\audit.csv
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param (
    [Parameter(Mandatory = $false)]
    [string]$AllowedListPath = "",

    [Parameter(Mandatory = $false)]
    [string]$ComputerName = $env:COMPUTERNAME,

    [switch]$RemoveUnknown,

    [string]$LogPath = "C:\Logs\LocalAdminAudit.csv",

    [switch]$DryRun
)

# Handle localhost IP as local PC, not remote PC
if ($ComputerName -ieq "localhost" -or $ComputerName -eq "127.0.0.1") {
    $ComputerName = $env:COMPUTERNAME
}

# Värvid konsoolis
function Write-Status {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

# Sisseehitatud lubatud nimekiri (fallback)
$builtinAllowed = @("Administrator", "Domain Admins", "IT-Support")

# Lubatud nimekirja laadimine
function Get-AllowedList {
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) {
        Write-Status "[INFO] AllowedListPath pole määratud. Kasutatakse sisseehitatud nimekirja." "Yellow"
        return $builtinAllowed
    }

    if (-not (Test-Path -Path $Path)) {
        throw "[VIGA] Faili ei leitud: '$Path'"
    }

    $ext = [System.IO.Path]::GetExtension($Path).ToLower()

    switch ($ext) {
        ".txt" {
            $list = Get-Content $Path | Where-Object { $_ -match '\S' } | ForEach-Object { $_.Trim() }
        }
        ".csv" {
            $raw = Import-Csv $Path
            # Proovib veerge: Name, Username, User, Account
            $col = ($raw | Get-Member -MemberType NoteProperty).Name |
                   Where-Object { $_ -match '^(Name|Username|User|Account)$' } |
                   Select-Object -First 1
            if ($col) {
                $list = $raw.$col | Where-Object { $_ -match '\S' } | ForEach-Object { $_.Trim() }
            } else {
                $list = $raw | ForEach-Object {
                    ($_ | Select-Object -ExpandProperty (($_ | Get-Member -MemberType NoteProperty).Name[0])).Trim()
                }
            }
        }
        ".json" {
            $json = Get-Content $Path -Raw | ConvertFrom-Json
            if ($json -is [System.Collections.IEnumerable] -and $json -isnot [string]) {
                $list = $json | ForEach-Object {
                    if ($_ -is [string]) { $_.Trim() }
                    elseif ($_.Name)     { $_.Name.Trim() }
                    elseif ($_.Username) { $_.Username.Trim() }
                    else                 { "$_" }
                }
            } else {
                throw "[VIGA] JSON-faili vorming ei ole toetatud. Oodatakse massiivi."
            }
        }
        default {
            throw "[VIGA] Toetamata failivorming: '$ext'. Kasuta .txt, .csv või .json."
        }
    }

    return $list
}

# Kohaliku Administrators grupi liikmete lugemine
function Get-AdminGroupMembers {
    param([string]$Computer)

    try {
        if ($Computer -eq $env:COMPUTERNAME) {
            $group   = [ADSI]"WinNT://$Computer/Administrators,group"
            $members = @($group.Invoke("Members")) | ForEach-Object {
                $obj     = $_
                $name    = $obj.GetType().InvokeMember("Name",    "GetProperty", $null, $obj, $null)
                $adspath = $obj.GetType().InvokeMember("ADsPath", "GetProperty", $null, $obj, $null)
                [PSCustomObject]@{ Name = $name; ADsPath = $adspath }
            }
        } else {
            $members = Invoke-Command -ComputerName $Computer -ArgumentList $Computer -ErrorAction Stop -ScriptBlock {
                param($TargetComputer)
                $group = [ADSI]"WinNT://$TargetComputer/Administrators,group"
                @($group.Invoke("Members")) | ForEach-Object {
                    $o = $_
                    [PSCustomObject]@{
                        Name    = $o.GetType().InvokeMember("Name",    "GetProperty", $null, $o, $null)
                        ADsPath = $o.GetType().InvokeMember("ADsPath", "GetProperty", $null, $o, $null)
                    }
                }
            }
        }
        return $members
    } catch {
        throw "[VIGA] Ei suutnud lugeda grupi liikmeid arvutil '$Computer': $_"
    }
}

# Liikme eemaldamine grupist
function Remove-AdminMember {
    param([string]$Computer, [string]$MemberName, [string]$ADsPath)

    try {
        $group = [ADSI]"WinNT://$Computer/Administrators,group"
        $group.Remove($ADsPath)
        return $true
    } catch {
        Write-Status "  [EBAÕNNESTUS] '$MemberName' eemaldamine ebaõnnestus: $_" "Red"
        return $false
    }
}

# CSV-raporti kirjutamine
function Write-AuditReport {
    param(
        [System.Collections.Generic.List[PSCustomObject]]$Report,
        [string]$Path
    )
    $Report | Export-Csv -Path $Path -NoTypeInformation -Encoding UTF8 -Force
}

# Logikatalogi loomine
function Ensure-LogDir {
    param([string]$FilePath)
    if ([string]::IsNullOrWhiteSpace($FilePath)) { return }
    $dir = Split-Path $FilePath -Parent
    if ($dir -and -not (Test-Path $dir)) {
        try {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        } catch {
            Write-Status "[HOIATUS] Logikataloog '$dir' ei suutnud luua: $_" "Yellow"
        }
    }
}

# Peafunktsioon
function Invoke-LocalAdminAudit {
    param (
        [string]$AllowedListPath = "",
        [string]$ComputerName    = $env:COMPUTERNAME,
        [switch]$RemoveUnknown,
        [string]$LogPath         = "C:\Logs\LocalAdminAudit.csv",
        [switch]$DryRun
    )

    $prefix = if ($DryRun) { "DRY-RUN: " } else { "" }

    Write-Status ""
    Write-Status "═══════════════════════════════════════════════════════" "Cyan"
    Write-Status "   LocalAdminAudit.ps1  –  Kohaliku Admin grupi audit" "Cyan"
    Write-Status "═══════════════════════════════════════════════════════" "Cyan"
    Write-Status "${prefix}kontrollin kohaliku Administrators grupi liikmeid" "Cyan"
    Write-Status ""

    # 1. Laadi lubatud nimekiri
    $allowedList = Get-AllowedList -Path $AllowedListPath
    Write-Status "[INFO] Lubatud nimekiri: $($allowedList -join ', ')" "DarkCyan"
    Write-Status ""

    # 2. Loe Administrators grupi liikmed
    $members = Get-AdminGroupMembers -Computer $ComputerName

    # 3. Analüüsi iga liiget
    $report         = [System.Collections.Generic.List[PSCustomObject]]::new()
    $cntAllowed     = 0
    $cntUnknown     = 0
    $cntRemoved     = 0
    $cntFailed      = 0
    $cntWouldRemove = 0

    foreach ($m in $members) {
        $name      = $m.Name
        $isAllowed = $allowedList | Where-Object { $_ -ieq $name }

        if ($isAllowed) {
            $status = "Allowed"
            $cntAllowed++
            Write-Status "${prefix}leitud liige $name -> Allowed" "Green"
        } else {
            $status = "Unknown"
            $cntUnknown++
            Write-Status "${prefix}leitud liige $name -> Unknown" "Yellow"

            if ($RemoveUnknown) {
                if ($DryRun) {
                    Write-Status "${prefix}eemaldaks grupist Administrators liikme $name" "Magenta"
                    $status = "WouldRemove"
                    $cntUnknown--
                    $cntWouldRemove++
                } else {
                    Write-Status "  [EEMALDAN] $name ..." "Magenta"
                    $ok = Remove-AdminMember -Computer $ComputerName -MemberName $name -ADsPath $m.ADsPath
                    if ($ok) {
                        $status = "Removed"
                        $cntUnknown--
                        $cntRemoved++
                        Write-Status "  [OK] $name eemaldatud." "Green"
                    } else {
                        $status = "Failed"
                        $cntUnknown--
                        $cntFailed++
                    }
                }
            }
        }

        $report.Add([PSCustomObject]@{
            ComputerName = $ComputerName
            Member       = $name
            ADsPath      = $m.ADsPath
            Status       = $status
            Timestamp    = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        })
    }

    # 4. Kirjuta raport / logi
    Write-Status ""
    if ($DryRun) {
        Write-Status "${prefix}kirjutaks raporti faili $LogPath" "DarkGray"
    } else {
        Ensure-LogDir -FilePath $LogPath
        try {
            Write-AuditReport -Report $report -Path $LogPath
            Write-Status "[INFO] Raport salvestatud: $LogPath" "DarkGray"
        } catch {
            Write-Status "[HOIATUS] Raporti salvestamine ebaõnnestus: $_" "Yellow"
        }
    }

    # 5. Kokkuvõte
    Write-Status ""
    Write-Status "───────────────────────────────────────────────────────" "Cyan"
    Write-Status "Kokkuvõte:" "Cyan"
    Write-Status "  Checked      = $($members.Count)" "White"
    Write-Status "  Allowed      = $cntAllowed"        "Green"
    Write-Status "  Unknown      = $cntUnknown"        "Yellow"

    if ($DryRun -and $RemoveUnknown) {
        Write-Status "  WouldRemove  = $cntWouldRemove" "Magenta"
    } elseif ($RemoveUnknown) {
        Write-Status "  Removed      = $cntRemoved"     "Magenta"
        Write-Status "  Failed       = $cntFailed"      "Red"
    }
    Write-Status "───────────────────────────────────────────────────────" "Cyan"

    if ($DryRun) {
        Write-Status ""
        Write-Status "DRY-RUN lõpetatud. Midagi ei muudetud." "Cyan"
    }

    Write-Status ""
}

# Käivita ainult siis, kui skript käivitatakse otse (mitte dot-source)
if ($MyInvocation.InvocationName -ne '.') {
    Invoke-LocalAdminAudit `
        -AllowedListPath $AllowedListPath `
        -ComputerName    $ComputerName    `
        -RemoveUnknown:$RemoveUnknown     `
        -LogPath         $LogPath         `
        -DryRun:$DryRun
}
