# Builds the small Godot web engine used by tools/build_prod.py.
# Needs D:\Godot\godot-web-template with: godot (4.6.3-stable source), emsdk (Emscripten 4.0.11), venv (Python 3.12 + SCons).
param([string]$Root = "D:\Godot\godot-web-template", [string]$Extra = "", [int]$Jobs = 8)
$ErrorActionPreference = "Stop"

$env:EM_CONFIG = "$Root\em_config"
$env:EMSDK_PYTHON = "$Root\venv\Scripts\python.exe"
$env:PYTHONDONTWRITEBYTECODE = "1"
$env:PATH = "$Root\venv\Scripts;$Root\emsdk\upstream\install\emscripten;$Root\emsdk\upstream\install\bin;" + $env:PATH
(Get-Process -Id $PID).PriorityClass = "BelowNormal"

Copy-Item "$PSScriptRoot\custom.py", "$PSScriptRoot\game.gdbuild" "$Root\godot" -Force

# SubViewportContainer is dropped together with the advanced GUI, but it is needed to show 3D inside a 2D scene.
$types = "$Root\godot\scene\register_scene_types.cpp"
$line = "`tGDREGISTER_CLASS(SubViewportContainer);"
$guard = "#ifndef ADVANCED_GUI_DISABLED"
$text = [IO.File]::ReadAllText($types)
if ($text.IndexOf($line) -gt $text.IndexOf("$guard")) {
	$text = $text.Remove($text.IndexOf($line), $line.Length)
	$at = $text.IndexOf($guard)
	[IO.File]::WriteAllText($types, $text.Insert($at, "$line`n"))
}

$ErrorActionPreference = "Continue"
Set-Location "$Root\godot"
$arguments = @("platform=web", "target=template_release", "optimize=size", "production=yes", "threads=no", "build_profile=game.gdbuild", "-j$Jobs")
$arguments += $Extra -split " " | Where-Object { $_ }
& scons @arguments
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item "bin\godot.web.template_release.wasm32.nothreads.zip" "$Root\web_release.zip" -Force
