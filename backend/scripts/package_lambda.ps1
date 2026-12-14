<#
.SYNOPSIS
Empaqueta el backend Python + FastAPI + Mangum para AWS Lambda (runtime python3.11, x86_64).
Usa ruedas manylinux2014_x86_64 para garantizar compatibilidad con Amazon Linux en Lambda.
#>
param(
    [string]$PythonVersion = "3.11",
    [string]$OutputZip = "lambda_package.zip"
)

$ErrorActionPreference = "Stop"

$BackendDir = Split-Path -Parent $PSScriptRoot
$BuildDir = Join-Path $BackendDir ".lambda_build"
$ZipPath = Join-Path $BackendDir $OutputZip
$ReqFile = Join-Path $BackendDir "requirements.txt"

Write-Host "==> Limpiando compilación previa..."
if (Test-Path $BuildDir) { Remove-Item $BuildDir -Recurse -Force }
if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
New-Item -ItemType Directory -Path $BuildDir | Out-Null

Write-Host "==> Instalando dependencias Linux (python $PythonVersion, x86_64)..."
python -m pip install `
    -r $ReqFile `
    --platform manylinux2014_x86_64 `
    --implementation cp `
    --python-version $PythonVersion `
    --only-binary=:all: `
    --upgrade `
    --target $BuildDir

if ($LASTEXITCODE -ne 0) {
    throw "pip install falló con código $LASTEXITCODE"
}

Write-Host "==> Copiando código fuente de app/..."
Copy-Item -Path (Join-Path $BackendDir "app") -Destination (Join-Path $BuildDir "app") -Recurse -Force

# Excluir cachés y pruebas del paquete Lambda para reducir tamaño
Get-ChildItem -Path $BuildDir -Recurse -Directory -Include "__pycache__", "test" |
    Where-Object { $_.FullName -like "*\app\*" -or $_.Name -eq "__pycache__" } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "==> Creando $ZipPath..."
Push-Location $BuildDir
try {
    Compress-Archive -Path * -DestinationPath $ZipPath -CompressionLevel Optimal
} finally {
    Pop-Location
}

$SizeMB = [math]::Round((Get-Item $ZipPath).Length / 1MB, 2)
Write-Host "==> Paquete listo: $ZipPath ($SizeMB MB)"
Write-Host "    Handler esperado en AWS Lambda: app.aws.lambda_handler.handler"
