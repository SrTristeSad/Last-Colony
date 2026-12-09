# SPDX-License-Identifier: GPL-3.0-or-later
param(
    [Parameter(Mandatory=$true)][string]$BuildDir,
    [Parameter(Mandatory=$true)][string]$DataDir,
    [Parameter(Mandatory=$true)][string]$VcpkgRoot,
    [Parameter(Mandatory=$true)][string]$OutputDir
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$build = (Resolve-Path $BuildDir).Path
$data = (Resolve-Path $DataDir).Path
$deps = (Resolve-Path "$VcpkgRoot/installed/x64-windows").Path
if (Test-Path $OutputDir) { throw 'Output directory must not already exist' }
$out = (New-Item -ItemType Directory $OutputDir).FullName
$engine = (New-Item -ItemType Directory "$out/engine").FullName
foreach ($name in @('openmw.exe','defaults.bin','gamecontrollerdb.txt','resources')) {
    Copy-Item -LiteralPath "$build/$name" -Destination $engine -Recurse
}
Copy-Item "$root/engine/openmw/files/openmw.cfg.local" "$engine/openmw.cfg"
Get-ChildItem "$deps/bin" -File -Filter '*.dll' | Copy-Item -Destination $engine
Get-ChildItem $build -File -Filter '*.dll' | Copy-Item -Destination $engine -Force
Copy-Item "$deps/bin/Release/MyGUIEngine.dll" $engine -Force
Copy-Item "$deps/bin/osgPlugins-3.6.5" $engine -Recurse
# Bundle the app-local Visual C++ runtime if present on the build runner.
if ($env:VCToolsRedistDir) {
    $crt = Get-ChildItem "$env:VCToolsRedistDir/x64" -Directory -Filter 'Microsoft.VC*.CRT' |
        Select-Object -First 1
    if ($crt) { Get-ChildItem $crt.FullName -File -Filter '*.dll' | Copy-Item -Destination $engine -Force }
}
Copy-Item $data "$out/data" -Recurse
Copy-Item "$root/tools/Play-Last-Colony.bat" "$out/Jogar-Last-Colony.bat"
Copy-Item "$root/engine/openmw/LICENSE" "$out/OpenMW-LICENSE.txt"
Copy-Item "$root/engine/openmw/AUTHORS.md" "$out/OpenMW-AUTHORS.md"
if (Test-Path "$deps/share") {
    $licenses = New-Item -ItemType Directory "$out/dependency-licenses"
    Get-ChildItem "$deps/share" -Directory | ForEach-Object {
        if (Test-Path "$($_.FullName)/copyright") {
            Copy-Item "$($_.FullName)/copyright" "$($licenses.FullName)/$($_.Name).txt"
        }
    }
}
$required = @('engine/openmw.exe','engine/defaults.bin','engine/openmw.cfg',
    'engine/resources/vfs-mw','data/lastcolony-startup.omwgame',
    'data/lastcolony.omwscripts','data/lastcolony-traffic.lcr','Jogar-Last-Colony.bat')
foreach ($path in $required) {
    if (!(Test-Path "$out/$path")) { throw "Missing portable file: $path" }
}
if (!(Get-ChildItem "$engine/osgPlugins-3.6.5" -Filter '*dae*.dll')) {
    throw 'Missing COLLADA runtime plugin'
}
@"
LAST COLONY - experimental Windows x64 preview
Extract the entire ZIP, then double-click Jogar-Last-Colony.bat.
No Morrowind content or Python installation is needed.
This diagnostic starts a new game in the synthetic neighborhood.
Local profile and engine logs: profile/
Audio is disabled, matching the existing diagnostic launcher.
Engine source: https://github.com/SrTristeSad/Last-Colony
Commit: $env:GITHUB_SHA
Packaging checks do not establish graphical compatibility on Windows.
"@ | Set-Content "$out/LEIA-ME.txt" -Encoding UTF8
