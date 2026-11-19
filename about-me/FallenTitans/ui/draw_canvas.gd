class_name DrawCanvas
extends Control
## Tiny helper: a Control whose _draw() forwards to a Callable(canvas).

var draw_func: Callable = Callable()


func _init(f: Callable = Callable()) -> void:
	draw_func = f
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if draw_func.is_valid():
		draw_func.call(self)
