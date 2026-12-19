param(
    [ValidateNotNullOrEmpty()][string]$StudentName = 'Гість Docker',
    [ValidatePattern('^[a-z0-9][a-z0-9_-]{1,29}$')][string]$DockerHubUser,
    [switch]$PublishV2
)
$ErrorActionPreference = 'Stop'
function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw 'Docker command failed.' }
}
if ($PublishV2 -and -not $DockerHubUser) { throw '-PublishV2 requires -DockerHubUser.' }
Push-Location (Join-Path $PSScriptRoot '..')
try {
    Invoke-Docker build --build-arg 'APP_VERSION=v2' -t gamescatalog-api:v2 .
    $old = @(Invoke-Docker ps -aq --filter 'label=edu.itstep.gamescatalog.stage=02')
    if ($old.Count) { Invoke-Docker rm -f @old }
    Invoke-Docker run -d --name gamescatalogdevops-env --label 'edu.itstep.gamescatalog.stage=02' -p '127.0.0.1:8082:8080' -e "STUDENT_NAME=$StudentName" gamescatalog-api:v2
    $info = $null
    for ($i = 0; $i -lt 30; $i++) {
        try { $info = Invoke-RestMethod 'http://localhost:8082/api/info' -TimeoutSec 3; break }
        catch { Start-Sleep -Seconds 1 }
    }
    if ($null -eq $info -or $info.version -cne 'v2' -or $info.studentName -cne $StudentName.Trim()) {
        throw 'Expected v2 with the user-provided STUDENT_NAME.'
    }
    $info | ConvertTo-Json -Depth 4
    if ($PublishV2) {
        $image = "docker.io/$DockerHubUser/gamescatalog-api:v2"
        Invoke-Docker tag gamescatalog-api:v2 $image
        Invoke-Docker push $image
        Invoke-Docker manifest inspect $image
        Write-Host "https://hub.docker.com/r/$DockerHubUser/gamescatalog-api/tags"
    }
}
finally { Pop-Location }
