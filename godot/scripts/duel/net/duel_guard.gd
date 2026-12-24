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


## A name, typed here or sent by the other side, fit for a sentence: letters, digits, one space at a time and ' - . and
## nothing else. No signs that turn the text around, no stacked accents, no pictures. "" when nothing is left.
static func name_of(v: Variant) -> String:
	if not v is String:
		return ""
	var out := ""
	for c: String in (v as String).left(80):
		var u := c.unicode_at(0)
		var letter := u >= 0xc0 and u <= 0xffdc and u != 0xd7 and u != 0xf7 # Latin with accents, and every other script
		for no: Array in NOT_IN_NAMES:
			letter = letter and (u < no[0] or u > no[1])
		if letter or (u >= 48 and u <= 57) or (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or c in "'-.":
			out += c
		elif u <= 32 and out != "" and not out.ends_with(" "):
			out += " "
	return out.left(MAX_NAME).strip_edges()


## Marks that stack on a letter, signs, arrows, boxes, pictures, halves of pairs, private letters, and what steers the text.
const NOT_IN_NAMES: Array[Array] = [[0x2b0, 0x36f], [0x483, 0x489], [0x591, 0x5c7], [0x600, 0x61f], [0x64b, 0x65f], [0x6d4, 0x6ed], [0x70f, 0x70f],
	[0x115f, 0x1160], [0x180b, 0x180f], [0x1ab0, 0x1aff], [0x1dc0, 0x1dff], [0x2000, 0x2bff], [0x2e00, 0x3004], [0x3008, 0x3030], [0x3164, 0x3164],
	[0xa66f, 0xa67f], [0xd800, 0xf8ff], [0xfb1e, 0xfb1e], [0xfd3e, 0xfd3f], [0xfe00, 0xfe6f], [0xfeff, 0xff0f], [0xffa0, 0xffa0]]
