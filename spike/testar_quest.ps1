# Instala o teste no Quest, abre em painel e grava o log SPIKE em build/quest.log (Ctrl+C para parar).
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r "$PSScriptRoot\build\spike.apk"
if ($LASTEXITCODE -ne 0) { exit 1 }
& $adb logcat -c
& $adb shell am start -n com.tdvr.spike/org.godotengine.openxr.vendors.GodotPanelAppLauncher
& $adb logcat -v time godot:V AndroidRuntime:E '*:S' | Tee-Object -FilePath "$PSScriptRoot\build\quest.log"
