#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch] $Restore,
    [string] $DllPath = (Join-Path $env:USERPROFILE 'AppData\LocalLow\Colossal Order\Cities Skylines II\.cache\Mods\pdx_mods\163421_2\RoundaboutLaneConnector.dll')
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$originalHash = 'BD1DD4F54AF09C5419FA98E69E854E8AE618BD8392E22EE86B275416C698C695'
$patchedHash = '55FF045A5DAA44FBF12378345BD1EAF91A116E24F422F553131E2947702E095D'
$branchOffset = 0x2F1E

function Get-ByteHash([byte[]] $Bytes) {
    $sha256 = [Security.Cryptography.SHA256]::Create()
    try {
        [BitConverter]::ToString($sha256.ComputeHash($Bytes)).Replace('-', '')
    } finally {
        $sha256.Dispose()
    }
}

function Assert-GameClosed {
    if (Get-Process -Name Cities2,GameLaunchHelper -ErrorAction SilentlyContinue) {
        throw 'Save and quit Cities: Skylines II to the desktop, then try again.'
    }
}

$dll = Get-Item -LiteralPath $DllPath -ErrorAction SilentlyContinue
if ($dll -isnot [IO.FileInfo] -or $dll.Name -ne 'RoundaboutLaneConnector.dll') {
    throw "Could not find the managed RoundaboutLaneConnector.dll at '$DllPath'. Use -DllPath to select its location."
}

$path = $dll.FullName
$backup = "$path.retry-fix.bak"
$requiredHash = $originalHash
$desiredHash = $patchedHash
$action = 'Apply the Roundabout Lane Connector retry fix'
if ($Restore) {
    $requiredHash = $patchedHash
    $desiredHash = $originalHash
    $action = 'Restore the original Roundabout Lane Connector DLL'
}

$currentHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash
if ($currentHash -eq $desiredHash) {
    if ($Restore) { 'The original DLL is already installed.' }
    else { 'The retry fix is already installed.' }
    return
}
if ($currentHash -ne $requiredHash) {
    throw "Unrecognized DLL (SHA-256 $currentHash). This script supports only Roundabout Lane Connector 1.0.1 from Paradox Mods package 163421_2."
}
if (-not $PSCmdlet.ShouldProcess($path, $action)) { return }

Assert-GameClosed
$pending = "$path.$([guid]::NewGuid().ToString('N')).tmp"
$lock = [IO.FileStream]::new("$path.retry-fix.lock", [IO.FileMode]::CreateNew,
    [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)

try {
    $replaceBackup = [System.Management.Automation.Language.NullString]::Value
    if ($Restore) {
        if (-not [IO.File]::Exists($backup)) { throw "Missing original backup at '$backup'." }
        $bytes = [IO.File]::ReadAllBytes($backup)
    } else {
        $bytes = [IO.File]::ReadAllBytes($path)
        if ((Get-ByteHash $bytes) -ne $originalHash -or $bytes[$branchOffset] -ne 0x08) {
            throw 'The original DLL changed during staging.'
        }
        # Both outcomes of the periodic branch now reach the existing ShouldRetry check.
        $bytes[$branchOffset] = 0x00
        if ([IO.File]::Exists($backup)) {
            if ((Get-FileHash -Algorithm SHA256 -LiteralPath $backup).Hash -ne $originalHash) {
                throw "The existing backup at '$backup' has an unexpected hash."
            }
        } else {
            $replaceBackup = $backup
        }
    }

    if ((Get-ByteHash $bytes) -ne $desiredHash) { throw 'The staged DLL has an unexpected hash.' }
    [IO.File]::WriteAllBytes($pending, $bytes)
    Assert-GameClosed
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash -ne $requiredHash) {
        throw 'The installed DLL changed during staging.'
    }

    [IO.File]::Replace($pending, $path, $replaceBackup)
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash -ne $desiredHash -or
        (Get-FileHash -Algorithm SHA256 -LiteralPath $backup).Hash -ne $originalHash) {
        throw "Post-install verification failed. The backup path is '$backup'."
    }

    if ($Restore) { 'The original DLL was restored and verified.' }
    else { "The retry fix was applied and verified. The original DLL is backed up at '$backup'." }
} finally {
    try { [IO.File]::Delete($pending) }
    finally { $lock.Dispose() }
}
