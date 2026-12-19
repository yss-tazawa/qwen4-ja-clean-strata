# Convert an official Qwen4 / ja-clean GGUF into a Strata q4_lite pack (trunk40.gguf + pack).
# Usage:
#   .\convert.ps1 -Gguf "D:\Models\Qwen4-35B-A3B-ja-clean-IQ4_XS.gguf" -OutDir "C:\Strata\models\ja-clean-strata\IQ4_XS"
# For two-shard GGUFs (Heretic UD / GSQ-RCO), pass the first shard as -Gguf; the second shard is used later as --ple-gguf.
param(
    [Parameter(Mandatory = $true)][string]$Gguf,
    [Parameter(Mandatory = $true)][string]$OutDir,
    [string]$ToolsDir = (Join-Path $env:LOCALAPPDATA 'Strata\components\control\0.1.82\tools'),
    [string]$Python = (Join-Path $env:LOCALAPPDATA 'Strata\components\control\0.1.82\python\python.exe')
)
$ErrorActionPreference = 'Stop'
$split = Join-Path $ToolsDir 'qwen4_split_gguf.py'
$pack  = Join-Path $ToolsDir 'iq_pack.py'
if (-not (Test-Path $split) -or -not (Test-Path $pack)) {
    throw "Strata conversion tools not found in $ToolsDir. Pass -ToolsDir pointing to <Strata control>\tools."
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$trunk = Join-Path $OutDir 'trunk40.gguf'
& $Python $split --gguf $Gguf --out $trunk
if ($LASTEXITCODE -ne 0) { throw "qwen4_split_gguf.py failed ($LASTEXITCODE)" }
& $Python $pack --gguf $trunk --out (Join-Path $OutDir 'pack') --compat-bf16
if ($LASTEXITCODE -ne 0) { throw "iq_pack.py failed ($LASTEXITCODE)" }
Write-Host "Done: $trunk and $OutDir\pack"
