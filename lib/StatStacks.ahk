; StatMonitor. The 38 px bar starts 6 px below the top of its capture.
; Keep legacy results unless both the icon and the printed multiplier match.
ReadStatStacks(bitmap, width, values, slot) {
	if bitmap && width >= 38 && !Gdip_LockBits(bitmap, 0, 0, width, 50, &stride, &scan, &data, 1)
	{
		try {
			Loop width // 38 {
				left := (A_Index-1)*38
				base := scan + left*4
				key := StatStackIcon(base, stride)
				if !key
					continue
				rows := StackRows(base+22*stride, stride, width-left)
				count := StatMultiplier(rows, key = "blessing" ? 100 : key = "inspire" ? 50 : 10)
				if count && values[key][slot] <= 1
					values[key][slot] := count
			}
		} finally Gdip_UnlockBits(bitmap, &data)
	}
}

StatNear(c, target, tolerance := 38) {
	return Abs((c&255)-(target&255)) <= tolerance
		&& Abs(((c>>8)&255)-((target>>8)&255)) <= tolerance
		&& Abs(((c>>16)&255)-((target>>16)&255)) <= tolerance
}

StatStackIcon(base, stride) {
	edge := NumGet(base+40*stride, 24, "UInt")
	center := NumGet(base+19*stride, 80, "UInt")
	side := NumGet(base+27*stride, 16, "UInt")
	if StatNear(edge, 0x90ff8e) {
		if StatNear(side, 0x56a4e4)
			return "blueboost"
		if StatNear(side, 0xe46156)
			return "redboost"
		if StatNear(side, 0xeeeeee)
			return "whiteboost"
	}
	if StatNear(edge, 0x22ff06) && StatNear(side, 0x102e0c)
		return "focus"
	if StatNear(edge, 0xf0f0f0) && StatNear(center, 0x919191) && StatNear(side, 0xf0f0f0)
		return "haste"
	if StatNear(edge, 0x272727, 22) && StatNear(center, 0xb6b6b6, 48) && StatNear(side, 0x818181, 50)
		return "bombcombo"
	if StatNear(center, 0x3351ca, 48) {
		if (StatNear(edge, 0xfafd38) && StatNear(side, 0xfafd38))
			|| (StatNear(NumGet(base+25*stride, 136, "UInt"), 0xfafd38, 22)
			&& StatNear(NumGet(base+27*stride, 56, "UInt"), 0xfafd38, 22))
			return "balloonaura"
		if StatNear(side, 0xcaca41, 42) && StatNear(edge, 0x999980, 48)
			return "blessing"
	}
	if StatNear(edge, 0xe6ab36) && StatNear(side, 0x412f0a) && StatNear(center, 0xbf8c26)
		return "clock"
	if StatNear(edge, 0x6888ae) && StatNear(side, 0x6888ae) && StatNear(center, 0x90c8da)
		return "inspire"
	return ""
}

; Rows of an 8-pixel binary glyph, least significant bit on the left.
StatGlyphError(rows, x, y, glyph, limit) {
	static pop := Map(0,0)
	if pop.Count = 1 {
		Loop 255
			pop[A_Index] := pop[A_Index>>1] + (A_Index&1)
	}
	diff := 0
	for i, mask in glyph {
		diff += pop[((rows[y+i]>>x)&255)^mask]
		if diff > limit
			break
	}
	return diff
}

StatDigit(rows, x, y) {
	static glyphs := [
		[48,56,48,48,48,48,48,48,48,48,48,48],
		[60,126,195,192,192,112,56,12,6,3,255,255],
		[28,63,99,96,115,112,96,64,64,99,127,28],
		[192,224,240,216,216,204,198,255,255,192,192,192],
		[127,127,3,31,127,99,64,64,96,112,63,15],
		[16,24,12,6,6,63,127,195,193,195,126,60],
		[127,127,96,96,48,16,24,24,8,8,12,12],
		[56,126,66,66,126,126,195,195,195,195,126,60],
		[28,127,99,65,99,127,124,96,48,24,12,8],
		[56,126,198,131,131,131,131,131,131,198,126,56]]
	best := 21, second := 99, digit := -1
	for n, glyph in glyphs {
		score := 25
		for delta in [0,-1,1]
			score := Min(score, StatGlyphError(rows, x+delta, y, glyph, score))
		; Some backgrounds shine through the open side of 7 and 8.
		if n = 7
			score := Min(score, StatGlyphError(rows, x, y, [127,127,96,103,51,179,155,219,201,201,205,237], score))
		if n = 8
			score := Min(score, StatGlyphError(rows, x, y, [28,62,99,99,126,127,99,65,65,99,62,28], score))
		if score < best
			second := best, best := score, digit := Mod(n,10)
		else
			second := Min(second, score)
	}
	return second-best >= 3 ? digit : -1
}

StatMultiplier(rows, cap) {
	static prefix := [99,54,60,28,28,60,54,99,195]
	; The game nudges icons during stack changes. Anchor digits to the x.
	for y in [7,6,8,5,9,4,10,3,11,2,12,1,0] {
		Loop 18 {
			x := A_Index+4
			if StatGlyphError(rows, x, y+3, prefix, 10) > 10
				continue
			first := StatDigit(rows, x+10, y)
			if first < 1 && StatDigit(rows, x+7, y) = 1
				first := 1
			if first < 1
				continue
			if first = 1 || x < 13 {
				last := StatDigit(rows, x+(first = 1 ? 15 : 20), y)
				if last < 0
					continue
				first := first*10 + last
			}
			if first <= cap
				return first
		}
	}
	return 0
}

StackRows(base, stride, available) {
	rows := []
	Loop 24 {
		ptr := base + (A_Index-1)*stride
		bits := 0
		Loop Min(44, available) {
			c := NumGet(ptr, (A_Index-1)*4, "UInt")
			if (((c>>16)&255)*3 + ((c>>8)&255)*6 + (c&255) > 1600)
				bits |= 1 << (A_Index-1)
		}
		rows.Push(bits)
	}
	return rows
}

; Walk captures 30 rows starting 18 px below the StatMonitor capture.
WalkHaste(bitmap, width, legacy) {
	if legacy > 1 || !bitmap || width < 38
		return legacy
	if Gdip_LockBits(bitmap, 0, 0, width, 30, &stride, &scan, &data, 1)
		return legacy
	try {
		Loop width // 38 {
			left := (A_Index-1)*38
			base := scan + left*4
			if StatNear(NumGet(base+22*stride, 24, "UInt"), 0xf0f0f0)
				&& StatNear(NumGet(base+stride, 80, "UInt"), 0x919191)
				&& StatNear(NumGet(base+20*stride, 32, "UInt"), 0xf0f0f0)
				&& StatNear(NumGet(base+17*stride, 40, "UInt"), 0x919191) {
				rows := StackRows(base+4*stride, stride, width-left)
				return Max(1, StatMultiplier(rows, 10))
			}
		}
	} finally Gdip_UnlockBits(bitmap, &data)
	return legacy
}
