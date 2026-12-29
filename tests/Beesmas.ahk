#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
#Include ..\lib\Beesmas.ahk
; Isolated checks: no GUI, HTTP requests, or user INI writes.
nowUnix() => 1000
AsyncHttpRequest(method, url, callback) {
	global pending
	Check(method = "GET" && url = "https://raw.githubusercontent.com/its-nfx/AstraMacro/main/data/beesmas.txt", "Astra endpoint")
	pending := callback
}
Check(ok, label) {
	if !ok {
		FileAppend("FAIL: " label "`n", "*")
		ExitApp 1
	}
}
try {
	for v in ["", "abc", "0", "0.1", "89.9", "91", "-1", "1e1"]
		Check(nm_BeesmasDays(v) = 0, "reject days " v)
	for v in ["1", " 45 ", "90"]
		Check(nm_BeesmasDays(v) = Integer(Trim(v)), "accept days " v)
	for v in ["", "false", "2", "01", "garbage", "1`n0"]
		Check(nm_BeesmasFlag(v) = -1, "reject flag " v)
	MainGui := Map("BeesmasModeButton", {Enabled:true}, "BeesmasGroupBox", {})
	BeesmasGatherInterruptCheck := StockingsCheck := WreathCheck := FeastCheck := RBPDelevelCheck := GingerbreadCheck := SnowMachineCheck := CandlesCheck := WinterMemoryMatchCheck := SamovarCheck := LidArtCheck := GummyBeaconCheck := 1
	for name in ["BeesmasGatherInterruptCheck","StockingsCheck","WreathCheck","FeastCheck","RBPDelevelCheck","GingerbreadCheck","SnowMachineCheck","CandlesCheck","WinterMemoryMatchCheck","SamovarCheck","LidArtCheck","GummyBeaconCheck"] {
		MainGui[name] := {}
	}
	pending := 0
	for v in [1001, -2, -1] {
		beforeRefresh := A_IsCritical
		EnableBeesmasTime := v
		nm_RefreshBeesmas()
		Check(A_IsCritical = beforeRefresh, "interrupt settings")
		Check(!pending && beesmasActive = (v != -1), "manual priority")
	}
	EnableBeesmasTime := 1000
	nm_RefreshBeesmas()
	Check(IsObject(pending), "expired deadline triggers Auto")
	old := pending
	EnableBeesmasTime := -1
	nm_RefreshBeesmas()
	old.Call({readyState:4, status:200, responseText:"1"})
	Check(A_IsCritical = beforeRefresh, "late reply must not block Stop")
	Check(!beesmasActive && !MainGui["StockingsCheck"].Enabled, "late reply after Off")
	EnableBeesmasTime := 0
	for v in ["1`r`n","1","0","false",""] {
		nm_RefreshBeesmas()
		pending.Call({readyState:2})
		Check(A_IsCritical = beforeRefresh, "partial reply must not block Stop")
		pending.Call({readyState:4, status:200, responseText:v})
		Check(A_IsCritical = beforeRefresh, "completed reply must not block Stop")
		Check(beesmasActive = (Trim(v, "`r`n") = "1"), "response " v)
		Check(sprinklerImages.Length = 1 + beesmasActive, "sprinkler count")
	}
	SetWorkingDir A_ScriptDir "\.."
	localFlag := nm_BeesmasFlag(FileRead("data\beesmas.txt", "UTF-8"))
	Check(localFlag >= 0, "bundled flag")
	nm_RefreshBeesmas()
	pending.Call({readyState:4, status:503})
	Check(A_IsCritical = beforeRefresh, "HTTP error must not block Stop")
	Check(beesmasActive = localFlag, "HTTP fallback")
	nm_RefreshBeesmas()
	nm_BeesmasFallback()
	Check(A_IsCritical = beforeRefresh, "timeout must not block Stop")
	pending.Call({readyState:4, status:200, responseText:String(1-localFlag)})
	Check(beesmasActive = localFlag, "timeout and late response")
	MainGui["BeesmasModeButton"].Enabled := false
	Critical 7
	nm_SetBeesmasMode(-1)
	nm_BeesmasFallback()
	old.Call({readyState:4})
	Check(A_IsCritical = 7, "preserve caller critical interval")
	Critical "Off"
	nm_EnableBeesmas(true)
	Check(!MainGui["StockingsCheck"].Enabled && MainGui["StockingsCheck"].Value, "locked GUI")
	FileAppend("Beesmas checks passed`n", "*")
} catch Error as err {
	FileAppend(err.Message " at " err.Line "`n" err.Stack, "*")
	ExitApp 1
}
ExitApp 0
