# Sestavi vlastni Oracle XE image s eshop schematem, daty a ucty.
param(
    [string]$ImageTag = "oracle-mcp/eshop-xe:21.3.0",
    [string]$BaseImage = "container-registry.oracle.com/database/express:21.3.0-xe",
    [string]$BuildContainer = "oracle-mcp-build",
    [int]$TimeoutMinutes = 35,
    [switch]$ExportOradata
)

$ErrorActionPreference = "Stop"

$ScriptDir = $PSScriptRoot
$ProjectRoot = Resolve-Path (Join-Path $ScriptDir "..")
Set-Location $ProjectRoot

function Get-EnvValue {
    param([string]$Key, [string]$Default)
    $envFile = Join-Path $ProjectRoot ".env"
    if (Test-Path $envFile) {
        $line = Get-Content $envFile | Where-Object { $_ -match "^$([regex]::Escape($Key))=" } | Select-Object -Last 1
        if ($line) {
            return ($line -split "=", 2)[1]
        }
    }
    return $Default
}

$OraclePwd = Get-EnvValue "ORACLE_PWD" "OracleDev1"
$EshopSchemaPwd = Get-EnvValue "ESHOP_SCHEMA_PWD" "EshopSchema1"
$EshopReaderPwd = Get-EnvValue "ESHOP_READER_PWD" "EshopReader1"
$EshopAdminPwd = Get-EnvValue "ESHOP_ADMIN_PWD" "EshopAdmin1"

function Write-Log([string]$Message) {
    Write-Host "[build-image] $Message"
}

function Get-EshopProductCount {
    $cmd = @"
sqlplus -s eshop_reader/${EshopReaderPwd}@XEPDB1 <<'EOSQL'
SET HEADING OFF FEEDBACK OFF PAGESIZE 0 TRIMSPOOL ON
SELECT COUNT(*) FROM eshop.products;
EXIT;
EOSQL
"@
    $out = docker exec $BuildContainer bash -c $cmd 2>&1
    if ($LASTEXITCODE -ne 0) { return $null }
    $digits = ($out -join "" -replace "\D", "")
    if ([string]::IsNullOrEmpty($digits)) { return $null }
    return [int]$digits
}

function Invoke-EshopBootstrap {
    Write-Log "Spoustim init skripty rucne (startup mount)..."
    docker exec -e "ESHOP_SCHEMA_PWD=$EshopSchemaPwd" -e "ESHOP_READER_PWD=$EshopReaderPwd" -e "ESHOP_ADMIN_PWD=$EshopAdminPwd" `
        $BuildContainer bash /opt/oracle/scripts/startup/00_init_users.sh
    docker exec $BuildContainer bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/01_schema.sql"
    docker exec $BuildContainer bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/02_seed.sql"
    docker exec $BuildContainer bash -c "sqlplus -s / as sysdba @/opt/oracle/scripts/startup/03_users.sql"
}

Write-Log "Odstranuji stary build kontejner (pokud existuje)..."
$prevEap = $ErrorActionPreference
$ErrorActionPreference = "SilentlyContinue"
docker rm -f $BuildContainer *>$null
$ErrorActionPreference = $prevEap

$startupMount = "$(Join-Path $ScriptDir 'startup'):/opt/oracle/scripts/startup:ro"

Write-Log "Spoustim inicializaci ($BaseImage)..."
docker run -d --name $BuildContainer `
    -e "ORACLE_PWD=$OraclePwd" `
    -e "ESHOP_SCHEMA_PWD=$EshopSchemaPwd" `
    -e "ESHOP_READER_PWD=$EshopReaderPwd" `
    -e "ESHOP_ADMIN_PWD=$EshopAdminPwd" `
    -v $startupMount `
    $BaseImage | Out-Null

Write-Log "Cekam na vytvoreni databaze a seed eshopu (max. $TimeoutMinutes min)..."
$deadline = (Get-Date).AddMinutes($TimeoutMinutes)
$ready = $false
$verified = $false

while ((Get-Date) -lt $deadline) {
    $logs = docker logs $BuildContainer 2>&1 | Out-String
    if ($logs -match "DATABASE IS READY TO USE") {
        $ready = $true
    }
    if ($ready) {
        $count = Get-EshopProductCount
        if ($count -eq 8) {
            $verified = $true
            break
        }
        if ($null -eq $script:bootstrapTried -and $count -eq 0) {
            $script:bootstrapTried = $true
            Invoke-EshopBootstrap
        }
    }
    Start-Sleep -Seconds 10
}

if (-not $verified) {
    $lastCount = Get-EshopProductCount
    Write-Log "Posledni pocet produktu: $(if ($null -eq $lastCount) { 'nelze precist' } else { $lastCount })"
    Write-Log "Timeout - posledni logy kontejneru:"
    docker logs --tail 80 $BuildContainer
    docker rm -f $BuildContainer | Out-Null
    throw "Eshop se nepodarilo inicializovat v casovem limitu."
}

Write-Log "Eshop overen (8 produktu)."
Write-Log "Ukoncuji kontejner (checkpoint dat)..."
docker stop -t 180 $BuildContainer | Out-Null

if ($ExportOradata) {
    $buildDir = Join-Path $ScriptDir ".build"
    $oradataDir = Join-Path $buildDir "oradata"
    if (Test-Path $oradataDir) {
        Remove-Item -Recurse -Force $oradataDir
    }
    New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
    Write-Log "Exportuji oradata do docker/.build/oradata ..."
    docker cp "${BuildContainer}:/opt/oracle/oradata" $oradataDir
    Write-Log "Spoustim docker build -f docker/Dockerfile ..."
    docker build -f (Join-Path $ScriptDir "Dockerfile") -t $ImageTag $ScriptDir
}
else {
    Write-Log "Vytvarim image pres docker commit ..."
    docker commit $BuildContainer $ImageTag | Out-Null
}

docker rm $BuildContainer | Out-Null
Write-Log "Hotovo: $ImageTag"
Write-Log "Spusteni: docker compose -f docker-compose.prebuilt.yml up -d"
