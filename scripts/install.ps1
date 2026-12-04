# One-time setup for building Easy Skyblock Island on Windows (run install.bat, not this file).
# Installs JDK 17 (Eclipse Temurin) and Git with winget if they're missing.
# Forge 1.20.1 builds with Gradle 8.8, which runs on Java 17-22 (not 23+).

function Find-Java17 {
    $candidates = @()
    if ($env:JAVA_HOME) { $candidates += Join-Path $env:JAVA_HOME 'bin\java.exe' }
    foreach ($base in 'C:\Program Files\Eclipse Adoptium', 'C:\Program Files\Java', 'C:\Program Files\Microsoft', 'C:\Program Files\Zulu', "$env:USERPROFILE\.jdks") {
        $candidates += Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'bin\java.exe' }
    }
    $onPath = Get-Command java.exe -ErrorAction SilentlyContinue
    if ($onPath) { $candidates += $onPath.Source }
    foreach ($c in $candidates) {
        if (-not (Test-Path $c)) { continue }
        $line = (& $c -version 2>&1 | ForEach-Object { $_.ToString() } | Where-Object { $_ -match 'version "' } | Select-Object -First 1)
        if ($line -match 'version "(\d+)' -and [int]$Matches[1] -ge 17 -and [int]$Matches[1] -le 22) { return $c }
    }
    return $null
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'winget is missing. Install "App Installer" from the Microsoft Store, or install JDK 17 from https://adoptium.net and Git from https://git-scm.com, then run this again.'
    exit 1
}

$java = Find-Java17
if ($java) { Write-Host "JDK found: $java" }
else {
    Write-Host 'Installing JDK 17 (Eclipse Temurin)...'
    winget install --id EclipseAdoptium.Temurin.17.JDK --exact --accept-source-agreements --accept-package-agreements
}

if (Get-Command git -ErrorAction SilentlyContinue) { Write-Host 'Git found.' }
else {
    Write-Host 'Installing Git...'
    winget install --id Git.Git --exact --accept-source-agreements --accept-package-agreements
}

Write-Host ''
$java = Find-Java17
if ($java) {
    Write-Host 'All set. Build the mod by double-clicking compile.bat'
    Write-Host '(If Git was just installed, close this window and open a new one first.)'
} else {
    Write-Host 'JDK 17 still not found. Close this window, open a new one, and run install.bat again.'
    exit 1
}
