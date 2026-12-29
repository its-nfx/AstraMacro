package main

import (
	"image"
	"image/color"
	"math/rand"
	"os"
	"path/filepath"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/canvas"
	"fyne.io/fyne/v2/container"
	"fyne.io/fyne/v2/layout"
	"fyne.io/fyne/v2/theme"
	"fyne.io/fyne/v2/widget"
)

func rgb(n uint32) color.NRGBA { return color.NRGBA{uint8(n >> 16), uint8(n >> 8), uint8(n), 255} }

var muted, blue = rgb(0xa1b3cf), rgb(0x94bcf4)

type skin struct {
	fyne.Theme
	regular, bold fyne.Resource
}

func newTheme(dir string) skin {
	font := func(name string) fyne.Resource {
		b, err := os.ReadFile(filepath.Join(dir, name))
		if err != nil {
			panic(err)
		}
		return fyne.NewStaticResource(name, b)
	}
	return skin{theme.DarkTheme(), font("Geist-Regular.ttf"), font("Geist-SemiBold.ttf")}
}
func (s skin) Font(style fyne.TextStyle) fyne.Resource {
	if style.Monospace {
		return s.Theme.Font(style)
	}
	if style.Bold {
		return s.bold
	}
	return s.regular
}
func (s skin) Color(n fyne.ThemeColorName, v fyne.ThemeVariant) color.Color {
	switch n {
	case theme.ColorNameBackground:
		return rgb(0x02050c)
	case theme.ColorNameButton:
		return rgb(0x101c2f)
	case theme.ColorNamePrimary:
		return rgb(0x216bd9)
	case theme.ColorNameForeground:
		return rgb(0xf3f7ff)
	case theme.ColorNameDisabled:
		return rgb(0x7488a4)
	}
	return s.Theme.Color(n, v)
}
func (s skin) Size(n fyne.ThemeSizeName) float32 {
	switch n {
	case theme.SizeNameText:
		return 13
	case theme.SizeNamePadding, theme.SizeNameInnerPadding:
		return 7
	}
	return s.Theme.Size(n)
}

func stars() fyne.CanvasObject {
	return canvas.NewRaster(func(w, h int) image.Image {
		img := image.NewNRGBA(image.Rect(0, 0, w, h))
		rng := rand.New(rand.NewSource(305))
		for i := 0; i < 175; i++ {
			x, y := int(float64(w)*rng.Float64()), int(float64(h)*rng.Float64())
			c := color.NRGBA{182, 213, 255, uint8(32 + rng.Intn(135))}
			img.SetNRGBA(x, y, c)
			if i%37 == 0 {
				for j := -3; j <= 3; j++ {
					img.SetNRGBA(x+j, y, c)
					img.SetNRGBA(x, y+j, c)
				}
			}
		}
		return img
	})
}
func pad(y, x float32, obj fyne.CanvasObject) fyne.CanvasObject {
	return container.New(layout.NewCustomPaddedLayout(y, y, x, x), obj)
}
func text(s string) *canvas.Text {
	t := canvas.NewText(s, rgb(0xf3f7ff))
	t.TextSize = 13
	return t
}
func heading(s string, size float32) *canvas.Text {
	t := text(s)
	t.TextStyle.Bold = true
	t.TextSize = size
	return t
}
func panel(obj fyne.CanvasObject) fyne.CanvasObject {
	r := canvas.NewRectangle(color.NRGBA{9, 17, 31, 203})
	r.CornerRadius = 6
	r.StrokeColor = rgb(0x1b2a40)
	r.StrokeWidth = 1
	return container.NewStack(r, pad(6, 10, obj))
}
func field(name string, value *canvas.Text) fyne.CanvasObject {
	label := text(name)
	label.Color = muted
	return panel(container.NewBorder(nil, nil, label, value))
}
func navigation(show func(bool)) fyne.CanvasObject {
	icon := canvas.NewImageFromResource(fyne.NewStaticResource("astra.svg", []byte(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 42 44"><path fill="white" d="M0 33L19 22 11 13 22 19 33 0 26 20 42 18 27 24 32 31 24 27 14 44 18 26Z"/></svg>`)))
	icon.SetMinSize(fyne.NewSize(30, 30))
	logo := container.NewHBox(icon, container.NewCenter(heading("Astra", 20)))
	buttons := []*widget.Button{widget.NewButtonWithIcon("Session", theme.ComputerIcon(), nil), widget.NewButtonWithIcon("Logs", theme.DocumentIcon(), nil)}
	menu := container.NewVBox(pad(7, 4, logo))
	menu.Add(container.NewGridWrap(fyne.NewSize(129, 1), layout.NewSpacer()))
	var borders []*canvas.Rectangle
	for i, b := range buttons {
		r := canvas.NewRectangle(color.Transparent)
		r.CornerRadius = 5
		r.StrokeWidth = 1
		borders = append(borders, r)
		b.Alignment = widget.ButtonAlignLeading
		b.Importance = widget.LowImportance
		b.OnTapped = func() {
			for j, item := range borders {
				item.StrokeColor = color.Transparent
				item.FillColor = color.Transparent
				if i == j {
					item.StrokeColor = rgb(0x538cd3)
					item.FillColor = rgb(0x081325)
				}
				item.Refresh()
			}
			show(i == 1)
		}
		menu.Add(container.NewStack(r, b))
	}
	buttons[0].OnTapped()
	version := text("v0.1.0-dev")
	version.Color = muted
	return container.NewHBox(pad(10, 8, container.NewBorder(menu, pad(2, 7, version), nil, nil)), widget.NewSeparator())
}
