param(
    [ValidateSet('menu', 'music', 'classic', 'test')]
    [string]$Mode = 'menu',
    [string]$Godot = 'godot'
)

$ErrorActionPreference = 'Stop'
$engine = Get-Command -Name $Godot -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $engine) {
    throw 'Godot was not found. Pass -Godot with the full path to your Godot 4.7 executable.'
}

$launchArgs = @('--path', $PSScriptRoot)
switch ($Mode) {
    'music'   { $launchArgs += 'res://prototype/loop.tscn' }
    'classic' { $launchArgs += 'res://screen/map1.tscn' }
    'test'    { $launchArgs += '--headless', '--script', 'res://prototype/tests/flow.gd' }
}
& $engine.Source @launchArgs | Out-Host
exit $LASTEXITCODE
