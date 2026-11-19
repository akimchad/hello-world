class_name InputBuffer
extends RefCounted
## Per-fighter input history with an 8-frame press buffer.
## Each frame is a Dictionary: {"held": {btn: bool}, "pressed": {btn: bool}, "used": {btn: bool}}
## A press stays available for BUFFER frames until something consumes it, so
## inputs made during hitstop, startup or recovery still come out (dial-a-combo).

const BUFFER := 8
const BUTTONS := ["left", "right", "up", "down", "light", "heavy", "special", "block", "ult"]
const HISTORY := 32

var history: Array = []
var frame_index: int = 0


func _init() -> void:
	var empty := _blank()
	history.append(empty)


func _blank() -> Dictionary:
	var held := {}
	var pressed := {}
	for b in BUTTONS:
		held[b] = false
		pressed[b] = false
	return {"held": held, "pressed": pressed, "used": {}, "index": frame_index}


func push(held_now: Dictionary) -> void:
	frame_index += 1
	var prev: Dictionary = history[0]
	var f := _blank()
	var prev_held: Dictionary = prev["held"]
	for b in BUTTONS:
		var h: bool = held_now.get(b, false)
		f["held"][b] = h
		f["pressed"][b] = h and not prev_held.get(b, false)
	history.push_front(f)
	if history.size() > HISTORY:
		history.pop_back()


func clear() -> void:
	history.clear()
	history.append(_blank())


func held(b: String) -> bool:
	return history[0]["held"].get(b, false)


func current() -> Dictionary:
	return history[0]


## Finds the newest unconsumed press of b within window frames. Returns the frame or {}.
func find_press(b: String, window: int = BUFFER) -> Dictionary:
	var n := mini(window, history.size())
	for i in n:
		var f: Dictionary = history[i]
		if f["pressed"].get(b, false) and not f["used"].get(b, false):
			return f
	return {}


func peek(b: String, window: int = BUFFER) -> bool:
	return not find_press(b, window).is_empty()


## Consumes a buffered press; returns the frame it happened on (or {} if none).
func consume(b: String, window: int = BUFFER) -> Dictionary:
	var f := find_press(b, window)
	if not f.is_empty():
		f["used"][b] = true
	return f


## Two buttons pressed within `spread` frames of each other (both still unconsumed, newest within window).
func pair(a: String, b: String, spread: int = 3, window: int = BUFFER) -> bool:
	var fa := find_press(a, window)
	var fb := find_press(b, window)
	if fa.is_empty() or fb.is_empty():
		return false
	var ia: int = fa["index"]
	var ib: int = fb["index"]
	return absi(ia - ib) <= spread


func consume_pair(a: String, b: String, spread: int = 3, window: int = BUFFER) -> bool:
	if pair(a, b, spread, window):
		consume(a, window)
		consume(b, window)
		return true
	return false


## Direction held on a given frame, relative to facing: x = +1 forward / -1 back, y = +1 up / -1 down.
static func dir_of(f: Dictionary, facing: int) -> Vector2i:
	if f.is_empty():
		return Vector2i.ZERO
	var h: Dictionary = f["held"]
	var x := 0
	if h.get("right", false):
		x += 1
	if h.get("left", false):
		x -= 1
	var y := 0
	if h.get("up", false):
		y += 1
	if h.get("down", false):
		y -= 1
	return Vector2i(x * facing, y)
