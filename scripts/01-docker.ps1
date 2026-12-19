param()
$ErrorActionPreference = 'Stop'
function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw 'Docker command failed.' }
}
function Get-JsonWithRetry([string]$Url) {
    $last = $null
    for ($i = 0; $i -lt 30; $i++) {
        try { return Invoke-RestMethod -Uri $Url -TimeoutSec 3 }
        catch { $last = $_; Start-Sleep -Seconds 1 }
    }
    throw $last
}
Push-Location (Join-Path $PSScriptRoot '..')
try {
    Invoke-Docker info --format '{{.ServerVersion}}'
    foreach ($version in @('v1', 'v2')) {
        Invoke-Docker build --build-arg "APP_VERSION=$version" -t "gamescatalog-api:$version" .
    }
    $existing = @(Invoke-Docker ps -aq --filter 'label=edu.itstep.gamescatalog.stage=01')
    if ($existing.Count) { Invoke-Docker rm -f @existing }
    Invoke-Docker run -d --name gamescatalogdevops-v1 --label 'edu.itstep.gamescatalog.stage=01' -p '127.0.0.1:8080:8080' gamescatalog-api:v1
    Invoke-Docker run -d --name gamescatalogdevops-v2 --label 'edu.itstep.gamescatalog.stage=01' -p '127.0.0.1:8081:8080' gamescatalog-api:v2
    $v1 = Get-JsonWithRetry 'http://localhost:8080/api/info'
    $v2 = Get-JsonWithRetry 'http://localhost:8081/api/info'
    if ($v1.version -ne 'v1' -or $v2.version -ne 'v2' -or
        @($v1.games).Count -eq 0 -or @($v2.games).Count -eq 0 -or
        @($v1.games.title | Where-Object { $_ -in $v2.games.title }).Count -ne 0) {
        throw 'Expected two distinct catalogs (v1 and v2).'
    }
    Invoke-Docker ps --filter 'label=edu.itstep.gamescatalog.stage=01'
    $v1 | ConvertTo-Json -Depth 4
    $v2 | ConvertTo-Json -Depth 4
    Write-Host 'Окремі версії доступні одночасно на портах 8080 і 8081.'
}
finally { Pop-Location }
