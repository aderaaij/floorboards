class_name OldShaders
extends RefCounted
## The shaders for computers without Vulkan, Direct3D 12 or Metal, where Godot falls back to OpenGL.
##
## Our shaders count in linear light, as the Forward+ renderer does. The OpenGL renderer hands colours over as they were
## written and wants them back like that, so everything we multiply comes out too dark, and black in the shadows. Instead of
## keeping two of every shader, this rewrites them once at the start: colours are made linear on the way in and are turned
## back on the way out. It also reads the depth of the scene the way OpenGL stores it. New shaders need nothing special, as
## long as their colours are uniforms marked source_color.

const DIR := "res://shaders/"
const HELP := """
vec3 _lin(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
vec4 _lin(vec4 c) { return vec4(_lin(c.rgb), c.a); }
vec3 _out(vec3 c) { c = max(c, vec3(0.0)); return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }
"""
## Each light with a shadow is laid over the picture after it was turned into screen colours, where the same amount counts
## for more. So the moon and the lanterns are turned down.
const LIGHT := "LIGHT_COLOR / PI * (LIGHT_IS_DIRECTIONAL ? 0.62 : 0.7)"

static var _kept: Array[Shader] = [] ## A shader nobody holds would be loaded again, untranslated.


static func translate() -> void:
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".gdshader"):
			var s: Shader = load(DIR + f)
			s.code = translated(s.code)
			_kept.append(s)


static func translated(code: String) -> String:
	code = _with_includes(code)
	var kind := RegEx.create_from_string("shader_type\\s+(\\w+)\\s*;").search(code)
	if kind == null or not kind.get_string(1) in ["spatial", "sky"]:
		return code
	code = RegEx.create_from_string("//[^\\n]*").sub(code, "", true)
	for m in RegEx.create_from_string("uniform\\s+(\\w+)\\s+(\\w+)\\s*:([^;=]*)[^;]*;").search_all(code):
		var name := m.get_string(2)
		if m.get_string(1).begins_with("sampler"):
			if m.get_string(3).contains("source_color"):
				code = _wrap_calls(code, name, "_lin(", ")")
			elif m.get_string(3).contains("hint_depth_texture"):
				code = _wrap_calls(code, name, "(", " * 2.0 - 1.0)")
		elif m.get_string(3).contains("source_color"):
			code = _wrap_name(code, name)
	code = code.replace("LIGHT_COLOR / PI", LIGHT)
	if kind.get_string(1) == "sky":
		code = _at_end(code, "sky", "COLOR = _out(COLOR);")
	else:
		code = _at_end(code, "fragment", "ALBEDO = _out(ALBEDO);" + (" EMISSION = _out(EMISSION);" if code.contains("EMISSION") else ""))
		if RegEx.create_from_string("render_mode[^;]*blend_add").search(code) and code.contains("ALPHA"):
			# Its alpha can get lost there, see Graphics.treat(). So it is counted in beforehand.
			code = _at_end(code, "fragment", "ALBEDO *= ALPHA;" + (" EMISSION *= ALPHA;" if code.contains("EMISSION") else "") + " ALPHA = 1.0;")
	# After the lines that must come first.
	var first := RegEx.create_from_string("(shader_type|render_mode)[^;]*;").search_all(code)
	return code.insert(first[-1].get_end(), HELP)


static func _with_includes(code: String) -> String:
	for m in RegEx.create_from_string("#include\\s+\"([^\"]+)\"").search_all(code):
		var path := m.get_string(1)
		var part: ShaderInclude = load(path if path.begins_with("res://") else DIR + path)
		code = code.replace(m.get_string(), _with_includes(part.code))
	return code


## Every use of a colour, but not where it is declared.
static func _wrap_name(code: String, name: String) -> String:
	var out := ""
	var from := 0
	for m in RegEx.create_from_string("(?<![\\w.])%s(?!\\w)" % name).search_all(code):
		if code.substr(code.rfind("\n", m.get_start()) + 1).strip_edges().begins_with("uniform"):
			continue
		out += code.substr(from, m.get_start() - from) + "_lin(" + name + ")"
		from = m.get_end()
	return out + code.substr(from)


## Every call that begins with this texture: texture(name, uv), or a function of our own.
static func _wrap_calls(code: String, name: String, before: String, after: String) -> String:
	var calls := RegEx.create_from_string("\\w+\\(\\s*%s(?!\\w)" % name).search_all(code)
	calls.reverse()
	for m in calls:
		var at := code.find("(", m.get_start())
		var open := 0
		while at < code.length():
			open += int(code[at] == "(") - int(code[at] == ")")
			at += 1
			if open == 0:
				break
		code = code.insert(at, after).insert(m.get_start(), before)
	return code


static func _at_end(code: String, function: String, line: String) -> String:
	var m := RegEx.create_from_string("void\\s+%s\\s*\\(\\s*\\)\\s*\\{" % function).search(code)
	if m == null:
		return code
	var at := m.get_end()
	var open := 1
	while open > 0 and at < code.length():
		open += int(code[at] == "{") - int(code[at] == "}")
		at += 1
	return code.insert(at - 1, "\t" + line + "\n")
