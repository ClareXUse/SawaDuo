$ErrorActionPreference='Stop'
$ad="$env:LOCALAPPDATA/Packages/OpenAI.Codex_2p2nqsd0c76g0/LocalCache/Local/Android/Sdk"
$g="$PWD/tools/Godot_v4.6.1-stable_mono_win64_console.exe"
$bt="$ad/build-tools/35.0.0"
python release_checks.py
if ($LASTEXITCODE) { throw "Release script check failed" }
& $g --headless --path game --export-release Android ../tools/raw.apk *> android.log
if ($LASTEXITCODE) { throw "Android export" }
& "$bt/apksigner.bat" sign --ks private/sawa.p12 --ks-key-alias sawa --ks-pass file:private/sign.pwd --out staging/SawaDuo.apk tools/raw.apk
if ($LASTEXITCODE) {throw "sign"}
& "$bt/apksigner.bat" verify --verbose staging/SawaDuo.apk|Select-Object -First 5
& $g --headless --path game --export-release Windows ../staging/SawaDuo.exe *> win.log
if ($LASTEXITCODE) { throw "Windows export" }
Get-ChildItem Build|Select-Object Name,Length


