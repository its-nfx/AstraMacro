#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
#Include ..\lib\SafeImageSearch.ahk

SetWorkingDir(A_ScriptDir "\..")
events := []
calls := 0
nm_Trace(event) {
	global events
	events.Push(event)
}
simulate(mode, &x, &y, left, top, right, bottom, spec) {
	global calls
	calls++
	if (mode = "fail" || (mode = "retry" && calls = 1))
		throw OSError(5, , "sensitive")
	if (mode = "miss")
		return 0
	x := left+4
	y := top+6
	return right = 300 && bottom = 400 && spec = "*30 *TransWhite " A_WorkingDir "\nm_image_assets\mantis.png"
}
checkAsset(mode, name := "mantis.png") {
	global calls
	calls := 0
	return nm_SearchAsset(name, "*30 *TransWhite", 110, 220, 300, 400, 100, 200, simulate.Bind(mode))
}
try {
	for mode in ["hit", "retry"] {
		res := checkAsset(mode)
		if (res[1] != 0 || res[2] != 14 || res[3] != 26 || calls != (mode = "hit" ? 1 : 2))
			throw Error("match or retry")
	}
	if (checkAsset("miss")[1] != 1 || calls != 1 || events.Length)
		throw Error("ordinary miss")
	for name in ["mantis.png", "mondobuff.png", "questbargap.png"] {
		res := checkAsset("fail", name)
		if (calls != 2 || res[1] != 3 || res[2] || res[3] || events[-1] != "image_search asset=" name " present=1 type=OSError code=5")
			throw Error("persistent error " name)
	}
	; Real ImageSearch with a missing file, no game or keyboard input.
	res := nm_SearchAsset("missing-test.png", "*5", 0, 0, 10, 10, 0, 0)
	if (res[1] != 3 || !InStr(events[-1], "missing-test.png present=0"))
		throw Error("missing asset")
	if (checkAsset("hit")[1] != 0)
		throw Error("recovery")
	FileAppend("PASS SafeImageSearch", "*")
} catch Error as testError {
	FileAppend("FAIL " testError.Message " line " testError.Line, "*")
	ExitApp 1
}
