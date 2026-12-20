# Gera o jogo, instala no Quest, abre em painel e mostra o desempenho (Ctrl+C para parar).
# Use -SkipBuild para só reinstalar o último build.
param([switch]$SkipBuild)
$godot = if ($env:GODOT) { $env:GODOT } else { "C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" }
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$apk = "$PSScriptRoot\build\tdvr.apk"
if (-not $SkipBuild) {
    New-Item -ItemType Directory -Force "$PSScriptRoot\build" | Out-Null
    & $godot --headless --path $PSScriptRoot --export-debug Quest $apk | Out-Host
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
& $adb install -r $apk
if ($LASTEXITCODE -ne 0) { exit 1 }
& $adb logcat -c
& $adb shell am start -n com.tdvr.game/org.godotengine.openxr.vendors.GodotPanelAppLauncher
& $adb logcat -v time godot:V AndroidRuntime:E '*:S' | Tee-Object -FilePath "$PSScriptRoot\build\quest.log"
