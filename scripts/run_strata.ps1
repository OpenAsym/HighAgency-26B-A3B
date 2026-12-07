param(
    [switch]$Uncensored,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

if ($Help) {
    Write-Output "Usage: .\scripts\run_strata.ps1 [-Uncensored]"
    exit 0
}

$HfRepo = if ($env:HF_REPO) { $env:HF_REPO } else { "OpenAsym/HighAgency-26B-A3B" }
$InstallDir = if ($env:INSTALL_DIR) { $env:INSTALL_DIR } else { Join-Path $HOME ".highagency" }
$BindHost = if ($env:HOST) { $env:HOST } else { "127.0.0.1" }
$Port = if ($env:PORT) { $env:PORT } else { "8080" }
$MaxContext = $env:MAX_CONTEXT
$KvCache = $env:KV_CACHE
$Parallel = $env:PARALLEL
$Drafting = $env:DRAFTING
$ApiKey = $env:API_KEY
$DFlash2Url = if ($env:DFLASH2_URL) { $env:DFLASH2_URL } else { "https://huggingface.co/strata-engine/Inkling-2-Mini-DFlash2/resolve/04ecd36faef74e696f0a7b6b3c119264442a6234/Inkling-2-Mini-DFlash2-mix.safetensors" }

if ($Uncensored) {
    $PackName = "HighAgency-26B-A3B-Uncensored-SQv2-20.strata"
    $Alias = "HighAgency-26B-A3B-Uncensored"
} else {
    $PackName = "HighAgency-26B-A3B-SQv2-20.strata"
    $Alias = "HighAgency-26B-A3B"
}

$ModelDir = Join-Path $InstallDir "models\strata"
New-Item -ItemType Directory -Force -Path $ModelDir | Out-Null
$PackPath = Join-Path $ModelDir $PackName
$DFlash2Path = Join-Path $ModelDir "dflash2.safetensors"

function Find-StrataBin {
    $cmd = Get-Command strata -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $localCmd = Join-Path $env:LOCALAPPDATA "Strata\terminal\current\bin\strata.cmd"
    if (Test-Path $localCmd) { return $localCmd }
    $localExe = Join-Path $env:LOCALAPPDATA "Strata\terminal\current\bin\strata.exe"
    if (Test-Path $localExe) { return $localExe }
    return $null
}

$StrataBin = Find-StrataBin
if (-not $StrataBin) {
    Write-Output "Installing Strata..."
    Invoke-RestMethod -TimeoutSec 120 "https://github.com/Niko1221/Strata/releases/latest/download/install.ps1" | Invoke-Expression
    $StrataBin = Find-StrataBin
    if (-not $StrataBin) {
        throw "Error: strata binary not found after install"
    }
}

if (-not (Test-Path $PackPath)) {
    Write-Output "Downloading $PackName..."
    $Url = "https://huggingface.co/$HfRepo/resolve/main/strata/$PackName"
    $DlDir = Join-Path $InstallDir "models_dl"
    if (Get-Command hf -ErrorAction SilentlyContinue) {
        & hf download $HfRepo "strata/$PackName" --local-dir $DlDir
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Move-Item -Force (Join-Path $DlDir "strata\$PackName") $PackPath
        Remove-Item -Recurse -Force $DlDir
    } elseif (Get-Command huggingface-cli -ErrorAction SilentlyContinue) {
        & huggingface-cli download $HfRepo "strata/$PackName" --local-dir $DlDir
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Move-Item -Force (Join-Path $DlDir "strata\$PackName") $PackPath
        Remove-Item -Recurse -Force $DlDir
    } else {
        & curl.exe -fL -C - $Url -o "$PackPath.part"
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Move-Item -Force "$PackPath.part" $PackPath
    }
}

if (-not (Test-Path $DFlash2Path)) {
    Write-Output "Downloading DFlash 2 drafter..."
    & curl.exe -fL -C - $DFlash2Url -o "$DFlash2Path.part"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Move-Item -Force "$DFlash2Path.part" $DFlash2Path
}

$ArgsList = @(
    "launch",
    "--model-path", $PackPath,
    "--custom-label", $Alias,
    "--vision", "off",
    "--port", $Port,
    "--restart",
    "--yes",
    "--no-tui"
)

if ($BindHost -eq "127.0.0.1" -or $BindHost -eq "localhost") {
    $ArgsList += @("--access", "local")
} elseif ($BindHost -eq "0.0.0.0") {
    $ArgsList += @("--access", "lan")
} else {
    $ArgsList += @("--listen", $BindHost)
}

if ($MaxContext) { $ArgsList += @("--context", $MaxContext) }
if ($KvCache) { $ArgsList += @("--kv", $KvCache) }
if ($Parallel) { $ArgsList += @("--parallel", $Parallel) }
if ($Drafting) { $ArgsList += @("--drafting", $Drafting) }
if ($ApiKey) { $ArgsList += @("--api-key", $ApiKey) }

& $StrataBin @ArgsList
exit $LASTEXITCODE
