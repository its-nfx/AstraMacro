#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn VarUnset, StdOut
#Include ..\lib\Gdip_All.ahk
#Include ..\lib\Gdip_ImageSearch.ahk
#Include ..\lib\Roblox.ahk

; In-memory frames only. No game window, keyboard input or user settings.
OnError((err, *) => (FileAppend(err.Message " at " err.Line "`n", "*"), ExitApp(1)))
token := Gdip_Startup()
bitmaps := Map()
#Include ..\nm_image_assets\offset\bitmaps.ahk

CheckFrame(label, background, currentY := -1, legacyY := -1, expected := "") {
	frame := Gdip_CreateBitmap(60, 100)
	graphics := Gdip_GraphicsFromImage(frame)
	Gdip_GraphicsClear(graphics, background)
	if currentY >= 0
		Gdip_DrawImage(graphics, bitmaps["toppollen_current"], 9, currentY, 41, 10, 0, 0, 41, 10)
	if legacyY >= 0
		Gdip_DrawImage(graphics, bitmaps["toppollen"], 9, legacyY, 41, 10, 0, 0, 41, 10)
	Gdip_DeleteGraphics(graphics)
	found := FindPollenOffset(frame, &offset)
	Gdip_DisposeImage(frame)
	if (IsInteger(expected) ? (!found || offset != expected) : found)
		throw Error("FAIL " label)
	FileAppend("PASS " label "`n", "*")
}

CheckFrame("current", 0xffffffff, 36, -1, 22)
CheckFrame("legacy fallback", 0xffffffff, -1, 36, 22)
CheckFrame("current wins even below legacy", 0xffffffff, 36, 14, 22)
CheckFrame("zero offset", 0xffffffff, 14, -1, 0)
CheckFrame("no panel", 0xffffffff)
CheckFrame("solid dark", 0xff121517)
CheckFrame("dark scene", 0xff444444, 36, 14)
if (GetYOffset(0, &failed) != 0 || !failed)
	throw Error("FAIL missing window")
for bitmapName, bitmapPtr in bitmaps
	Gdip_DisposeImage(bitmapPtr)
Gdip_Shutdown(token)
ExitApp 0
