class_name PostFX
extends ColorRect
## Drives shaders/screen_post.gdshader: chromatic aberration flashes, speed
## lines, monochrome time-stop, Tsukuyomi nightmare, tints and white flashes.

const SHADER := preload("res://shaders/screen_post.gdshader")

var mat: ShaderMaterial
var aberration: float = 0.0
var speed_lines: float = 0.0
var flash_amount: float = 0.0
var flash_col: Color = Color.WHITE
var monochrome: float = 0.0
var monochrome_target: float = 0.0
var nightmare: float = 0.0
var nightmare_target: float = 0.0
var tint_color: Color = Color.WHITE
var tint: float = 0.0
var tint_target: float = 0.0
var _speed_pulse: float = 0.0
var _impact_frames: int = 0


func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE


func flash(amount: float, col: Color) -> void:
	flash_amount = maxf(flash_amount, amount)
	flash_col = col


func aberration_pulse(v: float) -> void:
	aberration = maxf(aberration, v)


func speed_lines_pulse(v: float) -> void:
	_speed_pulse = maxf(_speed_pulse, v)


## Anime impact frame: inverted high-contrast keyframe for a few frames.
func impact_frame(frames: int = 2) -> void:
	_impact_frames = maxi(_impact_frames, frames)


func reset_cinematic() -> void:
	monochrome_target = 0.0
	nightmare_target = 0.0
	tint_target = 0.0
	speed_lines = 0.0


func _process(delta: float) -> void:
	aberration = maxf(0.0, aberration - delta * 4.0)
	flash_amount = maxf(0.0, flash_amount - delta * 3.0)
	_speed_pulse = maxf(0.0, _speed_pulse - delta * 2.0)
	monochrome = move_toward(monochrome, monochrome_target, delta * 4.0)
	nightmare = move_toward(nightmare, nightmare_target, delta * 3.0)
	tint = move_toward(tint, tint_target, delta * 3.0)
	mat.set_shader_parameter("aberration", aberration)
	mat.set_shader_parameter("speed_lines", maxf(speed_lines, _speed_pulse))
	mat.set_shader_parameter("flash", flash_amount)
	mat.set_shader_parameter("flash_color", flash_col)
	mat.set_shader_parameter("monochrome", monochrome)
	mat.set_shader_parameter("nightmare", nightmare)
	mat.set_shader_parameter("tint_color", tint_color)
	mat.set_shader_parameter("tint_amount", tint)
	mat.set_shader_parameter("impact", 1.0 if _impact_frames > 0 else 0.0)
	if _impact_frames > 0:
		_impact_frames -= 1
