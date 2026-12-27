<#
  The Dark Queen of Mortholme — беларускі пераклад: усталёўшчык / Belarusian translation installer.
  powershell -NoProfile -ExecutionPolicy Bypass -File patch.ps1 -Action Install|Remove|Check [-GamePath "<тэчка гульні>"] [-Quiet]

  Файлы гульні не мяняюцца. Дадаюцца тэчка belarusizatar і override.cfg — штатны файл рухавіка Godot,
  празь які гульня падключае пераклад. Remove прыбірае толькі гэта.
#>
param(
    [ValidateSet('Install','Remove','Check')][string]$Action = 'Install',
    [string]$GamePath = '',
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'
$AppId = '3587610'
$GameDirName = 'The Dark Queen of Mortholme'
$Sub = 'The Dark Queen of Mortholme Windows'
$Exe = 'The Dark Queen of Mortholme.exe'
$Own = 'belarusizatar'
$Files = Join-Path $PSScriptRoot "files\$Own"
$Latin = [Text.Encoding]::GetEncoding(28591)   # байт у байт: чужыя радкі ў override.cfg застаюцца якія былі
$Block = '(?s)(\r?\n)?; belarusizatar:begin.*?; belarusizatar:end\n'

function Say([string]$be, [string]$en) { if (-not $Quiet) { Write-Host $be; if ($en) { Write-Host ('  ' + $en) -ForegroundColor DarkGray } } }
function IsGame([string]$p) { return $p -and (Test-Path -LiteralPath (Join-Path $p $Exe)) }

function FindGame {
    # 1) архіў распакаваны ў тэчку гульні
    $d = $PSScriptRoot
    while ($d) { if (IsGame $d) { return $d }; $p = Split-Path -Parent $d; if (-not $p -or $p -eq $d) { break }; $d = $p }
    # 2) бібліятэкі Steam
    $libs = @()
    foreach ($key in 'HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam','HKLM:\SOFTWARE\Valve\Steam') {
        try { $v = Get-ItemProperty -Path $key -ErrorAction Stop; foreach ($n in 'SteamPath','InstallPath') { if ($v.$n) { $libs += ($v.$n -replace '/','\') } } } catch {}
    }
    foreach ($s in @($libs)) {
        $vdf = Join-Path $s 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw -Encoding UTF8), '"path"\s+"([^"]+)"')) { $libs += ($m.Groups[1].Value -replace '\\\\','\') }
        }
    }
    foreach ($l in ($libs | Select-Object -Unique)) {
        $acf = Join-Path $l "steamapps\appmanifest_$AppId.acf"
        $dir = $GameDirName
        if (Test-Path -LiteralPath $acf) { $m = [regex]::Match((Get-Content -LiteralPath $acf -Raw -Encoding UTF8), '"installdir"\s+"([^"]+)"'); if ($m.Success) { $dir = $m.Groups[1].Value } }
        $c = Join-Path $l "steamapps\common\$dir"
        foreach ($x in $c, (Join-Path $c $Sub)) { if (IsGame $x) { return $x } }
    }
    # 3) тыповыя месцы на ўсіх дысках
    foreach ($drv in (Get-PSDrive -PSProvider FileSystem | ForEach-Object { $_.Root })) {
        foreach ($dir0 in 'SteamLibrary\steamapps\common','Steam\steamapps\common','Program Files (x86)\Steam\steamapps\common','Games\Steam\steamapps\common') {
            $c = Join-Path $drv (Join-Path $dir0 $GameDirName); foreach ($x in $c, (Join-Path $c $Sub)) { if (IsGame $x) { return $x } }
        }
    }
    return $null
}
function AskFolder {
    if ($Quiet) { return $null }
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Пакажыце тэчку гульні The Dark Queen of Mortholme (дзе ляжыць «The Dark Queen of Mortholme.exe»)'
        if ($dlg.ShowDialog() -eq 'OK') { return $dlg.SelectedPath }
    } catch {}
    return $null
}

if ($GamePath) { $GamePath = $GamePath.Trim('"'); if (-not (IsGame $GamePath) -and (IsGame (Join-Path $GamePath $Sub))) { $GamePath = Join-Path $GamePath $Sub } } else { $GamePath = FindGame }
if (-not (IsGame $GamePath) -and $Action -ne 'Check') { Say 'Ня знайшлося гульні аўтаматычна.' 'Game folder not found automatically.'; $GamePath = AskFolder }
if (-not (IsGame $GamePath)) { Say 'Тэчка гульні ня знойдзеная. Нічога ня зьменена.' 'Game folder not found. Nothing was changed.'; exit 2 }
$Game = [IO.Path]::GetFullPath($GamePath).TrimEnd('\')
$Cfg = Join-Path $Game 'override.cfg'
$Dst = Join-Path $Game $Own
$List = Join-Path $Dst 'installed.txt'
$User = Join-Path $env:APPDATA 'Godot\app_userdata\The Dark Queen of Mortholme'
Say "Гульня: $Game"

function GameRunning { return [bool](Get-Process -Name 'The Dark Queen of Mortholme' -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path -ieq (Join-Path $Game $Exe) }) }
function ReadCfg { if (Test-Path -LiteralPath $Cfg) { return $Latin.GetString([IO.File]::ReadAllBytes($Cfg)) } return '' }
function WriteCfg([string]$s) { if ($s) { [IO.File]::WriteAllBytes($Cfg, $Latin.GetBytes($s)) } elseif (Test-Path -LiteralPath $Cfg) { Remove-Item -LiteralPath $Cfg -Force } }

try {
    switch ($Action) {
    'Check' {
        $path = $Latin.GetString([Text.Encoding]::UTF8.GetBytes(($Dst -replace '\\', '/') + '/mod.gd'))
        if ((ReadCfg).Contains($path) -and (Test-Path -LiteralPath (Join-Path $Dst 'mod.gd')) -and (Test-Path -LiteralPath (Join-Path $Dst 'be.json'))) { Say 'Пераклад УСТАЛЯВАНЫ.' 'Translation is INSTALLED.'; exit 0 }
        Say 'Пераклад не ўсталяваны або гульню перанесьлі ў іншую тэчку: запусьціце Install.bat.' 'Translation is not installed, or the game was moved: run Install.bat.'; exit 1
    }
    'Remove' {
        if (GameRunning) { Say 'Спачатку закрыйце гульню.' 'Close the game first.'; exit 3 }
        if (-not (Test-Path -LiteralPath $List) -and (ReadCfg) -notmatch $Block) { Say 'Перакладу ў гэтай тэчцы няма.' 'The translation is not installed here.'; exit 1 }
        WriteCfg ([regex]::Replace((ReadCfg), $Block, ''))
        if (Test-Path -LiteralPath $List) {
            foreach ($f in [IO.File]::ReadAllLines($List)) { if ($f -and $f -notmatch '\.\.') { $p = Join-Path $Dst $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } } }
            Remove-Item -LiteralPath $List -Force
        }
        foreach ($d in (Join-Path $Dst 'tex'), $Dst) { if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force } }
        # вярнуць мову, якая была да перакладу
        $mark = Join-Path $User 'belarusizatar.txt'; $set = Join-Path $User 'settings.save'
        if (Test-Path -LiteralPath $mark) {
            $was = [IO.File]::ReadAllText($mark).Trim()
            if ((Test-Path -LiteralPath $set) -and [IO.File]::ReadAllText($set).Trim() -eq '"be"') {
                if ($was -match '^"\w+"$' -and $was -ne '"be"') { [IO.File]::WriteAllText($set, "$was`n") } else { Remove-Item -LiteralPath $set -Force }
            }
            Remove-Item -LiteralPath $mark -Force
        }
        Say 'Пераклад выдалены, гульня зноў такая, як была.' 'Translation removed, the game is as it was.'
        exit 0
    }
    default {
        if (GameRunning) { Say 'Спачатку закрыйце гульню.' 'Close the game first.'; exit 3 }
        if (-not (Test-Path -LiteralPath (Join-Path $Files 'mod.gd'))) { Say 'Архіў распакаваны ня цалкам: няма тэчкі files.' 'The archive was not fully extracted: the "files" folder is missing.'; exit 4 }
        $all = @(Get-ChildItem -LiteralPath $Files -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Files.Length + 1) })
        New-Item -ItemType Directory -Force -Path $Dst | Out-Null
        [IO.File]::WriteAllLines($List, [string[]]$all)   # спачатку сьпіс: пры збоі Remove усё прыбярэ
        foreach ($f in $all) {
            $p = Join-Path $Dst $f
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $p) | Out-Null
            Copy-Item -LiteralPath (Join-Path $Files $f) -Destination $p -Force
        }
        $old = [regex]::Replace((ReadCfg), $Block, '')
        $b = "; belarusizatar:begin`n[autoload]`nBelarusizatar=`"*" + ($Dst -replace '\\', '/') + "/mod.gd`"`n; belarusizatar:end`n"
        $b = $Latin.GetString([Text.Encoding]::UTF8.GetBytes($b))
        if ($old) { $b = "`n" + $b }
        WriteCfg ($old + $b)
        Say ''
        Say 'Гатова! Запускайце гульню праз Steam, як звычайна: яна адразу будзе па-беларуску.' 'Done! Start the game from Steam as usual.'
        Say 'Іншую мову можна выбраць у мэню гульні: «Мова».' 'You can pick another language in the game menu.'
        exit 0
    }
    }
} catch {
    Say ("Памылка: " + $_.Exception.Message) 'Error. If access was denied, right-click the .bat file and choose "Run as administrator".'
    exit 9
}
