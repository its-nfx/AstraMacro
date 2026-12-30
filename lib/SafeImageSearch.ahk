; Same result codes as nm_imgSearch. Screen bounds in, window-relative match out.
nm_SearchAsset(fileName, options, left, top, right, bottom, originX, originY, searchFn?) {
	if !IsSet(searchFn)
		searchFn := ImageSearch
	path := A_WorkingDir "\nm_image_assets\" fileName
	loop 2 {
		try {
			if searchFn(&x, &y, left, top, right, bottom, options " " path)
				return [0, x-originX, y-originY]
			return [1, 0, 0]
		} catch Error as err {
			present := !!FileExist(path)
			if (present && A_Index = 1) {
				Sleep 100
				continue
			}
			; Do not log paths or exception text, which can include user data.
			asset := RegExMatch(fileName, "i)^[a-z0-9_-]+\.png$") ? fileName : "other"
			nm_Trace("image_search asset=" asset " present=" present " type=" Type(err)
				. (err is OSError ? " code=" err.Number : ""))
			return [3, 0, 0]
		}
	}
}
