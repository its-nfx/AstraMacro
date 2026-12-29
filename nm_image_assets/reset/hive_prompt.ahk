; Empty backpack: "To Make Honey, Collect Pollen / From Flower Fields".
; Sample "From F" on the second line, including blue gaps to reject solid white.
bitmaps["hive_collect_current"] := CreateHiveCollectMask()
bitmaps["makehoney_current"] := CreateMakeHoneyMask()

; Match "Make H" rather than the shared "Honey" in the stop prompt.
CreateMakeHoneyMask() {
	local mask, row, x
	mask := Gdip_CreateBitmap(147, 34)
	for row in [
		[0, 0,2,24,60,124,126,142,144,146],
		[5, 0,4,20,24,58,60,124,144],
		[10, 0,6,16,22,38,42,46,60,68,72,90,94,124,144],
		[15, 2,8,16,22,48,58,66,86,100,124,130,136,142,146],
		[20, 0,10,14,24,34,40,48,60,68,84,90,96,100,124,144],
		[25, 2,12,22,34,48,58,70,86,126,144],
		[30, 0,12,24,36,46,58,74,88,96,124,144],
		[33, 2,24,38,44,50,60,76,92,96,126,144]
	] {
		loop row.Length - 1
			Gdip_SetPixel(mask, row[A_Index + 1], row[1], 0xfff7fff9)
	}
	for x in [12, 32, 46, 72, 90, 110, 134]
		Gdip_SetPixel(mask, x, 0, 0xff558ad2)
	return mask
}

HasMakeHoneyPrompt(frame, right := 0, bottom := 0) {
	return (Gdip_ImageSearch(frame, bitmaps["makehoney"], , , , right, bottom, 2, , 2) = 1)
		|| (Gdip_ImageSearch(frame, bitmaps["makehoney_current"], , , , right, bottom, 50, , 2) = 1)
}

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
