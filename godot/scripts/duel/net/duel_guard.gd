class_name DuelGuard
extends RefCounted
## Looks at everything that comes from the other player before anybody uses it. JSON only, small, and every field of the kind
## it should be. What does not fit gives null, and the game with that player is over.
## What is inside an outside, an action or a reply is read by the rules: Duel.read_outside, read_action and read_reply.

const MAX_BYTES := 30000 ## Of one message.
const MAX_DEEP := 8 ## Brackets inside brackets.
const MAX_ACTIONS := 400
const MAX_TEXT := 240 ## Of words that are shown.
const MAX_NAME := 14 ## Letters in the name of a player.


## Text to a Dictionary, or null. Whole numbers come back as int, since JSON knows only one kind.
static func parse(text: String) -> Variant:
	if text.length() > MAX_BYTES or text.to_utf8_buffer().size() > MAX_BYTES or not _shallow(text):
		return null
	var json := JSON.new() # like JSON.parse_string, without its complaints in the log
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	return whole(json.data)


static func _shallow(text: String) -> bool:
	var deep := 0
	var quoted := false
	var escaped := false
	for c in text.to_utf8_buffer():
		if quoted:
			if escaped:
				escaped = false
			elif c == 92: # backslash
				escaped = true
			elif c == 34: # quote
				quoted = false
		elif c == 34:
			quoted = true
		elif c == 91 or c == 123:
			deep += 1
			if deep > MAX_DEEP:
				return false
		elif c == 93 or c == 125:
			deep -= 1
	return true


static func whole(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			return int(f) if is_finite(f) and absf(f) < 1e9 and f == floorf(f) else f
		TYPE_ARRAY:
			return (v as Array).map(whole)
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[k] = whole(v[k])
			return d
	return v


static func integer(v: Variant, low: int, high: int) -> bool:
	return v is int and v >= low and v <= high


static func hex(v: Variant, low: int, high: int) -> bool:
	if not v is String or (v as String).length() < low or (v as String).length() > high:
		return false
	for c: String in v:
		if not c in "0123456789abcdef":
			return false
	return true


## Words from the other side, fit to be shown: one line, no signs that steer the text, and not long.
static func plain(v: Variant, longest: int = MAX_TEXT) -> String:
	if not v is String:
		return ""
	var out := ""
	for c: String in (v as String).left(longest):
		var u := c.unicode_at(0)
		if u < 32 or (u >= 127 and u < 160) or (u >= 0x200b and u <= 0x200f) or (u >= 0x2028 and u <= 0x202e) \
				or (u >= 0x2060 and u <= 0x206f) or u == 0xfeff:
			c = " "
		out += c
	return out.strip_edges()


## A name, typed here or sent by the other side, fit for a sentence. Only letters that our own fonts have: the Latin ones, with
## the accents of Europe and Vietnam. Barlow has no Cyrillic, Greek, Hebrew, Arabic or Asian letters, and a letter borrowed from
## whatever font a computer has could look like anything, so a name with one of those is no name at all: "" for the whole of it.
## Signs, pictures and whatever steers the text are left out. "" too for a name that could be taken for a word of the game.
static func name_of(v: Variant) -> String:
	if not v is String:
		return ""
	var out := ""
	var marks := 0
	for c: String in (v as String).left(80):
		var u := c.unicode_at(0)
		if (u >= 48 and u <= 57) or (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or c in "'-." or (u >= 0xc0 and LETTERS.contains(c)):
			out += c
			marks = 0
		elif u == 0x2019:
			out += "'"
		elif u >= 0x300 and u <= 0x36f: # an accent that comes after its letter; two on one letter is the most there is
			marks += 1
			if marks <= 2 and out != "" and ACCENTS.has(u):
				var at := _pair(ACCENTS[u], out[-1])
				if at != "":
					out = out.left(-1) + at
		elif u <= 32 or u == 0xa0:
			if out != "" and not out.ends_with(" "):
				out += " "
		elif _foreign(u):
			return ""
	out = out.left(MAX_NAME).strip_edges()
	return "" if looks(out) in TAKEN else out


## What comes after key in a row of pairs, or "".
static func _pair(pairs: String, key: String) -> String:
	for i in range(0, pairs.length() - 1, 2):
		if pairs[i] == key:
			return pairs[i + 1]
	return ""


## Letters, or signs made to look like them, that are not ours.
static func _foreign(u: int) -> bool:
	for r: Array in FOREIGN:
		if u >= r[0] and u <= r[1]:
			return true
	return false


## The same for all names that look alike at a glance: without accents, spaces and capitals, and with 0 as o, 1 and i as l.
static func looks(name_: String) -> String:
	var out := ""
	for c in name_:
		if c in " '-.":
			continue
		for round_ in 2: # some letters wear two accents
			if c.unicode_at(0) < 128:
				break
			for u in ACCENTS:
				var pairs := ACCENTS[u]
				for i in range(1, pairs.length(), 2):
					if pairs[i] == c:
						c = pairs[i - 1]
						break
		var other := _pair(LOOKS, c)
		c = (other if other else c).to_lower()
		out += _pair(LOOKS, c) if _pair(LOOKS, c) else c
	return out


## In the order of looks(). "" is what is left of a name without a letter or a digit.
const TAKEN: Array[String] = ["", "you", "nobody", "theother", "otherplayer", "theotherplayer", "player", "playerl", "playerll", "player2", "playerone", "playertwo"]
const LOOKS := "0o1lil5sIlıløoØoŁlłlĐdđdÐdðdĦhħhŦtŧt"
const LETTERS := "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿĀāĂăĄąĆćĈĉĊċČčĎďĐđĒēĖėĘęĚěĜĝĞğĠġĢģĤĥĦħĨĩĪīĭĮįİıĴĵĶķĹĺĻļĽľŁłŃńŅņŇňŊŋŌōŏŐőŒœŔŕŖŗŘřŚśŜŝŞşŠšŢţŤťŦŧŨũŪūŬŭŮůŰűŲųŴŵŶŷŸŹźŻżŽžƠơƯưǍǎǧǩȘșȚțȨȩẀẁẂẃẄẅẠạẢảẤấẦầẨẩẪẫẬậẮắẰằẲẳẴẵẶặẸẹẺẻẼẽẾếỀềỂểỄễỆệỈỉỊịỌọỎỏỐốỒồỔổỖỗỘộỚớỜờỞởỠỡỢợỤụỦủỨứỪừỬửỮữỰựỲỳỴỵỶỷỸỹ"
const FOREIGN: Array[Array] = [[0xaa, 0xaa], [0xb2, 0xb3], [0xb5, 0xb5], [0xb9, 0xba], [0x100, 0x2ff], [0x370, 0x1fff], [0x2070, 0x209f], [0x2100, 0x218f], [0x2460, 0x24ff], [0x2c00, 0x2dff],
	[0x3005, 0x3007], [0x3021, 0xdfff], [0xf900, 0xfdff], [0xfe70, 0xfefe], [0xff10, 0xffef], [0x10000, 0x1efff], [0x1f100, 0x1f2ff], [0x1fbf0, 0x1fbf9], [0x20000, 0x3ffff]]
## An accent to pairs: the letter without it, and with it.
const ACCENTS: Dictionary[int, String] = {
	0x300: "AÀEÈIÌOÒUÙaàeèiìoòuùWẀwẁÂẦâầĂẰăằÊỀêềÔỒôồƠỜơờƯỪưừYỲyỳ",
	0x301: "AÁEÉIÍOÓUÚYÝaáeéiíoóuúyýCĆcćLĹlĺNŃnńRŔrŕSŚsśZŹzźWẂwẃÂẤâấĂẮăắÊẾêếÔỐôốƠỚơớƯỨưứ",
	0x302: "AÂEÊIÎOÔUÛaâeêiîoôuûCĈcĉGĜgĝHĤhĥJĴjĵSŜsŝWŴwŵYŶyŷẠẬạậẸỆẹệỌỘọộ",
	0x303: "AÃNÑOÕaãnñoõIĨiĩUŨuũÂẪâẫĂẴăẵEẼeẽÊỄêễÔỖôỗƠỠơỡƯỮưữYỸyỹ",
	0x304: "AĀaāEĒeēIĪiīOŌoōUŪuū",
	0x306: "AĂaăGĞgğiĭoŏUŬuŭẠẶạặ",
	0x307: "CĊcċEĖeėGĠgġIİZŻzż",
	0x308: "AÄEËIÏOÖUÜaäeëiïoöuüyÿYŸWẄwẅ",
	0x309: "AẢaảÂẨâẩĂẲăẳEẺeẻÊỂêểIỈiỉOỎoỏÔỔôổƠỞơởUỦuủƯỬưửYỶyỷ",
	0x30a: "AÅaåUŮuů",
	0x30b: "OŐoőUŰuű",
	0x30c: "CČcčDĎdďEĚeěLĽlľNŇnňRŘrřSŠsšTŤtťZŽzžAǍaǎgǧkǩ",
	0x31b: "OƠoơUƯuư",
	0x323: "AẠaạEẸeẹIỊiịOỌoọƠỢơợUỤuụƯỰưựYỴyỵ",
	0x326: "SȘsșTȚtț",
	0x327: "CÇcçGĢgģKĶkķLĻlļNŅnņRŖrŗSŞsşTŢtţEȨeȩ",
	0x328: "AĄaąEĘeęIĮiįUŲuų",
}
