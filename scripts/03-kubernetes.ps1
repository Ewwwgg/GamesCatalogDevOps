[CmdletBinding()]
param([switch]$PauseForScreenshots)

$ErrorActionPreference = 'Stop'
$mkProfile = 'gamescatalog-devops'
$ns = 'gamescatalog-scaling'
$root = Split-Path -Parent $PSScriptRoot
$manifest = Join-Path $root 'k8s/scaling/simpleapi.yaml'
function Run([string]$Command, [string[]]$Arguments) {
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE)." }
}
function Kube([string[]]$Arguments) {
    Run 'kubectl' (@('--context', $mkProfile, '-n', $ns) + $Arguments)
}
function Screenshot([string]$Name) {
    if ($PauseForScreenshots) { [void](Read-Host "Capture Screenshots/03-kubernetes/$Name and press Enter") }
}
function Wait-Pods([int]$Count) {
    $deadline = (Get-Date).AddMinutes(4)
    do {
        $result = Kube @('get', 'pods', '-l', 'app=simpleapi', '-o', 'json') | Out-String | ConvertFrom-Json
        $all = @($result.items | Where-Object { $null -ne $_ })
        $ready = @($all | Where-Object {
            $_.status.phase -eq 'Running' -and -not $_.metadata.deletionTimestamp -and
            @($_.status.conditions | Where-Object { $_.type -eq 'Ready' -and $_.status -eq 'True' }).Count -gt 0
        })
        if ($all.Count -eq $Count -and $ready.Count -eq $Count) { return }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)
    Kube @('get', 'pods', '-l', 'app=simpleapi', '-o', 'wide')
    throw "Expected exactly $Count running/ready pods."
}

# Use an isolated Minikube profile. No operations target any other cluster.
Run 'docker' @('image', 'inspect', 'gamescatalog-api:v2', '--format', '{{.Id}}')
Run 'minikube' @('start', '-p', $mkProfile, '--driver=docker', '--cpus=4', '--memory=6144', '--keep-context=true')
Run 'minikube' @('-p', $mkProfile, 'image', 'load', 'gamescatalog-api:v2', '--overwrite=true')
Run 'kubectl' @('--context', $mkProfile, 'apply', '-f', $manifest)
Kube @('rollout', 'restart', 'deployment/simpleapi')
Kube @('rollout', 'status', 'deployment/simpleapi', '--timeout=180s')
Wait-Pods 1

# Forward only localhost. The smoke test uses the actual Service.
$port = 18080
$forward = Start-Process kubectl -ArgumentList @('--context', $mkProfile, '-n', $ns, 'port-forward', 'service/simpleapi', "${port}:8080", '--address', '127.0.0.1') -NoNewWindow -PassThru
try {
    $health = $null
    foreach ($attempt in 1..25) {
        if ($forward.HasExited) { throw 'kubectl port-forward exited early (check whether port 18080 is free).' }
        try { $health = Invoke-WebRequest -Uri "http://127.0.0.1:$port/healthz" -UseBasicParsing -TimeoutSec 2; break }
        catch { Start-Sleep -Seconds 1 }
    }
    if ($null -eq $health -or $health.StatusCode -ne 200) { throw 'Expected HTTP 200 from /healthz.' }
    Write-Host "HTTP $($health.StatusCode): /healthz"
    Invoke-RestMethod -Uri "http://127.0.0.1:$port/api/games" -TimeoutSec 5 | ConvertTo-Json -Depth 6
    Kube @('get', 'deployment,service,pods')
    Screenshot '01-api-running.png'
}
finally {
    if (-not $forward.HasExited) { Stop-Process -Id $forward.Id -ErrorAction SilentlyContinue }
}

Kube @('scale', 'deployment/simpleapi', '--replicas=10')
Wait-Pods 10
Kube @('get', 'deployment/simpleapi')
Kube @('get', 'pods', '-l', 'app=simpleapi', '-o', 'wide')
Screenshot '02-ten-running.png'

Kube @('scale', 'deployment/simpleapi', '--replicas=0')
Wait-Pods 0
Kube @('get', 'deployment/simpleapi')
Kube @('get', 'pods', '-l', 'app=simpleapi')
Screenshot '03-zero-pods.png'
