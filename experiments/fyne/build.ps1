$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Force bin | Out-Null
    Copy-Item ../../submacros/AutoHotkey32.exe, ../../tests/Probe.ahk -Destination bin
    Copy-Item ../../src/Astra.Desktop/Assets/Geist/* -Destination bin
    go build -trimpath -ldflags '-s -w -H=windowsgui' -o bin/Astra.Fyne.exe .
    if ($LASTEXITCODE) { throw 'Fyne build failed' }
} finally {
    Pop-Location
}
