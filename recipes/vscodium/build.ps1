$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$script:Utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    [System.IO.File]::WriteAllText($Path, $Content, $script:Utf8NoBom)
}

function Read-Utf8Text {
    param([string]$Path)
    return [System.IO.File]::ReadAllText($Path)
}

function Assert-NativeSuccess {
    param([string]$Description)
    if ($LASTEXITCODE -ne 0) {
        throw "$Description failed with exit code $LASTEXITCODE"
    }
}

function Copy-Tree {
    param([string]$Source, [string]$Destination)
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    Get-ChildItem -LiteralPath $Source -Force | ForEach-Object {
        $target = Join-Path $Destination $_.Name
        if ($_.PSIsContainer) {
            Copy-Tree -Source $_.FullName -Destination $target
        } else {
            Copy-Item -LiteralPath $_.FullName -Destination $target -Force
        }
    }
}

function Replace-Text {
    param([string]$Path, [string]$Old, [string]$New)
    $content = Read-Utf8Text $Path
    $content = $content.Replace($Old, $New)
    Write-Utf8NoBom $Path $content
}

function Replace-RegexText {
    param([string]$Path, [string]$Pattern, [string]$Replacement)
    $content = Read-Utf8Text $Path
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, $Pattern, $Replacement)
    Write-Utf8NoBom $Path $content
}

function Assert-FileContains {
    param([string]$Path, [string]$Needle)
    if (-not (Select-String -LiteralPath $Path -SimpleMatch -Pattern $Needle -Quiet)) {
        throw "$Path does not contain $Needle"
    }
}

function Invoke-JsonHelper {
    param([string[]]$Arguments)
    & python (Join-Path $RecipeDir "json_helpers.py") @Arguments
    Assert-NativeSuccess "python json_helpers.py $($Arguments -join ' ')"
}

function Get-RemoteFile {
    param([string]$Uri, [string]$OutFile)
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing
            return
        } catch {
            if ($attempt -eq 3) {
                throw
            }
            Start-Sleep -Seconds (5 * $attempt)
        }
    }
}

function Apply-Actions {
    param([string]$Path, [string]$Root)
    $entries = (Read-Utf8Text $Path) | ConvertFrom-Json
    foreach ($entry in @($entries)) {
        if ($entry.action -eq "remove") {
            foreach ($relativePath in @($entry.paths)) {
                $target = Join-Path $Root ($relativePath -replace "/", "\")
                if (Test-Path -LiteralPath $target) {
                    Remove-Item -LiteralPath $target -Recurse -Force
                    Write-Host "Removed: $relativePath"
                } else {
                    throw "Not found: $relativePath"
                }
            }
        }
    }
}

function Apply-Patch {
    param([string]$Path)
    Write-Host "applying patch: $Path"
    $content = Read-Utf8Text $Path
    $content = $content.Replace("!!APP_NAME!!", $env:APP_NAME)
    $content = $content.Replace("!!APP_NAME_LC!!", $env:APP_NAME_LC)
    $content = $content.Replace("!!ASSETS_REPOSITORY!!", $env:ASSETS_REPOSITORY)
    $content = $content.Replace("!!BINARY_NAME!!", $env:BINARY_NAME)
    $content = $content.Replace("!!GH_REPO_PATH!!", $env:GH_REPO_PATH)
    $content = $content.Replace("!!GLOBAL_DIRNAME!!", $env:GLOBAL_DIRNAME)
    $content = $content.Replace("!!ORG_NAME!!", $env:ORG_NAME)
    $content = $content.Replace("!!RELEASE_VERSION!!", $env:RELEASE_VERSION)
    $content = $content.Replace("!!TUNNEL_APP_NAME!!", $env:TUNNEL_APP_NAME)

    $temporaryPatch = [System.IO.Path]::GetTempFileName()
    try {
        Write-Utf8NoBom $temporaryPatch $content
        & git apply --ignore-whitespace -- $temporaryPatch
        Assert-NativeSuccess "git apply $Path"
    } finally {
        if (Test-Path -LiteralPath $temporaryPatch) {
            Remove-Item -LiteralPath $temporaryPatch -Force -ErrorAction SilentlyContinue
        }
    }
}

function Seed-NodeHeaders {
    param([string]$Version, [string]$NodeIncludeDir)
    if (-not (Test-Path -LiteralPath $NodeIncludeDir)) {
        throw "Missing node headers for $Version at $NodeIncludeDir"
    }
    $target = Join-Path $env:LOCALAPPDATA "node-gyp\Cache\$Version"
    $includeDir = Join-Path $target "include"
    New-Item -ItemType Directory -Force -Path $includeDir | Out-Null
    $destination = Join-Path $includeDir "node"
    if (Test-Path -LiteralPath $destination) {
        Remove-Item -LiteralPath $destination -Recurse -Force
    }
    Copy-Item -LiteralPath $NodeIncludeDir -Destination $destination -Recurse -Force
    Write-Utf8NoBom (Join-Path $target "installVersion") "11`n"
}

function Invoke-UndoTelemetry {
    param([string]$VscodeRoot)
    $candidates = @(
        (Join-Path $VscodeRoot "node_modules\@vscode\ripgrep\bin\rg.exe"),
        (Join-Path $VscodeRoot "node_modules\@vscode\ripgrep\bin\rg"),
        (Join-Path $VscodeRoot "node_modules\@vscode\ripgrep-universal\bin\win32-x64\rg.exe")
    )
    $ripgrep = $null
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            $ripgrep = $candidate
            break
        }
    }
    if (-not $ripgrep) {
        $command = Get-Command rg -ErrorAction SilentlyContinue
        if ($command) {
            $ripgrep = $command.Source
        }
    }
    if (-not $ripgrep) {
        throw "ripgrep binary not found"
    }

    $matches = & $ripgrep --no-ignore -l '\.data\.microsoft\.com' .
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0 -and $exitCode -ne 1) {
        throw "ripgrep failed with exit code $exitCode"
    }
    foreach ($relativePath in @($matches)) {
        if ([string]::IsNullOrWhiteSpace($relativePath)) {
            continue
        }
        if ([System.IO.Path]::IsPathRooted($relativePath)) {
            $fullPath = $relativePath
        } else {
            $fullPath = [System.IO.Path]::GetFullPath((Join-Path $VscodeRoot $relativePath))
        }
        $content = Read-Utf8Text $fullPath
        $updated = [System.Text.RegularExpressions.Regex]::Replace($content, '//[^/]+\.data\.microsoft\.com', '//0.0.0.0')
        if ($updated -ne $content) {
            Write-Host "found: $relativePath"
            Write-Utf8NoBom $fullPath $updated
        }
    }
}

function New-LicenseRtf {
    param([string]$LicenseTxt, [string]$LicenseRtf)
    $content = (Read-Utf8Text $LicenseTxt).Replace("`r`n", "`n").Replace("`r", "`n")
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, '([A-Za-z,])\n([A-Za-z])', '$1 $2')
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, '\n\n', '\par' + "`n`n")
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, '(\\par\n)', '\line$1')
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, '\s*(Copyright)', '\line' + "`n" + '$1')
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, '(\\par)\\line', '$1' + "`n")
    $header = "{\rtf1\ansi\deff0{\fonttbl{\f0\fnil\fcharset0 Consolas;}}`n\viewkind4\uc1\pard\lang1033\f0\fs22`n`n"
    $trailer = "\par`n}`n"
    Write-Utf8NoBom $LicenseRtf ($header + $content + $trailer)
}

$ElectronVersion = "43.7.7"
$BuildNodeVersion = "22.22.1"
$RemoteNodeVersion = "24.22.1"

$SrcDir = $env:SRC_DIR
$RecipeDir = $env:RECIPE_DIR
$Prefix = $env:PREFIX
$BuildPrefix = $env:BUILD_PREFIX
$LibraryPrefix = $env:LIBRARY_PREFIX
if (-not $LibraryPrefix) {
    $LibraryPrefix = Join-Path $Prefix "Library"
}
$LibraryBin = $env:LIBRARY_BIN
if (-not $LibraryBin) {
    $LibraryBin = Join-Path $LibraryPrefix "bin"
}

$VscodiumDir = Join-Path $SrcDir "vscodium"
$VscodeDir = Join-Path $VscodiumDir "vscode"
$PatchDir = Join-Path $SrcDir "conda-patches"

$VscodeVersion = $env:PKG_VERSION.Substring(0, $env:PKG_VERSION.Length - 4)

$env:APP_NAME = "VSCodium"
$env:APP_NAME_LC = "vscodium"
$env:ASSETS_REPOSITORY = "VSCodium/vscodium"
$env:BINARY_NAME = "codium"
$env:GH_REPO_PATH = "VSCodium/vscodium"
$env:GLOBAL_DIRNAME = "vscodium"
$env:ORG_NAME = "VSCodium"
$env:TUNNEL_APP_NAME = "codium-tunnel"
$env:VSCODE_QUALITY = "stable"
$env:OS_NAME = "windows"
$env:VSCODE_ARCH = "x64"
$env:CI_BUILD = "no"
$env:RELEASE_VERSION = $env:PKG_VERSION
$env:VSCODE_VERSION = $VscodeVersion
$env:MAX_OLD_SPACE_SIZE = "8192"
$env:NODE_OPTIONS = "--max-old-space-size=$($env:MAX_OLD_SPACE_SIZE)"
$env:ELECTRON_SKIP_BINARY_DOWNLOAD = "1"
$env:PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1"
$env:LOCALAPPDATA = Join-Path $SrcDir "localappdata"
New-Item -ItemType Directory -Force -Path $env:LOCALAPPDATA | Out-Null

$stableJson = Join-Path $VscodiumDir "upstream\stable.json"
$commitOutput = & python (Join-Path $RecipeDir "json_helpers.py") commit $stableJson $VscodeVersion
Assert-NativeSuccess "python json_helpers.py commit"
$VscodeCommit = ($commitOutput | Out-String).Trim()
if (-not $VscodeCommit) {
    throw "No VS Code commit for tag $VscodeVersion in upstream/stable.json"
}
$env:VSCODE_COMMIT = $VscodeCommit
$env:BUILD_SOURCEVERSION = $VscodeCommit

Move-Item -LiteralPath (Join-Path $SrcDir "vscode") -Destination $VscodeDir

Assert-FileContains (Join-Path $VscodeDir ".npmrc") ('target="{0}"' -f $ElectronVersion)
Assert-FileContains (Join-Path $VscodeDir "build\.npmrc") ('target="{0}"' -f $BuildNodeVersion)
Assert-FileContains (Join-Path $VscodeDir "remote\.npmrc") ('target="{0}"' -f $RemoteNodeVersion)

Copy-Tree -Source (Join-Path $VscodiumDir "src\stable") -Destination $VscodeDir
Copy-Item -LiteralPath (Join-Path $VscodiumDir "LICENSE") -Destination (Join-Path $VscodeDir "LICENSE.txt") -Force
Copy-Tree -Source (Join-Path $RecipeDir "patches") -Destination $PatchDir

& git init -q $VscodeDir
Assert-NativeSuccess "git init"
& git -C $VscodeDir config core.autocrlf false
Assert-NativeSuccess "git config core.autocrlf"
& git -C $VscodeDir config core.eol lf
Assert-NativeSuccess "git config core.eol"
& git -C $VscodeDir config core.safecrlf false
Assert-NativeSuccess "git config core.safecrlf"
& git -C $VscodeDir config core.longpaths true
Assert-NativeSuccess "git config core.longpaths"

Set-Location -LiteralPath $VscodeDir

$vsixDir = Join-Path $VscodeDir ".conda-vsix"
New-Item -ItemType Directory -Force -Path $vsixDir | Out-Null
Copy-Item -LiteralPath (Join-Path $SrcDir "vsix-js-debug\ms-vscode.js-debug.1.140.0.vsix") -Destination $vsixDir -Force
Copy-Item -LiteralPath (Join-Path $SrcDir "vsix-js-debug-companion\ms-vscode.js-debug-companion.1.1.3.vsix") -Destination $vsixDir -Force
Copy-Item -LiteralPath (Join-Path $SrcDir "vsix-js-profile-table\ms-vscode.vscode-js-profile-table.1.0.11.vsix") -Destination $vsixDir -Force

$productPath = Join-Path $VscodeDir "product.json"
Invoke-JsonHelper -Arguments @(
    "merge-product",
    $productPath,
    (Join-Path $RecipeDir "product-overrides.json"),
    (Join-Path $VscodiumDir "product.json")
)

$upstreamPatches = Join-Path $VscodiumDir "patches"
foreach ($actionFile in (Get-ChildItem -LiteralPath $upstreamPatches -Filter "*.json" | Where-Object { -not $_.PSIsContainer } | Sort-Object Name)) {
    Write-Host "applying actions: $($actionFile.FullName)"
    Apply-Actions -Path $actionFile.FullName -Root $VscodeDir
}
foreach ($patchFile in (Get-ChildItem -LiteralPath $upstreamPatches -Filter "*.patch" | Where-Object { -not $_.PSIsContainer } | Sort-Object Name)) {
    Apply-Patch -Path $patchFile.FullName
}
$windowsPatches = Join-Path $upstreamPatches "windows"
if (Test-Path -LiteralPath $windowsPatches) {
    foreach ($patchFile in (Get-ChildItem -LiteralPath $windowsPatches -Filter "*.patch" | Where-Object { -not $_.PSIsContainer } | Sort-Object Name)) {
        Apply-Patch -Path $patchFile.FullName
    }
}
foreach ($patchFile in (Get-ChildItem -LiteralPath $PatchDir -Filter "*.patch" | Where-Object { -not $_.PSIsContainer } | Sort-Object Name)) {
    Apply-Patch -Path $patchFile.FullName
}

Seed-NodeHeaders -Version $ElectronVersion -NodeIncludeDir (Join-Path $SrcDir "headers-electron\include\node")
Seed-NodeHeaders -Version $BuildNodeVersion -NodeIncludeDir (Join-Path $SrcDir "headers-node-22\include\node")
$remoteNodeHeaders = Join-Path $SrcDir "headers-node-24\include\node"
if (-not (Test-Path -LiteralPath $remoteNodeHeaders)) {
    $remoteNodeHeaders = Join-Path $BuildPrefix "include\node"
}
if (-not (Test-Path -LiteralPath $remoteNodeHeaders)) {
    $remoteNodeHeaders = Join-Path $BuildPrefix "Library\include\node"
}
Seed-NodeHeaders -Version $RemoteNodeVersion -NodeIncludeDir $remoteNodeHeaders

$electronUrl = "https://github.com/electron/electron/releases/download/v$ElectronVersion"
$sha256 = [System.Security.Cryptography.SHA256]::Create()
$hashBytes = $sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($electronUrl))
$urlHash = -join ($hashBytes | ForEach-Object { $_.ToString("x2") })
$electronCache = Join-Path $env:LOCALAPPDATA "electron\Cache\$urlHash"
New-Item -ItemType Directory -Force -Path $electronCache | Out-Null
$electronZipName = "electron-v$ElectronVersion-win32-x64.zip"
Copy-Item -LiteralPath (Join-Path $SrcDir "electron-zip\$electronZipName") -Destination (Join-Path $electronCache $electronZipName) -Force
Copy-Item -LiteralPath (Join-Path $VscodeDir "build\checksums\electron.txt") -Destination (Join-Path $electronCache "SHASUMS256.txt") -Force

& node build/npm/preinstall.ts
Assert-NativeSuccess "node build/npm/preinstall.ts"

$npmInstalled = $false
for ($attempt = 1; $attempt -le 5; $attempt++) {
    & npm ci
    if ($LASTEXITCODE -eq 0) {
        $npmInstalled = $true
        break
    }
    if ($attempt -eq 5) {
        throw "Npm install failed too many times"
    }
    Write-Host "Npm install failed $attempt, trying again..."
    Start-Sleep -Seconds (15 * ($attempt + 1))
}
if (-not $npmInstalled) {
    throw "Npm install failed"
}

Invoke-UndoTelemetry -VscodeRoot $VscodeDir

$packageJsonPath = Join-Path $VscodeDir "package.json"
Replace-Text -Path $packageJsonPath -Old "Microsoft Corporation" -New "VSCodium"
Replace-Text -Path $packageJsonPath -Old "--max-old-space-size=8192" -New "--max-old-space-size=$($env:MAX_OLD_SPACE_SIZE)"
$electronTsPath = Join-Path $VscodeDir "build\lib\electron.ts"
Replace-Text -Path $electronTsPath -Old "Microsoft Corporation" -New "VSCodium"
Replace-RegexText -Path $electronTsPath -Pattern '([0-9]) Microsoft' -Replacement '$1 VSCodium'
Invoke-JsonHelper -Arguments @("set-version", $packageJsonPath, $env:RELEASE_VERSION)

$announcements = (Read-Utf8Text (Join-Path $VscodiumDir "announcements-builtin.json")).Replace("`r", "").Replace("`n", "")
$gettingStartedPath = Join-Path $VscodeDir "src\vs\workbench\contrib\welcomeGettingStarted\browser\gettingStarted.ts"
Replace-Text -Path $gettingStartedPath -Old "[/* BUILTIN_ANNOUNCEMENTS */]" -New $announcements

& npm run gulp vscode-min-prepack
Assert-NativeSuccess "npm run gulp vscode-min-prepack"

New-LicenseRtf -LicenseTxt (Join-Path $VscodeDir "LICENSE.txt") -LicenseRtf (Join-Path $VscodeDir "LICENSE.rtf")

$innoUpdaterPath = Join-Path $VscodeDir "build\win32\inno_updater.exe"
if (Test-Path -LiteralPath $innoUpdaterPath) {
    Remove-Item -LiteralPath $innoUpdaterPath -Force
}
Get-RemoteFile -Uri "https://github.com/VSCodium/inno-updater/releases/download/v0.26.1/inno_updater.exe" -OutFile $innoUpdaterPath

& npm run copy-policy-dto --prefix build
Assert-NativeSuccess "npm run copy-policy-dto --prefix build"
& node build/lib/policies/policyGenerator.ts build/lib/policies/policyData.jsonc win32
Assert-NativeSuccess "policyGenerator"

& npm run gulp "vscode-win32-x64-min-packing"
Assert-NativeSuccess "npm run gulp vscode-win32-x64-min-packing"

$product = (Read-Utf8Text $productPath) | ConvertFrom-Json
$applicationName = $product.applicationName
$nameShort = $product.nameShort
$serverApplicationName = $product.serverApplicationName
$tunnelApplicationName = $product.tunnelApplicationName

Set-Location -LiteralPath (Join-Path $VscodeDir "cli")

$env:CARGO_NET_GIT_FETCH_WITH_CLI = "true"
$env:VSCODE_CLI_APP_NAME = $env:APP_NAME_LC
$env:VSCODE_CLI_BINARY_NAME = $serverApplicationName
$env:VSCODE_CLI_UPDATE_ENDPOINT = "https://raw.githubusercontent.com/VSCodium/versions/refs/heads/master"
$env:VSCODE_CLI_DOWNLOAD_ENDPOINT = "https://github.com/VSCodium/vscodium/releases"
$env:OPENSSL_DIR = Join-Path $Prefix "Library"
$env:OPENSSL_INCLUDE_DIR = Join-Path $Prefix "Library\include"
$env:OPENSSL_LIB_DIR = Join-Path $Prefix "Library\lib"
$env:OPENSSL_NO_VENDOR = "1"
$env:VSCODE_CLI_CFLAGS = "/guard:cf /Qspectre"
$env:RUSTFLAGS = "-Ctarget-feature=+crt-static -Clink-args=/guard:cf -Clink-args=/CETCOMPAT"

& cargo build --release --locked --bin=code
Assert-NativeSuccess "cargo build"

$releaseDir = Join-Path $VscodiumDir "VSCode-win32-x64"
$releaseBinDir = Join-Path $releaseDir "bin"
New-Item -ItemType Directory -Force -Path $releaseBinDir | Out-Null
$tunnelExeName = "$tunnelApplicationName.exe"
Copy-Item -LiteralPath (Join-Path $VscodeDir "cli\target\release\code.exe") -Destination (Join-Path $releaseBinDir $tunnelExeName) -Force

$shareParent = Join-Path $LibraryPrefix "share"
$shareDir = Join-Path $shareParent $env:APP_NAME_LC
New-Item -ItemType Directory -Force -Path $shareParent | Out-Null
if (Test-Path -LiteralPath $shareDir) {
    Remove-Item -LiteralPath $shareDir -Recurse -Force
}
Copy-Item -LiteralPath $releaseDir -Destination $shareDir -Recurse -Force

$mainExeName = "$nameShort.exe"
if (-not (Test-Path -LiteralPath (Join-Path $shareDir $mainExeName))) {
    throw "Expected main executable $mainExeName not found in $shareDir"
}
New-Item -ItemType Directory -Force -Path $LibraryBin | Out-Null

$launcherPath = Join-Path $LibraryBin "$applicationName.cmd"
$launcherLines = @(
    "@echo off",
    "setlocal",
    "set VSCODE_DEV=",
    "set ELECTRON_RUN_AS_NODE=1",
    "`"%~dp0..\share\$($env:APP_NAME_LC)\$mainExeName`" `"%~dp0..\share\$($env:APP_NAME_LC)\resources\app\out\cli.js`" %*",
    "IF %ERRORLEVEL% NEQ 0 EXIT /b %ERRORLEVEL%",
    "endlocal"
)
Write-Utf8NoBom $launcherPath (($launcherLines -join "`r`n") + "`r`n")

Copy-Item -LiteralPath (Join-Path $shareDir "bin\$tunnelExeName") -Destination (Join-Path $LibraryBin $tunnelExeName) -Force
