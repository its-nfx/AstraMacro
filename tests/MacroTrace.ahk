#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
#Include ..\lib\MacroTrace.ahk

; Never read or write the user's settings directory.
originalDir := A_WorkingDir
testDir := A_Temp "\AstraTrace-" DllCall("GetCurrentProcessId", "UInt") "-" A_TickCount
logFile := "settings\astra_trace.log"
if FileExist(testDir)
	ExitApp 1
try {
	DirCreate(testDir)
	SetWorkingDir(testDir)
	DebugLogEnabled := 1
	nm_Trace("missing directory")
	DirCreate("settings")
	DebugLogEnabled := 0
	nm_Trace("disabled")
	if FileExist(logFile)
		throw Error("Logging must respect the debug setting")
	DebugLogEnabled := 1
	nm_Trace("stop entered source=hotkey")
	if nm_TraceError(Error("private text"), "Return") != 0
		throw Error("Trace must leave error handling unchanged")
	contents := FileRead(logFile)
	if !InStr(contents, "source=hotkey") || !InStr(contents, "error type=Error line=") || InStr(contents, "private text")
		throw Error("Unexpected trace contents")
	FileAppend(Buffer(262144, 32), logFile)
	nm_Trace("new session")
	if !FileExist(logFile ".previous") || !InStr(FileRead(logFile), "new session") || FileGetSize(logFile) >= 262144
		throw Error("Rotation failed")
	FileAppend("PASS trace, disabled logging, write failure, error privacy and rotation`n", "*")
} catch as err {
	FileAppend("FAIL " err.Message " line " err.Line "`n", "*")
	ExitApp 1
} finally {
	SetWorkingDir(originalDir)
	if DirExist(testDir)
		DirDelete(testDir, 1)
}
