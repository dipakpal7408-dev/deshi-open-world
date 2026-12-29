extends CanvasLayer
## Lightweight HUD overlay displaying real-time FPS, frame time, draw calls, triangles,
## and memory usage to verify V2 mobile & PC budgets (< 300 draw calls, < 200k visible triangles).

@onready var _stats_label: Label = %StatsLabel

const UPDATE_INTERVAL: float = 0.25
var _accum_time: float = 0.0
var _fps_samples: int = 0
var _fps_sum: float = 0.0
var _min_fps: int = 999
var _last_snapshot: Dictionary = {}


func _process(delta: float) -> void:
	_accum_time += delta
	if _accum_time < UPDATE_INTERVAL:
		return
	var dt := _accum_time
	_accum_time = 0.0

	var fps: int = Engine.get_frames_per_second()
	if fps > 0:
		_fps_samples += 1
		_fps_sum += float(fps)
		_min_fps = mini(_min_fps, fps)
	var avg_fps: float = (_fps_sum / float(maxi(1, _fps_samples)))
	var frame_ms: float = (1000.0 / float(maxi(1, fps))) if fps > 0 else (dt * 1000.0)
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var mem_mb: float = OS.get_static_memory_usage() / 1048576.0

	_last_snapshot = {
		"fps": fps,
		"avg_fps": avg_fps,
		"min_fps": 0 if _min_fps == 999 else _min_fps,
		"frame_ms": frame_ms,
		"draw_calls": draw_calls,
		"triangles": primitives,
		"objects": objects,
		"memory_mb": mem_mb,
	}

	if _stats_label != null:
		_stats_label.text = "FPS: %d (avg %.0f | %.1fms) | Draws: %d/300 | Tris: %d/200k | Mem: %.1f MB" % [
			fps, avg_fps, frame_ms, draw_calls, primitives, mem_mb
		]


func get_metrics_snapshot() -> Dictionary:
	return _last_snapshot.duplicate()
