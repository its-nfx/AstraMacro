#Include OCR.ahk

; Adapted from NatroTeam/NatroMacroDev #121 (Myurius, GPL-3.0).
; Load the English recognizer once, only on a template miss.
nm_ReadLines(bitmap) {
	static engine := 0, initialized := false, busy := false
	if !bitmap || busy
		return []
	busy := true
	try {
		if !initialized {
			initialized := true
			OCR.Init()
			engine := OCR("en-US")
		}
		if engine
			return engine.ReadFromGpBitmap(bitmap).Lines
	} catch Error {
		return []
	} finally {
		busy := false
	}
	return []
}

nm_ItemKey(text) {
	key := StrLower(RegExReplace(Trim(text), "[\s-]+"))
	return key = "theplanterofplenty" ? "planterofplenty" : key
}

nm_ItemRow(lines, item, height) {
	target := nm_ItemKey(item)
	found := -1
	for line in lines {
		; Require the full title. "Ticket" also occurs in "Ticket Planter".
		if line.X < 40 || line.X + line.Width > 306 || line.Y < 0 || line.Y+35 >= height
			continue
		key := nm_ItemKey(RegExReplace(line.Text, "i)\s+[x\x{00D7}]\s*[\d,]+$"))
		if key != target && StrReplace(StrReplace(key, "0", "o"), "1", "i") != target
			continue
		if found >= 0
			return -1
		found := line.Y
	}
	return found
}

; Inputs start at the top of the inventory crop. Return window-relative drag position.
nm_ItemPosition(bitmap, item, offsetY) {
	global bitmaps
	if !bitmap || Gdip_GetImageWidth(bitmap) < 306
		return 0
	if bitmaps.Has(item) && Gdip_ImageSearch(bitmap, bitmaps[item], &pos, , , 306, , 10, , 5) = 1
		return [30, StrSplit(pos, ",")[2]+190]
	height := Gdip_GetImageHeight(bitmap)
	if height < 36
		return 0
	crop := Gdip_CloneBitmapArea(bitmap, 0, 0, 306, height)
	if !crop
		return 0
	try row := nm_ItemRow(nm_ReadLines(crop), item, height)
	finally Gdip_DisposeImage(crop)
	return row < 0 ? 0 : [30, offsetY+150+row+35]
}

nm_PromptCenter(lines, label) {
	point := ""
	for line in lines {
		if Trim(line.Text) != label
			continue
		if point != "" || line.X < 0 || line.Y < 0 || line.X+line.Width > 500 || line.Y+line.Height > 150
			return ""
		point := Round(line.X+line.Width/2) "," Round(line.Y+line.Height/2)
	}
	return point
}

; Only called on 500x150 planter confirmation crops.
nm_PlanterPrompt(bitmap, label, &pos) {
	global bitmaps
	if bitmaps.Has(label) && Gdip_ImageSearch(bitmap, bitmaps[label], &pos, , , , , 2, , label = "yes" ? 2 : 3) = 1
		return true
	lines := nm_ReadLines(bitmap)
	; Reject isolated words outside a Yes/No choice.
	if nm_PromptCenter(lines, label = "yes" ? "no" : "yes") = ""
		return false
	pos := nm_PromptCenter(lines, label)
	return pos != ""
}
