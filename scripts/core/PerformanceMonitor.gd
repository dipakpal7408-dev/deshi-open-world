extends CanvasLayer
## Lightweight HUD overlay displaying real-time FPS, draw calls, and memory usage
## to enforce V2 performance budgets (< 300 draw calls, < 200k visible triangles).

@onready var _stats_label: Label = %StatsLabel

var _accum_time: float = 0.0
const UPDATE_INTERVAL: float = 0.25


func _process(delta: float) -> void:
	_accum_time += delta
	if _accum_time < UPDATE_INTERVAL:
		return
	_accum_time = 0.0
	if _stats_label == null:
		return
	var fps: int = Engine.get_frames_per_second()
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var mem_mb: float = OS.get_static_memory_usage() / 1048576.0
	_stats_label.text = "FPS: %d | Draws: %d/300 | Tris: %d/200k | Objs: %d | Mem: %.1f MB" % [
		fps, draw_calls, primitives, objects, mem_mb
	]
