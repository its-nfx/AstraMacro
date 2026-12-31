#Requires AutoHotkey v2.0
#SingleInstance Off
#Include ..\lib\Gdip_All.ahk
#Include ..\lib\Gdip_ImageSearch.ahk
token := Gdip_Startup()
hay := Gdip_CreateBitmap(50, 50)
needle := Gdip_CreateBitmap(10, 10)
try {
	if Gdip_LockBits(needle, 0, 0, 10, 10, &stride, &scan, &data)
		throw Error("initial lock")
	try {
		if Gdip_ImageSearch(hay, needle) != -1005
			throw Error("expected lock failure")
	} finally Gdip_UnlockBits(needle, &data)
	if Gdip_LockBits(hay, 0, 0, 50, 50, &stride, &scan, &data)
		throw Error("haystack still locked")
	Gdip_UnlockBits(hay, &data)
	FileAppend("PASS lock recovery", "*")
} catch Error as e {
	FileAppend(e.Message " line " e.Line, "*")
	ExitApp 1
} finally {
	Gdip_DisposeImage(needle)
	Gdip_DisposeImage(hay)
	Gdip_Shutdown(token)
}
