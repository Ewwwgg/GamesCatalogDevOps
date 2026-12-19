[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][switch]$AcceptSqlServerEula,
    [switch]$DeployOnly,
    [switch]$PauseForScreenshots,
    [ValidatePattern('^[a-z][a-z0-9-]{0,61}[a-z0-9])
$ErrorActionPreference = 'Stop'
if (-not $AcceptSqlServerEula) { throw 'Review and accept the SQL Server Developer license first.' }
$mkProfile = $MinikubeProfile
$ns = 'gamescatalog-networking'
$root = Split-Path -Parent $PSScriptRoot

function Run([string]$Command, [string[]]$Arguments) {
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE)." }
}
function Kube([string[]]$Arguments) {
    Run 'kubectl' (@('--context', $mkProfile, '-n', $ns) + $Arguments)
}
function Screenshot([string]$Name) {
    if ($PauseForScreenshots) { [void](Read-Host "Capture Screenshots/04-kubernetes-networking/$Name and press Enter") }
}
function New-LabPassword {
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $bytes = [byte[]]::new(24)
        $rng.GetBytes($bytes)
        return ('Gm!7' + [Convert]::ToBase64String($bytes))
    }
    finally { $rng.Dispose() }
}
function Set-LabSecret([string]$Name, [string]$EncodedPassword) {
    $document = @{
        apiVersion = 'v1'; kind = 'Secret'; type = 'Opaque'
        metadata = @{ name = $Name; namespace = $ns }
        data = @{ password = $EncodedPassword }
    } | ConvertTo-Json -Compress -Depth 4
    # Input only: no credential in argv, source files, output or last-applied annotation.
    $document | & kubectl --context $mkProfile -n $ns apply --server-side --field-manager=catalog-lab-secrets -f - 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not apply Kubernetes Secret: $Name." }
}
function Rollout-Web {
    Kube @('rollout', 'restart', 'deployment/games-web')
    Kube @('rollout', 'status', 'deployment/games-web', '--timeout=240s')
}
function Convert-LabPassword([string]$Value) {
    return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Value))
}

Run 'docker' @('build', '--file', (Join-Path $root 'src/GamesCatalogWeb/Dockerfile'), '--tag', 'gamescatalog-web:local', $root)
Run 'minikube' @('start', '-p', $mkProfile, '--driver=docker', '--cpus=4', '--memory=6144', '--keep-context=true')
Run 'minikube' @('-p', $mkProfile, 'image', 'load', 'gamescatalog-web:local', '--overwrite=true')
Run 'kubectl' @('--context', $mkProfile, 'apply', '-f', (Join-Path $root 'k8s/networking/namespace.yaml'))

# Keep the original password on reruns: a SQL Server PVC already initialized with sa
# will not adopt a newly generated password simply by changing its environment.
$good = Kube @('get', 'secret', 'sqlserver-credentials', '--ignore-not-found', '-o', 'jsonpath={.data.password}')
if ([string]::IsNullOrWhiteSpace($good)) {
    $good = Convert-LabPassword (New-LabPassword)
    Set-LabSecret 'sqlserver-credentials' $good
}
Set-LabSecret 'games-web-credentials' $good
Kube @('apply', '-f', (Join-Path $root 'k8s/networking/catalog.yaml'))
Kube @('rollout', 'status', 'deployment/sqlserver', '--timeout=420s')
Rollout-Web
Kube @('get', 'deployment,pods,service,pvc')

if (-not $DeployOnly) {
    try {
        # Only the app Secret is changed. The real database login never changes.
        Set-LabSecret 'games-web-credentials' (Convert-LabPassword (New-LabPassword))
        Kube @('rollout', 'restart', 'deployment/games-web')
        $deadline = (Get-Date).AddMinutes(3)
        $observed = $null
        do {
            $pods = Kube @('get', 'pods', '-l', 'app=games-web', '-o', 'json') |
                Out-String | ConvertFrom-Json
            $running = @($pods.items | Where-Object {
                $_.status.phase -eq 'Running' -and -not $_.metadata.deletionTimestamp
            })
            foreach ($pod in $running) {
                $lines = Kube @('logs', $pod.metadata.name, '--tail=100')
                $observed = $lines | Where-Object { $_ -match 'Login failed|18456' } | Select-Object -First 1
                if ($observed) { break }
            }
            if ($observed) { break }
            Start-Sleep -Seconds 3
        } while ((Get-Date) -lt $deadline)
        if (-not $observed) { throw 'Did not observe SQL Server authentication failure within 3 minutes.' }
        Write-Host $observed
        Kube @('get', 'pods', '-o', 'wide')
        Screenshot '01-login-failed.png'
    }
    finally {
        Set-LabSecret 'games-web-credentials' $good
        Rollout-Web
        Remove-Variable good -ErrorAction SilentlyContinue
    }
}

Kube @('get', 'deployment,pods,service,pvc')
$port = 18081
$forward = Start-Process kubectl -ArgumentList @('--context', $mkProfile, '-n', $ns, 'port-forward', 'service/games-web', "${port}:8080", '--address', '127.0.0.1') -NoNewWindow -PassThru
try {
    $healthy = $null
    foreach ($attempt in 1..25) {
        if ($forward.HasExited) { throw 'kubectl port-forward exited early (check whether port 18081 is free).' }
        try { $healthy = Invoke-WebRequest -Uri "http://127.0.0.1:$port/health/ready" -UseBasicParsing -TimeoutSec 3; break }
        catch { Start-Sleep -Seconds 1 }
    }
    if ($null -eq $healthy -or $healthy.StatusCode -ne 200) { throw 'Expected HTTP 200 from /health/ready.' }
    $index = Invoke-WebRequest -Uri "http://127.0.0.1:$port/" -UseBasicParsing -TimeoutSec 5
    if ($index.StatusCode -ne 200) { throw 'Expected HTTP 200 from the MVC catalog.' }
    Write-Host "HTTP $($healthy.StatusCode): /health/ready"
    Write-Host "HTTP $($index.StatusCode): MVC catalog"
    Screenshot '02-pods-recovered.png'
    if ($PauseForScreenshots) {
        Start-Process "http://127.0.0.1:$port/"
        Screenshot '03-catalog-crud.png'
    }
}
finally {
    if (-not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
}
)][string]$MinikubeProfile = 'gamescatalog-devops'
)
$ErrorActionPreference = 'Stop'
if (-not $AcceptSqlServerEula) { throw 'Review and accept the SQL Server Developer license first.' }
$mkProfile = 'gamescatalog-devops'
$ns = 'gamescatalog-networking'
$root = Split-Path -Parent $PSScriptRoot

function Run([string]$Command, [string[]]$Arguments) {
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE)." }
}
function Kube([string[]]$Arguments) {
    Run 'kubectl' (@('--context', $mkProfile, '-n', $ns) + $Arguments)
}
function Screenshot([string]$Name) {
    if ($PauseForScreenshots) { [void](Read-Host "Capture Screenshots/04-kubernetes-networking/$Name and press Enter") }
}
function New-LabPassword {
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $bytes = [byte[]]::new(24)
        $rng.GetBytes($bytes)
        return ('Gm!7' + [Convert]::ToBase64String($bytes))
    }
    finally { $rng.Dispose() }
}
function Set-LabSecret([string]$Name, [string]$EncodedPassword) {
    $document = @{
        apiVersion = 'v1'; kind = 'Secret'; type = 'Opaque'
        metadata = @{ name = $Name; namespace = $ns }
        data = @{ password = $EncodedPassword }
    } | ConvertTo-Json -Compress -Depth 4
    # Input only: no credential in argv, source files, output or last-applied annotation.
    $document | & kubectl --context $mkProfile -n $ns apply --server-side --field-manager=catalog-lab-secrets -f - 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Could not apply Kubernetes Secret: $Name." }
}
function Rollout-Web {
    Kube @('rollout', 'restart', 'deployment/games-web')
    Kube @('rollout', 'status', 'deployment/games-web', '--timeout=240s')
}
function Convert-LabPassword([string]$Value) {
    return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Value))
}

Run 'docker' @('build', '--file', (Join-Path $root 'src/GamesCatalogWeb/Dockerfile'), '--tag', 'gamescatalog-web:local', $root)
Run 'minikube' @('start', '-p', $mkProfile, '--driver=docker', '--cpus=4', '--memory=6144', '--keep-context=true')
Run 'minikube' @('-p', $mkProfile, 'image', 'load', 'gamescatalog-web:local', '--overwrite=true')
Run 'kubectl' @('--context', $mkProfile, 'apply', '-f', (Join-Path $root 'k8s/networking/namespace.yaml'))

# Keep the original password on reruns: a SQL Server PVC already initialized with sa
# will not adopt a newly generated password simply by changing its environment.
$good = Kube @('get', 'secret', 'sqlserver-credentials', '--ignore-not-found', '-o', 'jsonpath={.data.password}')
if ([string]::IsNullOrWhiteSpace($good)) {
    $good = Convert-LabPassword (New-LabPassword)
    Set-LabSecret 'sqlserver-credentials' $good
}
Set-LabSecret 'games-web-credentials' $good
Kube @('apply', '-f', (Join-Path $root 'k8s/networking/catalog.yaml'))
Kube @('rollout', 'status', 'deployment/sqlserver', '--timeout=420s')
Rollout-Web
Kube @('get', 'deployment,pods,service,pvc')

if (-not $DeployOnly) {
    try {
        # Only the app Secret is changed. The real database login never changes.
        Set-LabSecret 'games-web-credentials' (Convert-LabPassword (New-LabPassword))
        Kube @('rollout', 'restart', 'deployment/games-web')
        $deadline = (Get-Date).AddMinutes(3)
        $observed = $null
        do {
            $pods = Kube @('get', 'pods', '-l', 'app=games-web', '-o', 'json') |
                Out-String | ConvertFrom-Json
            $running = @($pods.items | Where-Object {
                $_.status.phase -eq 'Running' -and -not $_.metadata.deletionTimestamp
            })
            foreach ($pod in $running) {
                $lines = Kube @('logs', $pod.metadata.name, '--tail=100')
                $observed = $lines | Where-Object { $_ -match 'Login failed|18456' } | Select-Object -First 1
                if ($observed) { break }
            }
            if ($observed) { break }
            Start-Sleep -Seconds 3
        } while ((Get-Date) -lt $deadline)
        if (-not $observed) { throw 'Did not observe SQL Server authentication failure within 3 minutes.' }
        Write-Host $observed
        Kube @('get', 'pods', '-o', 'wide')
        Screenshot '01-login-failed.png'
    }
    finally {
        Set-LabSecret 'games-web-credentials' $good
        Rollout-Web
        Remove-Variable good -ErrorAction SilentlyContinue
    }
}

Kube @('get', 'deployment,pods,service,pvc')
$port = 18081
$forward = Start-Process kubectl -ArgumentList @('--context', $mkProfile, '-n', $ns, 'port-forward', 'service/games-web', "${port}:8080", '--address', '127.0.0.1') -NoNewWindow -PassThru
try {
    $healthy = $null
    foreach ($attempt in 1..25) {
        if ($forward.HasExited) { throw 'kubectl port-forward exited early (check whether port 18081 is free).' }
        try { $healthy = Invoke-WebRequest -Uri "http://127.0.0.1:$port/health/ready" -UseBasicParsing -TimeoutSec 3; break }
        catch { Start-Sleep -Seconds 1 }
    }
    if ($null -eq $healthy -or $healthy.StatusCode -ne 200) { throw 'Expected HTTP 200 from /health/ready.' }
    $index = Invoke-WebRequest -Uri "http://127.0.0.1:$port/" -UseBasicParsing -TimeoutSec 5
    if ($index.StatusCode -ne 200) { throw 'Expected HTTP 200 from the MVC catalog.' }
    Write-Host "HTTP $($healthy.StatusCode): /health/ready"
    Write-Host "HTTP $($index.StatusCode): MVC catalog"
    Screenshot '02-pods-recovered.png'
    if ($PauseForScreenshots) {
        Start-Process "http://127.0.0.1:$port/"
        Screenshot '03-catalog-crud.png'
    }
}
finally {
    if (-not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
}
