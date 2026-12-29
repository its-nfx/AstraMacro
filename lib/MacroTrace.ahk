; Local diagnostics only. Never pass user text, INI values or exception messages.
nm_Trace(event) {
	global DebugLogEnabled
	if !IsSet(DebugLogEnabled) || !DebugLogEnabled
		return
	try {
		path := A_WorkingDir "\settings\astra_trace.log"
		if FileExist(path) && FileGetSize(path) >= 262144
			FileMove(path, path ".previous", 1)
		FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "." A_MSec " " event "`n", path, "UTF-8-RAW")
	}
}

; Let the existing error handler decide how the error is handled.
nm_TraceError(err, mode) {
	try nm_Trace("error type=" Type(err) " line=" err.Line " mode=" mode)
	return 0
}
