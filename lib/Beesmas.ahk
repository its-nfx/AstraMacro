; Astra Macro — Beesmas mode and source selection (GPL-3.0-or-later).
; Keep the legacy EnableBeesmasTime key. Positive values are Unix deadlines.
nm_BeesmasMode(value, now) {
	if !IsInteger(value)
		return "Auto"
	return value = -1 ? "Off" : value = -2 ? "On" : value > now ? "Timed" : "Auto"
}

nm_BeesmasDays(text) {
	text := Trim(text)
	return RegExMatch(text, "^[1-9][0-9]?\z") && Integer(text) <= 90 ? Integer(text) : 0
}

nm_BeesmasFlag(text) {
	text := Trim(text, " `t`r`n")
	return RegExMatch(text, "^[01]\z") ? Integer(text) : -1
}

nm_BeesmasMenu(*) {
	options := Menu()
	options.Add("Auto", nm_SetBeesmasMode.Bind(0))
	options.Add("On", nm_SetBeesmasMode.Bind(-2))
	options.Add("Off", nm_SetBeesmasMode.Bind(-1))
	options.Add("Timed...", nm_BeesmasPrompt)
	mode := nm_BeesmasMode(EnableBeesmasTime, nowUnix())
	options.Check(mode = "Timed" ? "Timed..." : mode)
	options.Show()
}

nm_BeesmasPrompt(*) {
	loop {
		answer := InputBox("Enable Beesmas for 1 to 90 whole days, then return to Auto.", "Timed Beesmas", "T30")
		if answer.Result != "OK"
			return
		days := nm_BeesmasDays(answer.Value)
		if days
			return nm_SetBeesmasMode(nowUnix() + days * 86400)
		MsgBox "Enter a whole number from 1 to 90.", "Timed Beesmas", "Icon!"
	}
}

nm_SetBeesmasMode(value, *) {
	global EnableBeesmasTime
	previous := A_IsCritical
	Critical
	try {
		if !MainGui["BeesmasModeButton"].Enabled
			return
		IniWrite value, "settings\nm_config.ini", "Settings", "EnableBeesmasTime"
		EnableBeesmasTime := value
		nm_RefreshBeesmas()
	} finally Critical previous
}

nm_RefreshBeesmas() {
	; Startup calls this directly. Restore the caller's interrupt settings.
	previous := A_IsCritical
	Critical
	try nm_ApplyBeesmasMode()
	finally Critical previous
}

nm_ApplyBeesmasMode() {
	global beesmasRequest
	static serial := 0
	SetTimer nm_RefreshBeesmas, 0
	SetTimer nm_BeesmasFallback, 0
	beesmasRequest := 0
	now := nowUnix()
	mode := nm_BeesmasMode(EnableBeesmasTime, now)
	MainGui["BeesmasModeButton"].Text := mode " ..."
	if mode = "Timed"
		SetTimer nm_RefreshBeesmas, -Min(3600000, (EnableBeesmasTime - now) * 1000)
	if mode != "Auto"
		return nm_EnableBeesmas(mode != "Off")

	nm_EnableBeesmas(false, "Checking")
	beesmasRequest := ++serial
	SetTimer nm_BeesmasFallback, -8000
	try AsyncHttpRequest("GET", "https://raw.githubusercontent.com/its-nfx/AstraMacro/main/data/beesmas.txt", nm_BeesmasHandler.Bind(serial))
	catch
		nm_BeesmasFallback()
}

nm_BeesmasHandler(id, req) {
	previous := A_IsCritical
	Critical
	try nm_ProcessBeesmasReply(id, req)
	finally Critical previous
}

nm_ProcessBeesmasReply(id, req) {
	global beesmasRequest
	if id != beesmasRequest || req.readyState != 4
		return
	try {
		if req.status != 200
			return nm_BeesmasFallback()
		flag := nm_BeesmasFlag(req.responseText)
	} catch {
		return nm_BeesmasFallback()
	}
	SetTimer nm_BeesmasFallback, 0
	beesmasRequest := 0
	nm_EnableBeesmas(flag = 1, flag = -1 ? "Invalid" : "")
}

nm_BeesmasFallback() {
	global beesmasRequest
	previous := A_IsCritical
	Critical
	try {
		if !beesmasRequest
			return
		SetTimer nm_BeesmasFallback, 0
		beesmasRequest := 0
		flag := -1
		try flag := nm_BeesmasFlag(FileRead("data\beesmas.txt", "UTF-8"))
		nm_EnableBeesmas(flag = 1, flag = -1 ? "Unavailable" : flag ? "Local On" : "Local Off")
	} finally Critical previous
}

nm_EnableBeesmas(active, status := "") {
	global beesmasActive, sprinklerImages
	beesmasActive := active
	sprinklerImages := active ? ["saturator", "saturatorWS"] : ["saturator"]
	MainGui["BeesmasGroupBox"].Text := "Beesmas (" (status != "" ? status : active ? "Active" : "Inactive") ")"
	for ctrl in ["BeesmasGatherInterruptCheck","StockingsCheck","WreathCheck","FeastCheck","RBPDelevelCheck","GingerbreadCheck","SnowMachineCheck","CandlesCheck","WinterMemoryMatchCheck","SamovarCheck","LidArtCheck","GummyBeaconCheck"] {
		MainGui[ctrl].Enabled := active && MainGui["BeesmasModeButton"].Enabled
		if active
			MainGui[ctrl].Value := %ctrl%
	}
}
