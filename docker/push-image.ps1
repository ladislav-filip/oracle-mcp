# Otaguje a pushne oracle-mcp/eshop-xe na Docker Hub.
param(
    [string]$DockerHubUser = "",
    [string]$LocalImage = "oracle-mcp/eshop-xe:21.3.0",
    [string]$RemoteName = "oracle-xe-mcp",
    [string]$Tag = "21.3.0",
    [switch]$AlsoLatest
)

$ErrorActionPreference = "Stop"

$ScriptDir = $PSScriptRoot
$ProjectRoot = Resolve-Path (Join-Path $ScriptDir "..")
Set-Location $ProjectRoot

function Get-EnvValue {
    param([string]$Key, [string]$Default = "")
    $envFile = Join-Path $ProjectRoot ".env"
    if (Test-Path $envFile) {
        $line = Get-Content $envFile | Where-Object { $_ -match "^$([regex]::Escape($Key))=" } | Select-Object -Last 1
        if ($line) {
            return ($line -split "=", 2)[1]
        }
    }
    return $Default
}

if ([string]::IsNullOrWhiteSpace($DockerHubUser)) {
    $DockerHubUser = Get-EnvValue "DOCKERHUB_USER"
}

if ([string]::IsNullOrWhiteSpace($DockerHubUser)) {
    throw "Zadejte Docker Hub uzivatele: -DockerHubUser <user> nebo DOCKERHUB_USER v .env"
}

$remoteImage = "${DockerHubUser}/${RemoteName}:${Tag}"

Write-Host "[push-image] Kontroluji lokalni image $LocalImage ..."
docker image inspect $LocalImage *>$null

Write-Host "[push-image] Tag: $remoteImage"
docker tag $LocalImage $remoteImage

if ($AlsoLatest) {
    $latestImage = "${DockerHubUser}/${RemoteName}:latest"
    Write-Host "[push-image] Tag: $latestImage"
    docker tag $LocalImage $latestImage
}

Write-Host "[push-image] Push $remoteImage (muze trvat dlouho, ~19 GB) ..."
docker push $remoteImage

if ($AlsoLatest) {
    Write-Host "[push-image] Push ${DockerHubUser}/${RemoteName}:latest ..."
    docker push "${DockerHubUser}/${RemoteName}:latest"
}

Write-Host "[push-image] Hotovo."
Write-Host "Repozitar: https://hub.docker.com/r/${DockerHubUser}/${RemoteName}"
Write-Host "Pull: docker pull $remoteImage"
Write-Host "README na Hub: rucne z docker/hub-README.md (Repository -> Edit)"
