class_name SocketLink
extends DuelLink
## Two computers, through the relay in ../relay. It opens a room or joins one, and when the connection breaks it keeps trying to
## get its place back.
##
## More reasons in left: "unreachable", "code", "full", "busy", "silence".

signal room(code: String) ## Our place is there. The code is what the other one needs.

## The public relay. There is none yet, so the player has to give an address.
const RELAY := ""

const PING_EVERY := 5.0
const SILENCE := 16.0 ## Nothing heard for this long: the connection is dead, whatever it says itself.
const DIAL := 8.0
const KEEP_TRYING := 600.0 ## As long as the relay keeps the place.
const PER_FRAME := 24 ## Messages.

enum { IDLE, DIALING, ALONE, TOGETHER, AWAY, BROKEN, OVER }

var state := IDLE
var code := ""

var _url := ""
var _key := "" ## Opens our place again. Never shown.
var _socket: WebSocketPeer
var _greeted := false
var _for := 0.0 ## Seconds in this attempt.
var _heard := 0.0 ## Seconds since anything came in.
var _ping := 0.0
var _broken := 0.0 ## Seconds since the connection was lost.
var _tries := 0
var _wait := 0.0
var _closing := 0.0


## The address to use: from the command line, or the one built in, or "".
static func address() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--relay="):
			return a.trim_prefix("--relay=")
	return RELAY


## An address as somebody types it, made whole. "" when it cannot be one.
static func tidy(url: String) -> String:
	url = url.strip_edges()
	if url == "" or url.length() > 200 or url.contains(" "):
		return ""
	if not url.contains("://"):
		var near := url.begins_with("localhost") or url.begins_with("127.0.0.1")
		url = ("ws://" if near else "wss://") + url
	if not (url.begins_with("ws://") or url.begins_with("wss://")) or url.get_slice("://", 1) == "":
		return ""
	return url


## A code as somebody types it: "k7m 4qx" is K7M4QX. "" when it cannot be one.
static func tidy_code(text: String) -> String:
	var out := ""
	for c in text.to_upper():
		if c in "23456789ABCDEFGHJKMNPQRSTUVWXYZ":
			out += c
		elif not c in " -.":
			return ""
	return out if out.length() == 6 else ""


func start(url: String) -> void:
	_url = url
	_dial()


func join(url: String, code_: String) -> void:
	_url = url
	code = code_
	_dial()


func _dial() -> void:
	state = DIALING
	_greeted = false
	_for = 0.0
	_heard = 0.0
	_ping = 0.0
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_socket.outbound_buffer_size = 1 << 18
	_socket.max_queued_packets = 256
	if _socket.connect_to_url(_url) != OK:
		_socket = null
		_fail()


func send(d: Dictionary) -> void:
	if state == TOGETHER:
		_put("=" + JSON.stringify(d))


func _put(text: String) -> void:
	if _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(text)


func _process(dt: float) -> void:
	if state == OVER:
		_wind_up(dt)
		return
	if state == IDLE:
		return
	if _key != "" and state in [DIALING, BROKEN]:
		_broken += dt
		if _broken > KEEP_TRYING:
			_end("time")
			return
	if state == BROKEN:
		_wait -= dt
		if _wait <= 0.0:
			_dial()
		return
	_for += dt
	_heard += dt
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if _for > DIAL:
				_fail()
		WebSocketPeer.STATE_OPEN:
			if not _greeted:
				_greeted = true
				_heard = 0.0
				_put(JSON.stringify({"t": "back", "code": code, "key": _key} if _key != "" else {"t": "join", "code": code} if code != "" else {"t": "open"}))
			_ping -= dt
			if _ping <= 0.0:
				_ping = PING_EVERY
				_put('{"t":"ping"}')
			_listen()
			if state != OVER and state != BROKEN and _heard > SILENCE:
				_fail()
		WebSocketPeer.STATE_CLOSED:
			_listen() # what came in before it closed
			if state != OVER and state != BROKEN:
				_fail()


func _listen() -> void:
	for k in PER_FRAME:
		if _socket == null or state == OVER or _socket.get_available_packet_count() == 0:
			return
		_heard = 0.0
		var packet := _socket.get_packet()
		if packet.size() > DuelGuard.MAX_BYTES + 1 or not _socket.was_string_packet():
			_end("strange")
			return
		var text := packet.get_string_from_utf8()
		if text.begins_with("="):
			var d: Variant = DuelGuard.parse(text.substr(1))
			if d is Dictionary:
				if state == TOGETHER:
					message.emit(d)
			else:
				_end("strange")
		else:
			_obey(DuelGuard.parse(text))


## Words of the relay itself.
func _obey(d: Variant) -> void:
	if not d is Dictionary or not d.get("t") is String:
		_end("strange")
		return
	match d.t:
		"room":
			if not d.get("code") is String or tidy_code(d.code) != d.code or not DuelGuard.hex(d.get("key"), 16, 64):
				_end("strange")
				return
			var first := _key == ""
			code = d.code
			_key = d.key
			_broken = 0.0
			_tries = 0
			state = ALONE if first else AWAY
			if first:
				room.emit(code)
		"joined":
			state = TOGETHER
			joined.emit()
		"away":
			state = AWAY
			away.emit()
		"gone":
			_end("time" if d.get("why") == "time" else "left")
		"no":
			# with a key our place was there once, and is not any more
			var why: Variant = d.get("why")
			_end("time" if _key != "" and why is String and why == "code" else why if why is String and why in ["code", "full", "busy"] else "strange")


## This connection is no use any more.
func _fail() -> void:
	if _socket:
		_socket.close(-1)
		_socket = null
	if _key == "":
		_end("silence" if _greeted else "unreachable")
		return
	var news := state != DIALING
	state = BROKEN
	_tries += 1
	_wait = minf(5.0, 0.5 * _tries)
	if news:
		_broken = 0.0
		lost.emit()


func _end(why: String) -> void:
	if state == OVER:
		return
	state = OVER
	if _socket:
		_socket.close()
	left.emit(why)


## Says goodbye, and stays until that is out.
func close() -> void:
	if state != OVER:
		state = OVER
		_put('{"t":"leave"}')
	_closing = 1.0


func _wind_up(dt: float) -> void:
	if _socket:
		_socket.poll()
		if _closing > 0.0 and _closing < 0.8:
			_socket.close()
		if _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_socket = null
	if _closing > 0.0:
		_closing -= dt
		if _closing <= 0.0:
			queue_free()


## For the tests: as if the cable was pulled.
func pull_the_plug() -> void:
	if _socket:
		_socket.close(-1)
