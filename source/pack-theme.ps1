# Package the Playnite theme into .pthm files - one per variant.
#
#   dist\Darker_Helium_1.0.0.pthm        default theme (blue accent)
#   dist\Darker_Helium_OLED_1.0.0.pthm   variants\oled overlay (true black, neutral gray)
#
# Run from PowerShell:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\pack-theme.ps1
#
# Optional:
#   .\pack-theme.ps1 -Variant oled            build only one variant ("default" = the base theme)
#   .\pack-theme.ps1 -ToolboxPath "C:\path\to\Toolbox.exe"
#   .\pack-theme.ps1 -OutputDirectory ".\dist"
#   .\pack-theme.ps1 -NoPause                 do not wait for Enter at the end
#
# How variants work: every folder in .\variants is copied OVER a clean copy of the
# base theme before packing, so it only needs the files that differ (plus its own
# theme.yaml with a different Id and Name). See variants\README.txt.

param(
    [string]$ThemeDirectory = "",
    [string]$ToolboxPath = "",
    [string]$OutputDirectory = "",
    [string]$Variant = "",
    [switch]$NoPause
)

$ErrorActionPreference = "Stop"
$ExitCode = 1
$Root = [System.IO.Path]::GetFullPath($PSScriptRoot)
$LogPath = Join-Path $Root "pack.log"

function Log([string]$m, [string]$c = "Gray") {
    switch ($c) {
        "Red"    { Write-Host $m -ForegroundColor Red }
        "Green"  { Write-Host $m -ForegroundColor Green }
        "Cyan"   { Write-Host $m -ForegroundColor Cyan }
        "Yellow" { Write-Host $m -ForegroundColor Yellow }
        default  { Write-Host $m -ForegroundColor DarkGray }
    }
    try { Add-Content -LiteralPath $LogPath -Value ("[{0}] {1}" -f (Get-Date -Format "HH:mm:ss"), $m) } catch {}
}

# Name/Version as written in a theme.yaml.
function Read-ThemeInfo([string]$yamlPath) {
    $name = "Darker Helium"
    $version = "1.0.0"
    foreach ($line in Get-Content -LiteralPath $yamlPath) {
        if ($line -match '^\s*Name\s*:\s*(.+?)\s*$') { $name = $Matches[1].Trim().Trim('"', "'") }
        if ($line -match '^\s*Version\s*:\s*(.+?)\s*$') { $version = $Matches[1].Trim().Trim('"', "'") }
    }
    return @{ Name = $name; Version = $version }
}

try {
    Set-Content -LiteralPath $LogPath -Value ("theme pack start " + (Get-Date -Format "o")) -Encoding UTF8
    Log ("Root: " + $Root)

    # ---- Find the base theme folder -------------------------------------------------
    if ($ThemeDirectory) {
        $Theme = [System.IO.Path]::GetFullPath((Join-Path $Root $ThemeDirectory))
        if (-not (Test-Path -LiteralPath $Theme -PathType Container)) {
            $Theme = [System.IO.Path]::GetFullPath($ThemeDirectory)
        }
    } else {
        $Theme = $null
        foreach ($candidate in @(
            (Join-Path $Root "Darker-Helium"),
            (Join-Path $Root "Theme"),
            $Root
        )) {
            if (Test-Path -LiteralPath (Join-Path $candidate "theme.yaml") -PathType Leaf) {
                $Theme = [System.IO.Path]::GetFullPath($candidate)
                break
            }
        }
    }

    if (-not $Theme -or -not (Test-Path -LiteralPath $Theme -PathType Container)) {
        throw "Theme folder not found. Put the theme beside this script or use -ThemeDirectory."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Theme "theme.yaml") -PathType Leaf)) {
        throw "theme.yaml not found in: $Theme"
    }
    Log ("Theme: " + $Theme) "Cyan"

    # ---- Work out which variants to build -------------------------------------------
    $VariantsRoot = Join-Path $Theme "variants"
    $builds = @()   # each: @{ Label; Overlay }
    $builds += @{ Label = "default"; Overlay = $null }
    if (Test-Path -LiteralPath $VariantsRoot -PathType Container) {
        foreach ($d in (Get-ChildItem -LiteralPath $VariantsRoot -Directory | Sort-Object Name)) {
            $builds += @{ Label = $d.Name; Overlay = $d.FullName }
        }
    }
    if ($Variant) {
        $builds = @($builds | Where-Object { $_.Label -ieq $Variant })
        if ($builds.Count -eq 0) { throw "Unknown variant '$Variant'. Use 'default' or a folder name from .\variants." }
    }

    # ---- Output folder ---------------------------------------------------------------
    $Dist = if ($OutputDirectory) {
        [System.IO.Path]::GetFullPath((Join-Path $Root $OutputDirectory))
    } else {
        Join-Path $Root "dist"
    }
    New-Item -ItemType Directory -Path $Dist -Force | Out-Null

    # ---- Find Toolbox.exe: explicit path > PATH > common Playnite locations ----------
    $Toolbox = $null
    if ($ToolboxPath) {
        $candidate = [System.IO.Path]::GetFullPath($ToolboxPath)
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { $Toolbox = $candidate }
        else { throw "Toolbox.exe was not found at: $candidate" }
    }
    if (-not $Toolbox) {
        $cmd = Get-Command Toolbox.exe -ErrorAction SilentlyContinue
        if ($cmd) { $Toolbox = $cmd.Source }
    }
    if (-not $Toolbox) {
        $locations = @(
            (Join-Path $env:LOCALAPPDATA "Playnite\Toolbox.exe"),
            (Join-Path $env:ProgramFiles "Playnite\Toolbox.exe"),
            (Join-Path ${env:ProgramFiles(x86)} "Playnite\Toolbox.exe"),
            (Join-Path $env:LOCALAPPDATA "Playnite\Toolbox\Toolbox.exe"),
            (Join-Path $env:ProgramFiles "Playnite\Toolbox\Toolbox.exe"),
            (Join-Path ${env:ProgramFiles(x86)} "Playnite\Toolbox\Toolbox.exe")
        )
        foreach ($candidate in $locations) {
            if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { $Toolbox = $candidate; break }
        }
    }
    if (-not $Toolbox) { throw "Toolbox.exe not found. Use -ToolboxPath ""C:\...\Toolbox.exe""." }
    Log ("Toolbox: " + $Toolbox) "Green"

    # ---- Build each variant in a clean staging folder --------------------------------
    $WorkRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("darker-helium-pack-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null
    $built = @()

    try {
        foreach ($b in $builds) {
            $label = $b.Label
            Log ""
            Log ("=== Variant: " + $label + " ===") "Cyan"

            $Stage = Join-Path $WorkRoot ($label + "\theme")
            $StageOut = Join-Path $WorkRoot ($label + "\out")
            New-Item -ItemType Directory -Path $Stage -Force | Out-Null
            New-Item -ItemType Directory -Path $StageOut -Force | Out-Null

            # Base theme, without build leftovers and without the variants folder itself.
            # robocopy exit codes 0-7 mean success.
            $null = & robocopy $Theme $Stage /E /XD "variants" "dist" ".git" /XF "pack-theme.ps1" "pack.log" /NFL /NDL /NJH /NJS /NP
            if ($LASTEXITCODE -ge 8) { throw "Could not stage the theme files (robocopy exit code $LASTEXITCODE)." }

            # Variant overlay on top.
            if ($b.Overlay) {
                # Always overwrite, one file at a time, then check each copy. (robocopy skips
                # files whose size and date match, which left base colors in the variant.)
                foreach ($f in Get-ChildItem -LiteralPath $b.Overlay -File -Recurse) {
                    $rel = $f.FullName.Substring($b.Overlay.Length).TrimStart([char[]]@('\', '/'))
                    $dest = Join-Path $Stage $rel
                    New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
                    Copy-Item -LiteralPath $f.FullName -Destination $dest -Force
                    if ((Get-FileHash -LiteralPath $f.FullName).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) {
                        throw "Variant file was not applied: $rel"
                    }
                }
                $n = (Get-ChildItem -LiteralPath $b.Overlay -File -Recurse).Count
                Log ("Applied " + $n + " variant file(s) from " + $b.Overlay)
            }

            $info = Read-ThemeInfo (Join-Path $Stage "theme.yaml")
            $SafeName = ($info.Name -replace '[^\w\.-]+', '_').Trim('_')
            if (-not $SafeName) { $SafeName = "Darker-Helium" }
            $SafeVersion = ($info.Version -replace '[^\w\.-]+', '_').Trim('_')
            if (-not $SafeVersion) { $SafeVersion = "1.0.0" }

            # Toolbox's official syntax is:
            #   Toolbox.exe pack <add-on-directory> <destination-directory>
            Log ("Packing '" + $info.Name + "' " + $info.Version)
            # Toolbox prints a theme API version warning on every pack. It is only a
            # notice, so filter it out. All other Toolbox output is still shown/logged.
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            $toolboxOutput = & $Toolbox pack $Stage $StageOut 2>&1 | ForEach-Object { $_.ToString() }
            $toolboxExit = $LASTEXITCODE
            $ErrorActionPreference = $prevEap

            foreach ($line in $toolboxOutput) {
                if (-not $line -or -not $line.Trim()) { continue }
                if ($line -match 'latest supported API version' -or $line -match 'Playnite/issues/1259') { continue }
                Log $line
            }
            if ($toolboxExit -ne 0) { throw "Toolbox failed for variant '$label' with exit code $toolboxExit." }

            $Pthm = Get-ChildItem -LiteralPath $StageOut -Filter "*.pthm" -File |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if (-not $Pthm) { throw "Toolbox returned success, but no .pthm was produced for variant '$label'." }

            $Wanted = Join-Path $Dist ($SafeName + "_" + $SafeVersion + ".pthm")
            if (Test-Path -LiteralPath $Wanted) { Remove-Item -LiteralPath $Wanted -Force }
            Move-Item -LiteralPath $Pthm.FullName -Destination $Wanted -Force
            $built += (Get-Item -LiteralPath $Wanted)
        }
    }
    finally {
        try { Remove-Item -LiteralPath $WorkRoot -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    }

    Log ""
    Log "========================================" "Green"
    foreach ($f in $built) {
        Log ("  PTHM READY: " + $f.FullName + "  (" + [math]::Round($f.Length / 1KB, 1) + " KB)") "Green"
    }
    Log "========================================" "Green"
    $ExitCode = 0
}
catch {
    Log "PACK FAILED" "Red"
    Log $_.Exception.Message "Red"
    try { Add-Content -LiteralPath $LogPath -Value $_.Exception.ToString() } catch {}
    $ExitCode = 1
}

Write-Host ""
Write-Host ("Log: " + $LogPath) -ForegroundColor DarkGray
if (-not $NoPause) {
    Write-Host "Press Enter to close..." -ForegroundColor DarkGray
    try { [void](Read-Host) } catch {}
}
exit $ExitCode
