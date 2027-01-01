#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn VarUnset, StdOut
#Include ..\lib
#Include Gdip_All.ahk
#Include StatStacks.ahk

stamp(rows, x, y, glyph) {
	for index, bits in glyph
		rows[y+index] |= bits << x
}
checkStack(actual, expected) {
	if actual != expected
		throw Error("Expected " expected ", got " actual)
}

checkWalk(rows, expected) {
	token := Gdip_Startup()
	bm := Gdip_CreateBitmap(76, 30)
	try {
		checkStack(WalkHaste(bm, 76, 0), 0)
		Gdip_SetPixel(bm, 44, 22, 0xffeeeeee)
		Gdip_SetPixel(bm, 46, 20, 0xffeeeeee)
		Gdip_SetPixel(bm, 48, 17, 0xff909090)
		Gdip_SetPixel(bm, 58, 1, 0xff909090)
		checkStack(WalkHaste(bm, 76, 0), 1)
		for y, bits in rows {
			Loop 38 {
				if bits & (1 << (A_Index-1))
					Gdip_SetPixel(bm, 37+A_Index, y+3, 0xffffffff)
			}
		}
		checkStack(WalkHaste(bm, 76, 1), expected)
		checkStack(WalkHaste(bm, 76, 5), 5)
		Gdip_SetPixel(bm, 58, 1, 0xffffffff)
		checkStack(WalkHaste(bm, 76, 0), 0)
	} finally {
		Gdip_DisposeImage(bm)
		Gdip_Shutdown(token)
	}
}

try {
	rows := []
	Loop 24
		rows.Push(0)
	checkStack(StatMultiplier(rows, 10), 0)
	stamp(rows, 27, 7, [60,126,195,192,192,112,56,12,6,3,255,255])
	checkStack(StatMultiplier(rows, 10), 0)
	cross := [99,54,60,28,28,60,54,99,195]
	stamp(rows, 17, 10, cross)
	checkStack(StatMultiplier(rows, 10), 2)
	checkWalk(rows, 2)
	rows := []
	Loop 24
		rows.Push(0)
	stamp(rows, 12, 10, cross)
	stamp(rows, 19, 7, [48,56,48,48,48,48,48,48,48,48,48,48])
	stamp(rows, 27, 7, [56,126,198,131,147,155,155,147,131,198,126,56])
	checkStack(StatMultiplier(rows, 10), 10)
	checkWalk(rows, 10)
	rows := []
	Loop 24
		rows.Push(0)
	stamp(rows, 7, 10, cross)
	stamp(rows, 17, 7, [28,62,99,96,115,112,96,64,64,99,127,28])
	stamp(rows, 27, 7, [60,126,195,192,192,112,56,12,6,3,255,255])
	checkStack(StatMultiplier(rows, 100), 32)
	checkStack(StatMultiplier(rows, 10), 0)
	FileAppend("PASS stack masks", "*")
} catch Error as err {
	FileAppend(err.Message " line " err.Line, "*")
	ExitApp 1
}
