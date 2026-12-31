#Warn VarUnset, StdOut
#Requires AutoHotkey v2.0
#SingleInstance Off
#Include ..\lib
#Include Gdip_All.ahk
#Include Gdip_ImageSearch.ahk
#Include InventoryOCR.ahk

bitmaps := Map()
token := Gdip_Startup()
bmp := Gdip_CreateBitmap(500, 150)
g := Gdip_GraphicsFromImage(bmp)
Gdip_GraphicsClear(g, 0xFFFFFFFF)
Gdip_TextToGraphics(g, "Blue Clay Planter", "x60 y12 s22 cff000000 Bold", "Arial", 420, 120)
Gdip_TextToGraphics(g, "Yes", "x100 y86 s24 cff000000 Bold", "Arial", 140, 50)
Gdip_TextToGraphics(g, "No", "x335 y86 s24 cff000000 Bold", "Arial", 140, 50)
Gdip_DeleteGraphics(g)
sample(text, y := 10) => {Text:text, X:60, Y:y, Width:110, Height:16}
try {
	for title in ["Ticket Planter", "T1cket P1anter", "Ticket Planter x3"] {
		if nm_ItemRow([sample(title)], "Ticket", 150) != -1
			throw Error("partial match")
	}
	if nm_ItemRow([sample("The Planter of Plenty")], "PlanterOfPlenty", 150) != 10
		throw Error("alias")
	if nm_ItemRow([sample("T1cket Planter x3")], "TicketPlanter", 150) != 10
		throw Error("count")
	if nm_ItemRow([sample("Glitter",120)], "Glitter", 150) != -1
		throw Error("clipped")
	if nm_PromptCenter([sample("Yes"),sample("Yes")], "Yes") != "" || nm_PromptCenter([sample("No thanks")], "No") != ""
		throw Error("ambiguous prompt")
	lines := nm_ReadLines(bmp)
	for line in lines
		FileAppend(line.Text " ", "*")
	pos := nm_ItemPosition(bmp, "BlueClayPlanter", 22)
	if !pos || pos[1] != 30 || pos[2] < 215 || pos[2] > 240
		throw Error("inventory OCR")
	for label in ["yes","no"] {
		if !nm_PlanterPrompt(bmp, label, &point)
			throw Error("prompt " label)
		xy := StrSplit(point, ",")
		if Abs(xy[1] - (label = "yes" ? 125 : 350)) > 22 || Abs(xy[2]-100) > 20
			throw Error("prompt coordinates")
	}
	if nm_ItemPosition(bmp, "RedClayPlanter", 22)
		throw Error("wrong color")
	if nm_ItemPosition(0, "BlueClayPlanter", 22)
		throw Error("missing capture")
	bitmaps["legacy"] := Gdip_CloneBitmapArea(bmp, 60, 12, 100, 25)
	try {
		if !nm_ItemPosition(bmp, "legacy", 22)
			throw Error("legacy template")
	} finally Gdip_DisposeImage(bitmaps["legacy"])
	FileAppend("PASS", "*")
} catch Error as e {
	FileAppend(e.Message " line " e.Line, "*")
	ExitApp 1
} finally {
	Gdip_DisposeImage(bmp)
	Gdip_Shutdown(token)
}
