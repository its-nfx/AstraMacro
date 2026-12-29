#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn VarUnset, StdOut
#Include ..\lib\Gdip_All.ahk
#Include ..\lib\Gdip_ImageSearch.ahk

OnError((err, *) => (FileAppend(err.Message " at " err.Line "`n", "*"), ExitApp(1)))
token := Gdip_Startup()
bitmaps := Map()
#Include ..\nm_image_assets\convert\bitmaps.ahk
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
CheckMakeFrame(key, left, expected) {
	frame := Gdip_CreateBitmap(600, 150)
	graphics := Gdip_GraphicsFromImage(frame)
	Gdip_GraphicsClear(graphics, 0xff558ad2)
	if key != "" {
		needle := bitmaps[key]
		Gdip_GetImageDimensions(needle, &w, &h)
		Gdip_DrawImage(graphics, needle, left, 15, w, h, 0, 0, w, h)
	}
	Gdip_DeleteGraphics(graphics)
	found := HasMakeHoneyPrompt(frame, 400, 120)
	Gdip_DisposeImage(frame)
	if found != expected
		throw Error("Unexpected Make Honey result for " key)
}

CheckMakeFrame("makehoney", 109, true)
CheckMakeFrame("makehoney_current", 109, true)
CheckMakeFrame("makehoney_current", 430, false)
CheckMakeFrame("hive_collect_current", 109, false)
CheckMakeFrame("", 0, false)
for bitmapName, bitmapPtr in bitmaps
	Gdip_DisposeImage(bitmapPtr)
Gdip_Shutdown(token)
FileAppend("PASS hive prompt and background checks`n", "*")
ExitApp 0
