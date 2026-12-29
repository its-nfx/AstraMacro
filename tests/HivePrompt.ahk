#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn VarUnset, StdOut
#Include ..\lib\Gdip_All.ahk
#Include ..\lib\Gdip_ImageSearch.ahk

OnError((err, *) => (FileAppend(err.Message " at " err.Line "`n", "*"), ExitApp(1)))
token := Gdip_Startup()
bitmaps := Map()
#Include ..\nm_image_assets\reset\hive_prompt.ahk

CheckHiveFrame(color, showText, expected) {
	frame := Gdip_CreateBitmap(350, 60)
	graphics := Gdip_GraphicsFromImage(frame)
	Gdip_GraphicsClear(graphics, color)
	if showText
		Gdip_DrawImage(graphics, bitmaps["hive_collect_current"], 48, 33, 74, 18, 0, 0, 74, 18)
	Gdip_DeleteGraphics(graphics)
	; Fill gaps with the actual background, independent of the mask.
	for x in [9, 19, 28, 34, 41, 48, 57, 61]
		Gdip_SetPixel(frame, 48 + x, 45, color)
	found := HasHiveCollectPrompt(frame)
	Gdip_DisposeImage(frame)
	if found != expected
		throw Error("Unexpected hive match on " color)
}

CheckHiveFrame(0xff506cca, true, true)
CheckHiveFrame(0xff588fff, true, true)
CheckHiveFrame(0xff506cca, false, false)
CheckHiveFrame(0xffffffff, false, false)
CheckHiveFrame(0xff111111, true, false)
Gdip_DisposeImage(bitmaps["hive_collect_current"])
Gdip_Shutdown(token)
FileAppend("PASS hive prompt and background checks`n", "*")
ExitApp 0
