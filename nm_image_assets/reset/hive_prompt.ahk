; Empty backpack: "To Make Honey, Collect Pollen / From Flower Fields".
; Sample "From F" on the second line, including blue gaps to reject solid white.
bitmaps["hive_collect_current"] := CreateHiveCollectMask()

CreateHiveCollectMask() {
	local mask, row, x
	mask := Gdip_CreateBitmap(74, 18)
	for row in [
		[0, 0,1,3,5,7,9,64,65,67,69,71,73],
		[3, 0,1,64,65],
		[6, 0,1,14,16,18,25,27,29,36,39,42,47,49,64,65],
		[9, 0,2,4,6,14,15,23,24,31,32,36,37,44,45,51,52,64,66,68,70],
		[12, 0,1,14,15,23,24,31,32,36,37,44,45,51,52,64,65],
		[15, 0,14,24,30,36,44,51,64],
		[17, 0,14,25,27,29,36,44,51,64]
	] {
		loop row.Length - 1
			Gdip_SetPixel(mask, row[A_Index + 1], row[1], 0xfff7fff9)
	}
	for x in [9, 19, 28, 34, 41, 48, 57, 61]
		Gdip_SetPixel(mask, x, 12, 0xff557ddd)
	return mask
}

HasHiveCollectPrompt(frame) {
	return Gdip_ImageSearch(frame, bitmaps["hive_collect_current"], , , , , , 50) = 1
}
