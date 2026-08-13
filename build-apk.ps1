# Compila o APK de release do ComaBEM.
#
# Nesta máquina, sockets Unix (usados internamente pelo Java/Gradle) falham
# dentro da pasta %TEMP% padrão — por isso o build redireciona a Temp do
# processo para ~\.jtmp antes de compilar. Sem isso o Gradle morre com
# "java.io.IOException: Unable to establish loopback connection".

$jtmp = Join-Path $HOME '.jtmp'
New-Item -ItemType Directory -Force $jtmp | Out-Null
$env:TEMP = $jtmp
$env:TMP = $jtmp

Set-Location $PSScriptRoot
flutter build apk --release

if ($LASTEXITCODE -eq 0) {
    $apk = Join-Path $PSScriptRoot 'build\app\outputs\flutter-apk\app-release.apk'
    $size = [math]::Round((Get-Item $apk).Length / 1MB, 1)
    Write-Host "`nAPK pronto ($size MB): $apk" -ForegroundColor Green
}
