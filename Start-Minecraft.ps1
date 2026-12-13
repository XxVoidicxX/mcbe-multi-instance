<#
.SYNOPSIS
  Opens extra Minecraft Bedrock windows next to the one that is already running.

.DESCRIPTION
  The Store install only ever runs one window: a second launch is handed back to
  the first. A copy of the game folder outside the Store package has no such
  limit, so this script keeps a copy in C:\MCBE-Multi\<edition> and starts
  instances from it. The copy is refreshed automatically when the installed game
  updates. Every instance signs in with the same account and uses the same data
  folder (%APPDATA%\Minecraft Bedrock), so worlds and packs are shared.

  Do not open the same world in two windows at once.

.EXAMPLE
  .\Start-Minecraft.ps1                 # one extra window
  .\Start-Minecraft.ps1 -Count 2        # two extra windows
  .\Start-Minecraft.ps1 -Edition preview
  .\Start-Minecraft.ps1 -Status         # show versions and running windows
  .\Start-Minecraft.ps1 -Close          # close the extra windows
  .\Start-Minecraft.ps1 -Resync         # force a fresh copy of the game files
#>
[CmdletBinding()]
param(
    [ValidateSet('release', 'preview')]
    [string]$Edition = 'release',

    [ValidateRange(1, 8)]
    [int]$Count = 1,

    [string]$Root = 'C:\MCBE-Multi',

    [switch]$Resync,
    [switch]$Status,
    [switch]$Close
)

$ErrorActionPreference = 'Stop'
$StampName = '.mcbe-multi.json'
$ExeName = 'Minecraft.Windows.exe'

$packageName = @{ release = 'Microsoft.MinecraftUWP'; preview = 'Microsoft.MinecraftWindowsBeta' }[$Edition]
$package = Get-AppxPackage -Name $packageName | Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
if (-not $package) { throw "Minecraft ($Edition) is not installed: no '$packageName' package found." }

$dest = Join-Path $Root $Edition
$destExe = Join-Path $dest $ExeName
$stampPath = Join-Path $dest $StampName

function Get-GameSource {
    # The installed files live in <drive>:\XboxGames\<name>\Content. The folder
    # name varies, so match on the package identity inside MicrosoftGame.Config.
    foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
        $xboxGames = Join-Path $drive.Root 'XboxGames'
        if (-not (Test-Path $xboxGames)) { continue }
        foreach ($dir in Get-ChildItem $xboxGames -Directory -ErrorAction SilentlyContinue) {
            $content = Join-Path $dir.FullName 'Content'
            $config = Join-Path $content 'MicrosoftGame.Config'
            if (-not (Test-Path $config) -or -not (Test-Path (Join-Path $content $ExeName))) { continue }
            try { $identity = ([xml](Get-Content $config -Raw)).Game.Identity } catch { continue }
            if ($identity.Name -eq $packageName -and $identity.Version -eq $package.Version) { return $content }
        }
    }
    if (Test-Path (Join-Path $package.InstallLocation $ExeName)) { return $package.InstallLocation }
    throw "Could not find the installed game files for $packageName $($package.Version)."
}

function Get-Instances {
    Get-Process -Name 'Minecraft.Windows' -ErrorAction SilentlyContinue | Sort-Object StartTime
}

function Get-CopyInstances {
    Get-Instances | Where-Object { $_.Path -and $_.Path.StartsWith($dest + '\', [StringComparison]::OrdinalIgnoreCase) }
}

function Get-Stamp {
    if (Test-Path $stampPath) {
        try { return Get-Content $stampPath -Raw | ConvertFrom-Json } catch { }
    }
    return $null
}

function Show-Status {
    $stamp = Get-Stamp
    $copyVersion = if ($stamp) { $stamp.version } else { '(no copy yet)' }
    Write-Host "Edition:        $Edition"
    Write-Host "Installed game: $($package.Version)"
    Write-Host "Copy in $dest`: $copyVersion"
    $running = @(Get-Instances)
    Write-Host "Running windows: $($running.Count)"
    foreach ($p in $running) {
        $kind = if ($p.Path -and $p.Path.StartsWith($Root + '\', [StringComparison]::OrdinalIgnoreCase)) { 'extra ' } else { 'store ' }
        Write-Host ("  {0} pid {1,-6} started {2:HH:mm:ss}  {3}" -f $kind, $p.Id, $p.StartTime, $p.MainWindowTitle)
    }
}

if ($Status) { Show-Status; return }

if ($Close) {
    # Only the extra windows are closed. The normal Store window is left alone.
    $extras = @(Get-CopyInstances)
    foreach ($p in $extras) { [void]$p.CloseMainWindow() }
    Write-Host "Asked $($extras.Count) extra window(s) to close."
    return
}

$stamp = Get-Stamp
$needsSync = $Resync -or -not $stamp -or $stamp.version -ne $package.Version -or -not (Test-Path $destExe)

if ($needsSync) {
    if (@(Get-CopyInstances).Count -gt 0) {
        throw "The game files need refreshing (installed $($package.Version)), but extra windows from the old copy are still open. Close them and run this again."
    }
    $source = Get-GameSource
    Write-Host "Copying Minecraft $($package.Version) to $dest (about 2 GB, one-time per game update)..."
    New-Item -ItemType Directory -Force $dest | Out-Null
    # Drop the stamp first so an interrupted copy is redone next time.
    Remove-Item $stampPath -Force -ErrorAction SilentlyContinue
    & robocopy $source $dest /MIR /MT:16 /R:1 /W:1 /XF $StampName /NFL /NDL /NP /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Copy failed (robocopy exit code $LASTEXITCODE)." }
    $global:LASTEXITCODE = 0
    # A readable Windows program starts with "MZ". Anything else means the game
    # files could not be read as plain files on this PC.
    $stream = [IO.File]::OpenRead($destExe)
    try { $header = New-Object byte[] 2; [void]$stream.Read($header, 0, 2) } finally { $stream.Close() }
    if ($header[0] -ne 0x4D -or $header[1] -ne 0x5A) {
        throw "The copied $ExeName is not a readable program file, so the copy in $dest cannot be started."
    }
    @{ version = $package.Version; source = $source; copied = (Get-Date).ToString('s') } |
        ConvertTo-Json | Set-Content -Path $stampPath -Encoding UTF8
    Write-Host "Copy ready."
}

for ($i = 1; $i -le $Count; $i++) {
    $process = Start-Process -FilePath $destExe -WorkingDirectory $dest -PassThru
    Write-Host "Started extra window $i of $Count (pid $($process.Id))."
    # Stagger launches so two starting instances do not write settings at the same moment.
    if ($i -lt $Count) { Start-Sleep -Seconds 6 }
}

Write-Host ""
Show-Status
