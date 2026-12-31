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
	rows := []
	Loop 24
		rows.Push(0)
	stamp(rows, 12, 10, cross)
	stamp(rows, 19, 7, [48,56,48,48,48,48,48,48,48,48,48,48])
	stamp(rows, 27, 7, [56,126,198,131,147,155,155,147,131,198,126,56])
	checkStack(StatMultiplier(rows, 10), 10)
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
