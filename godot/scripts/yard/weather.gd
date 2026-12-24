class_name Weather
extends RefCounted
## What sort of night it is. Only for the eye: the rules know nothing of the weather.

var clouds := 0.35 ## 0: clear, 1: closed.
var wind := 0.6 ## 0: still, 1: a breeze, 2: a gale.
var mist := 0.4
var rain := 0.0
var leaves := 0.0
var fireflies := 0.0
var stars := 1.0
var moon := 1.0 ## How strong the moonlight is.
var tint := Color("cbdaee") ## The moonlight.
var shade := Color("8790b4") ## What fills the shadows.
var haze := Color("2c3f5c") ## What the far hills sink into.
var sky_low := Color("36476a")
var sky_top := Color("0b1026")
var fill := 1.0 ## How much light comes from everywhere.
var day := 0.0 ## 0: the moon is up, 1: it has paled, and the light comes from behind the hills.


static func of_night(night: int) -> Weather:
	var w := Weather.new()
	match night:
		1: # clear and mild
			w.fireflies = 1.0
			w.clouds = 0.32
		2: # mist in the valley, everything a little green
			w.clouds = 0.45
			w.wind = 0.25
			w.mist = 1.0
			w.fireflies = 0.55
			w.stars = 0.7
			w.tint = Color("cde0e0")
			w.shade = Color("829aa8")
			w.haze = Color("36505a")
			w.sky_low = Color("425a64")
			w.sky_top = Color("0c151f")
		3: # a gale, and the clouds race
			w.clouds = 0.62
			w.wind = 1.7
			w.mist = 0.2
			w.leaves = 1.0
			w.tint = Color("d2d6ee")
			w.shade = Color("8c89b6")
			w.haze = Color("373a5e")
			w.sky_low = Color("434668")
			w.sky_top = Color("100f22")
		4: # still, cold and very clear
			w.clouds = 0.12
			w.wind = 0.3
			w.mist = 0.65
			w.fireflies = 0.8
			w.stars = 1.5
			w.moon = 1.1
			w.tint = Color("c8def0")
			w.shade = Color("7f95bd")
			w.haze = Color("264562")
			w.sky_low = Color("33506a")
			w.sky_top = Color("081226")
		5: # a thin rain
			w.clouds = 0.85
			w.wind = 0.9
			w.mist = 0.75
			w.rain = 1.0
			w.stars = 0.25
			w.moon = 0.92
			w.tint = Color("c9d3e0")
			w.shade = Color("868ca8")
			w.haze = Color("3c4456")
			w.sky_low = Color("424a5c")
			w.sky_top = Color("12151f")
	return w


## The first light after a night like this one: no colour yet, and no shadows to speak of.
static func grey(night: Weather) -> Weather:
	var w := mix(night, night, 0.0)
	w.stars = night.stars * 0.2
	w.day = 0.12
	w.fill = 1.25
	w.shade = night.shade.lerp(Color("a2abc0"), 0.5)
	w.haze = night.haze.lerp(Color("6f7b90"), 0.4)
	w.sky_low = night.sky_low.lerp(Color("8791a6"), 0.5)
	w.sky_top = night.sky_top.lerp(Color("2f4059"), 0.5)
	return w


## After the last night. Rose and straw over cold blue: amber belongs to the lantern.
static func morning() -> Weather:
	var w := Weather.new()
	w.clouds = 0.38
	w.wind = 0.45
	w.mist = 0.85
	w.stars = 0.0
	w.moon = 1.55
	w.fill = 1.75
	w.day = 1.0
	w.tint = Color("ffe6dc")
	w.shade = Color("a3b0d0")
	w.haze = Color("a89fb4")
	w.sky_low = Color("e3b9b4")
	w.sky_top = Color("5f82ad")
	return w


## Somewhere between two kinds of weather.
static func mix(a: Weather, b: Weather, k: float) -> Weather:
	var w := Weather.new()
	for name_: String in ["clouds", "wind", "mist", "rain", "leaves", "fireflies", "stars", "moon", "fill", "day"]:
		w.set(name_, lerpf(a.get(name_), b.get(name_), k))
	for name_: String in ["tint", "shade", "haze", "sky_low", "sky_top"]:
		w.set(name_, (a.get(name_) as Color).lerp(b.get(name_), k))
	return w
