#Requires AutoHotkey v2.0
#SingleInstance Off
; Test process only. No game, settings or keyboard access.
if A_Args.Length != 2 || !RegExMatch(A_Args[1], "^[a-f0-9]{32}$")
    ExitApp 2

id := A_Args[1]
mode := A_Args[2]
SetTimer () => ExitApp(9), -60000
h := DllCall("CreateFileW", "Str", "\\.\pipe\astra-" id, "UInt", 0xC0000000,
    "UInt", 0, "Ptr", 0, "UInt", 3, "UInt", 0, "Ptr", 0, "Ptr")
if h = -1
    ExitApp 3

try {
    pipe := FileOpen(h, "h", "UTF-8-RAW")
    if mode = "silent"
        Sleep 30000
    if mode = "stale"
        SendFrame(pipe, "00000000000000000000000000000000", "started")
    SendFrame(pipe, id, "ready")
    Expect(pipe, id, "start")
    SendFrame(pipe, id, "started")
    if mode = "crash" {
        Sleep 200
        ExitApp 4
    }
    Expect(pipe, id, "stop")
    if mode = "hang"
        Sleep 30000
    SendFrame(pipe, id, "stopped")
} catch {
    ExitApp 5
}
ExitApp 0

Frame(id, action) {
    return '{"v":1,"id":"' id '","action":"' action '"}'
}

SendFrame(pipe, id, action) {
    data := Frame(id, action) Chr(10)
    bytes := Buffer(StrLen(data) + 1)
    StrPut(data, bytes, "UTF-8")
    pipe.RawWrite(bytes, bytes.Size - 1)
}

Expect(pipe, id, action) {
    expected := Frame(id, action) Chr(10)
    b := Buffer(1)
    loop parse expected {
        if pipe.RawRead(b, 1) != 1 || NumGet(b, 0, "UChar") != Ord(A_LoopField)
            throw Error("Unexpected command")
    }
}
