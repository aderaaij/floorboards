class_name Graphics
extends RefCounted
## How much this computer can draw. Ask Graphics.level before adding something expensive, and connect to
## Graphics.bus.changed when it can be changed while it runs. Settings "quality" decides; on "auto" the kind of graphics
## card is the first guess, and Keeper corrects that when the frames come too slowly.
##
## Nobody has to hand anything in: Keeper shows every environment and light that enters the tree to treat().

enum {LOW, MEDIUM, HIGH}

const NAMES: Array[String] = ["low", "medium", "high"]
## Lines: how many the 3D picture has at the most; the interface always gets all of them. Most: and never more
## than this part of the window's. Splits: how many shadow maps the moon has, one near and one far. Soft and spot are the
## RenderingServer's shadow filters, atlas is the size of the lanterns' shadow map, share the part of the grass and straw.
const LEVELS: Array[Dictionary] = [
	{"lines": 720, "most": 0.75, "splits": 1, "msaa": Viewport.MSAA_DISABLED, "msaa_2d": Viewport.MSAA_2X, "moon": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
		"atlas": 1024, "spot": RenderingServer.SHADOW_QUALITY_HARD, "ssao": -1, "glow": false, "share": 0.4},
	{"lines": 1200, "most": 1.0, "splits": 2, "msaa": Viewport.MSAA_2X, "msaa_2d": Viewport.MSAA_4X, "moon": 3072, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		"atlas": 2048, "spot": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "ssao": RenderingServer.ENV_SSAO_QUALITY_LOW, "glow": true, "share": 0.7},
	{"lines": 1600, "most": 1.0, "splits": 2, "msaa": Viewport.MSAA_4X, "msaa_2d": Viewport.MSAA_4X, "moon": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
		"atlas": 4096, "spot": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "ssao": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "glow": true, "share": 1.0},
]
const LEAST_PART := 0.4 ## Never fewer lines than this part of the window's.


class Bus extends RefCounted:
	signal changed
	signal covered ## Nobody sees the picture for a moment. See unseen().


static var bus := Bus.new()
static var level: int = HIGH
static var squeeze := 1.0 ## Below 1 when even low is too slow: fewer lines still.

static var _one_lamp := false
static var _tree: SceneTree
static var _old := false
static var _watched: Array[WeakRef] = []


## Called by Keeper before anything is drawn.
static func start(tree: SceneTree) -> void:
	_tree = tree
	_old = old_renderer()
	level = wanted()
	tree.node_added.connect(treat)
	Settings.bus.changed.connect(func(key: String) -> void:
		if key == "quality":
			squeeze = 1.0
			put(wanted()))
	_apply()


static func is_auto() -> bool:
	return not NAMES.has(Settings.get_value("quality"))


## The level that goes with the setting.
static func wanted() -> int:
	if not is_auto():
		return NAMES.find(Settings.get_value("quality"))
	var kept: int = Settings.get_value("auto_level")
	if kept >= LOW and kept <= HIGH and Settings.get_value("auto_card") == card():
		return kept
	return first_guess()


static func first_guess() -> int:
	if Touch.is_device(): # whatever the name says: a phone has no fan, and Keeper finds out the rest
		return LOW
	return guess(RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_type(), old_renderer())


## Is this the plain OpenGL renderer, for computers without Vulkan, Direct3D 12 or Metal?
static func old_renderer() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## What the level found by itself belongs to: another card, or another renderer, means looking again.
static func card() -> String:
	return "%s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name()]


## The first guess. Rather one too low than one too high: Keeper goes up when there turns out to be room.
static func guess(card_name: String, type: int, old: bool) -> int:
	var n := card_name.to_lower()
	if old or type == RenderingDevice.DEVICE_TYPE_CPU or n.contains("llvmpipe") or n.contains("basic render"):
		return LOW
	if n.begins_with("apple"):
		return HIGH if n.contains("pro") or n.contains("max") or n.contains("ultra") else MEDIUM
	if type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		for old_one: String in ["geforce gt ", "geforce mx", "geforce gtx 6", "geforce gtx 7", "geforce gtx 9", "radeon r5", "radeon r7", "radeon hd", "radeon rx 5", "quadro"]:
			if n.contains(old_one):
				return MEDIUM
		return HIGH
	for good: String in ["arc", "iris", "680m", "760m", "780m", "880m", "890m"]:
		if n.contains(good):
			return MEDIUM
	return LOW


static func put(to: int) -> void:
	if to != level:
		level = to
		_apply()
		bus.changed.emit()
	else:
		fit()


## What auto has found out, kept for the next time.
static func keep() -> void:
	Settings.put("auto_card", card())
	Settings.put("auto_level", level)


## Whoever covers the picture, or puts another one in its place, says so just before. Then it may become finer again.
static func unseen() -> void:
	bus.covered.emit()


## A picture of its own that is drawn beside the main one, as the title is. What the card spends on it counts as well.
static func watch(view: SubViewport) -> void:
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
	_watched.append(weakref(view))


## Milliseconds the card needed for the last picture, 0 when the driver does not say.
static func spent() -> float:
	var out := RenderingServer.viewport_get_measured_render_time_gpu(_tree.root.get_viewport_rid())
	for w: WeakRef in _watched.duplicate():
		var view: SubViewport = w.get_ref()
		if view == null or view.is_queued_for_deletion():
			_watched.erase(w)
		elif view.is_inside_tree():
			out += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
	return out


## The part of the grass, stubble and straw to plant.
static func share() -> float:
	return LEVELS[level].share


## The number of lines the 3D picture gets in a window of this height, as a part of it.
static func part(height: int) -> float:
	return clampf(LEVELS[level].lines * squeeze / maxf(1.0, height), LEAST_PART, LEVELS[level].most)


## Very large windows are drawn at fewer lines and scaled up. The interface stays sharp. Call it when the window changes.
static func fit() -> void:
	if _tree == null:
		return
	var view := _tree.root
	var scale := part(view.size.y)
	view.scaling_3d_scale = scale
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 1.0 and level > LOW and RenderingServer.get_current_rendering_method() == "forward_plus" else Viewport.SCALING_3D_MODE_BILINEAR


## As many frames as the screen shows, or an even part of that: 60 on a screen of 120, 72 on one of 144. This is a quiet
## game, and a laptop that keeps its fan off is part of that.
static func frames(refresh: float, on_level: int) -> int:
	var hz := refresh if refresh >= 24.0 else 60.0
	var most := 125.0 if on_level == HIGH else 76.0
	return roundi(hz / ceilf(hz / most))


## Also true when the window was made to fill the screen by its green button, or by the system.
static func fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## For a place with one lamp, whose shadows have an edge like a cut: it gets a larger shadow map, and a whole quarter of it.
static func sharp_lamp(on: bool) -> void:
	_one_lamp = on
	if _tree:
		_shadow_map()


static func _shadow_map() -> void:
	var view := _tree.root
	view.positional_shadow_atlas_size = LEVELS[level].atlas * (2 if _one_lamp else 1)
	view.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1 if _one_lamp else Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)


static func _apply() -> void:
	if _tree == null:
		return
	var q := LEVELS[level]
	var view := _tree.root
	view.msaa_3d = q.msaa
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q.msaa == Viewport.MSAA_DISABLED else Viewport.SCREEN_SPACE_AA_DISABLED
	if not old_renderer():
		view.msaa_2d = q.msaa_2d
	_shadow_map()
	RenderingServer.directional_shadow_atlas_set_size(q.moon, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(q.soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(q.spot)
	if q.ssao >= 0:
		RenderingServer.environment_set_ssao_quality(q.ssao, true, 0.5, 2, 50.0, 300.0)
	fit()
	_treat_all(_tree.root)


static func _treat_all(n: Node) -> void:
	treat(n)
	for c in n.get_children(true):
		_treat_all(c)


## Takes away from a node what this level cannot afford, or gives it back. What it was made with stays in its meta data.
static func treat(n: Node) -> void:
	if n is WorldEnvironment:
		var e := (n as WorldEnvironment).environment
		if e:
			_switch(e, "ssao_enabled", LEVELS[level].ssao >= 0)
			_switch(e, "glow_enabled", LEVELS[level].glow)
			_switch(e, "volumetric_fog_enabled", level == HIGH)
			_switch(e, "ssr_enabled", level == HIGH)
			_switch(e, "ssil_enabled", level == HIGH)
		return
	if n is DirectionalLight3D:
		var moon := n as DirectionalLight3D
		if not moon.has_meta("made_splits"):
			moon.set_meta("made_splits", moon.directional_shadow_mode)
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if LEVELS[level].splits == 1 else moon.get_meta("made_splits")
		return
	if n is GeometryInstance3D:
		var mat := (n as GeometryInstance3D).material_override
		if _old and mat is BaseMaterial3D and (mat as BaseMaterial3D).blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
			# There, whatever adds its light straight after the pass of a lamp with a shadow is added without its alpha: a glow
			# becomes a full square. Laid over the picture it looks nearly the same. See also OldShaders.
			(mat as BaseMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	if n is MultiMeshInstance3D and n.has_meta("thin"):
		var mm := (n as MultiMeshInstance3D).multimesh
		mm.visible_instance_count = -1 if level == HIGH else roundi(mm.instance_count * share())


static func _switch(e: Environment, what: String, may: bool) -> void:
	var key := "made_" + what
	if not e.has_meta(key):
		e.set_meta(key, e.get(what))
	if e.get(what) != (may and e.get_meta(key)):
		e.set(what, may and e.get_meta(key))


## For grass and straw that is planted once: lower levels show a part of it, spread evenly. Call it before add_child.
static func thin(inst: MultiMeshInstance3D) -> void:
	var mm := inst.multimesh
	var n := mm.instance_count
	inst.set_meta("thin", true)
	# Shuffled, always in the same way, because a multimesh can only leave out the end of its list.
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	for i in range(n - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t := mm.get_instance_transform(i)
		mm.set_instance_transform(i, mm.get_instance_transform(k))
		mm.set_instance_transform(k, t)
		if mm.use_custom_data:
			var c := mm.get_instance_custom_data(i)
			mm.set_instance_custom_data(i, mm.get_instance_custom_data(k))
			mm.set_instance_custom_data(k, c)
