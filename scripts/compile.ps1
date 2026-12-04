# Builds the Easy Skyblock Island jar(s) into dist\. Run compile.bat (double-click, or from a terminal):
#   compile.bat                       the folder you're in (main = Forge 1.20.1), or every mc/* branch once there are some
#   compile.bat 1.21.1                only these mc/* branches
#   compile.bat --here                only the folder you're in, including changes you haven't committed
#   compile.bat --mods "C:\...\mods"  also install the jar into that mods folder (replaces the old one)
#
# mc/* branches are each built in their own folder under .build\ (a "git worktree"), so your current
# branch and uncommitted work are never touched. Needs JDK 17 (run install.bat): ForgeGradle 6 /
# Gradle 8.8 can't run on Java 23 or newer.

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

$Here = $false; $Versions = @(); $Mods = $null
for ($i = 0; $i -lt $args.Count; $i++) {
    $a = [string]$args[$i]
    switch -regex ($a) {
        '^--here$' { $Here = $true; continue }
        '^--mods$' { $i++; $Mods = [string]$args[$i]; continue }
        '^mc/'     { $Versions += $a.Substring(3); continue }
        default    { $Versions += $a }
    }
}
if ($Mods -and -not (Test-Path $Mods)) { Write-Host "Mods folder not found: $Mods"; exit 1 }

# ---- Java 17-22 (17 preferred; Gradle 8.8 runs on 17-22, the toolchain fetches 17 if needed) ----
function Get-JavaMajor($exe) {
    $line = (& $exe -version 2>&1 | ForEach-Object { $_.ToString() } | Where-Object { $_ -match 'version "' } | Select-Object -First 1)
    if ($line -match 'version "(\d+)') { return [int]$Matches[1] } else { return 0 }
}
$candidates = @()
if ($env:JAVA_HOME) { $candidates += Join-Path $env:JAVA_HOME 'bin\java.exe' }
foreach ($base in 'C:\Program Files\Eclipse Adoptium', 'C:\Program Files\Java', 'C:\Program Files\Microsoft', 'C:\Program Files\Zulu', "$env:USERPROFILE\.jdks") {
    $candidates += Get-ChildItem $base -Directory -ErrorAction SilentlyContinue |
        Sort-Object { if ($_.Name -match '17') { 0 } else { 1 } } |
        ForEach-Object { Join-Path $_.FullName 'bin\java.exe' }
}
$onPath = Get-Command java.exe -ErrorAction SilentlyContinue
if ($onPath) { $candidates += $onPath.Source }
$java = $candidates | Where-Object { (Test-Path $_) -and ((Get-JavaMajor $_) -ge 17) -and ((Get-JavaMajor $_) -le 22) } | Select-Object -First 1
if (-not $java) { Write-Host 'No JDK 17 found. Run install.bat first (or set JAVA_HOME to a JDK 17).'; exit 1 }
$env:JAVA_HOME = Split-Path -Parent (Split-Path -Parent $java)
Write-Host "Using Java: $env:JAVA_HOME"

function Get-Prop($file, $name) {
    $line = Get-Content $file | Where-Object { $_ -match "^$name=" } | Select-Object -First 1
    if (-not $line) { return $null }
    return ($line -split '=', 2)[1].Trim()
}

New-Item -ItemType Directory -Force -Path (Join-Path $Root 'dist\logs') | Out-Null
$Results = New-Object System.Collections.Generic.List[string]

function Build-One($dir, $label) {
    $props = Join-Path $dir 'gradle.properties'
    $id = Get-Prop $props 'mod_id'
    $mc = Get-Prop $props 'minecraft_version'
    $mv = Get-Prop $props 'mod_version'
    $loader = if (Get-Prop $props 'neo_version') { 'neoforge' } elseif (Get-Prop $props 'forge_version') { 'forge' } else { 'fabric' }
    $log = Join-Path $Root "dist\logs\$label.log"
    $out = "$id-$loader-$mc-$mv.jar"
    Write-Host ''
    Write-Host "=== $label  $loader  (Minecraft $mc, mod $mv)   log: dist\logs\$label.log"
    Remove-Item (Join-Path $Root "dist\$out") -ErrorAction SilentlyContinue   # never leave an old jar that looks current
    Push-Location $dir
    cmd /c "gradlew.bat build --console=plain > `"$log`" 2>&1"
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) {
        Select-String -Path $log -Pattern 'error:|What went wrong|^> [^T]|FAILED' | Select-Object -First 15 | ForEach-Object { Write-Host $_.Line }
        $Results.Add("FAILED  $label   (see dist\logs\$label.log)"); return
    }
    $jar = Get-ChildItem (Join-Path $dir 'build\libs\*.jar') -ErrorAction SilentlyContinue |
           Where-Object { $_.Name -notmatch '-sources|-dev|-slim|-javadoc' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $jar) { $Results.Add("FAILED  $label   (built, but no jar in build\libs)"); return }
    Copy-Item $jar.FullName (Join-Path $Root "dist\$out") -Force
    $note = "dist\$out"
    if ($Mods) {
        Get-ChildItem $Mods -Filter "$id-*.jar" -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue
        if (Get-ChildItem $Mods -Filter "$id-*.jar" -ErrorAction SilentlyContinue) {
            $note += '  NOT installed: the old jar is in use (close Minecraft and run again)'
        } else {
            Copy-Item $jar.FullName (Join-Path $Mods $out) -Force
            $note += "  + installed into $Mods"
        }
    }
    $Results.Add("OK      $label   $note")
}

# mc/* branches, if the repo has any (it has none until a second Minecraft version is added)
$branches = @()
if (Test-Path (Join-Path $Root '.git')) {
    $branches = git for-each-ref --format='%(refname:short)' refs/heads/mc/ refs/remotes/origin/mc/ 2>$null |
        ForEach-Object { $_ -replace '^origin/', '' -replace '^mc/', '' } | Sort-Object -Unique
}

if ($Here -or (($branches.Count -eq 0) -and ($Versions.Count -eq 0))) {
    $branch = if (Test-Path (Join-Path $Root '.git')) { (git branch --show-current) -replace '/', '-' } else { 'folder' }
    if (-not $branch) { $branch = 'detached' }
    Build-One $Root "here-$branch"
} else {
    git fetch --quiet origin 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Host "(couldn't reach GitHub, using the branches already on this computer)" }
    if ($Versions.Count -eq 0) {
        $Versions = $branches | Sort-Object { try { [version]$_ } catch { [version]'0.0' } }
    }
    if (git status --porcelain) {
        Write-Host 'Note: you have uncommitted changes. They are NOT in these builds (only committed code is). Use --here to build them.'
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $Root '.build') | Out-Null
    foreach ($v in $Versions) {
        # your local branch if you have one (it may have commits you haven't pushed), otherwise GitHub's
        git rev-parse -q --verify "refs/heads/mc/$v" *> $null
        if ($LASTEXITCODE -eq 0) { $ref = "mc/$v" }
        else {
            git rev-parse -q --verify "refs/remotes/origin/mc/$v" *> $null
            if ($LASTEXITCODE -eq 0) { $ref = "origin/mc/$v" } else { $Results.Add("FAILED  $v   (no branch mc/$v)"); continue }
        }
        $wt = Join-Path $Root ".build\mc-$v"
        if (Test-Path (Join-Path $wt '.git')) { git -C $wt checkout -q --force --detach $ref }
        else {
            if (Test-Path $wt) { Remove-Item -Recurse -Force $wt }
            git worktree prune
            git worktree add -q --force --detach $wt $ref
        }
        Build-One $wt $v
    }
}

Write-Host ''
Write-Host '================ Summary ================'
$Results | ForEach-Object { Write-Host $_ }
Write-Host "Jars are in: $Root\dist"
if ($Results | Where-Object { $_ -match '^FAILED' }) { exit 1 } else { exit 0 }
