class_name HudIconDraw
extends Control
## Lightweight procedural vector icon renderer for mobile/touch open-world HUD buttons.
## Zero external image assets; crisp at every scale/DPI.

@export var icon_name: StringName = &"jump":
	set(v):
		icon_name = v
		queue_redraw()

@export var icon_color: Color = Color(1.0, 0.90, 0.56, 0.96):
	set(v):
		icon_color = v
		queue_redraw()

@export var line_width: float = 2.4


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.36
	if r < 4.0:
		return
	var col := icon_color
	var lw := line_width

	match icon_name:
		&"jump":
			# Upward double chevron
			draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.15), c + Vector2(0, -r * 0.78), c + Vector2(r, r * 0.15)]), col, lw, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.72, r * 0.72), c + Vector2(0, 0), c + Vector2(r * 0.72, r * 0.72)]), col, lw * 0.85, true)
		&"sprint":
			# Forward double dash chevrons
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.65), c + Vector2(-r * 0.05, 0), c + Vector2(-r * 0.75, r * 0.65)]), col, lw, true)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.05, -r * 0.65), c + Vector2(r * 0.78, 0), c + Vector2(r * 0.05, r * 0.65)]), col, lw, true)
		&"crouch":
			# Downward tuck chevron + base line
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.45), c + Vector2(0, r * 0.32), c + Vector2(r * 0.85, -r * 0.45)]), col, lw, true)
			draw_line(c + Vector2(-r * 0.75, r * 0.7), c + Vector2(r * 0.75, r * 0.7), col, lw * 0.9, true)
		&"dor":
			# Grapple diamond + string tail
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.9), c + Vector2(r * 0.55, -r * 0.25), c + Vector2(0, r * 0.35), c + Vector2(-r * 0.55, -r * 0.25), c + Vector2(0, -r * 0.9)])
			draw_polyline(pts, col, lw, true)
			draw_line(c + Vector2(0, r * 0.35), c + Vector2(-r * 0.45, r * 0.95), col, lw * 0.85, true)
		&"glide":
			# Patang kite wing silhouette
			var pts := PackedVector2Array([c + Vector2(0, -r * 0.82), c + Vector2(r * 0.95, -r * 0.05), c + Vector2(0, r * 0.82), c + Vector2(-r * 0.95, -r * 0.05), c + Vector2(0, -r * 0.82)])
			draw_polyline(pts, col, lw, true)
			draw_line(c + Vector2(-r * 0.9, -r * 0.05), c + Vector2(r * 0.9, -r * 0.05), col, lw * 0.7, true)
			draw_line(c + Vector2(0, -r * 0.82), c + Vector2(0, r * 0.82), col, lw * 0.7, true)
		&"attack":
			# Impact starburst
			for i in range(6):
				var a := float(i) * TAU / 6.0 - PI * 0.5
				var p1 := c + Vector2(cos(a), sin(a)) * (r * 0.34)
				var p2 := c + Vector2(cos(a), sin(a)) * (r * 0.95)
				draw_line(p1, p2, col, lw, true)
			draw_circle(c, r * 0.26, col)
		&"dodge":
			# Swept arc dash
			draw_arc(c, r * 0.72, -PI * 0.85, PI * 0.35, 16, col, lw, true)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.15, r * 0.65), c + Vector2(r * 0.72, r * 0.58), c + Vector2(r * 0.56, r * 0.06)]), col, lw, true)
		&"horn":
			# Horn cone + sound waves
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.25), c + Vector2(-r * 0.2, -r * 0.25), c + Vector2(r * 0.28, -r * 0.7), c + Vector2(r * 0.28, r * 0.7), c + Vector2(-r * 0.2, r * 0.25), c + Vector2(-r * 0.8, r * 0.25), c + Vector2(-r * 0.8, -r * 0.25)]), col, lw * 0.9, true)
			draw_arc(c + Vector2(r * 0.28, 0), r * 0.42, -0.7, 0.7, 10, col, lw * 0.8, true)
			draw_arc(c + Vector2(r * 0.28, 0), r * 0.70, -0.75, 0.75, 12, col, lw * 0.75, true)
		&"brake":
			# Octagon stop ring + inner dot
			draw_arc(c, r * 0.78, 0.0, TAU, 8, col, lw, true)
			draw_line(c + Vector2(-r * 0.42, 0), c + Vector2(r * 0.42, 0), col, lw * 1.1, true)
		&"vehicle_enter":
			# Steering wheel icon
			draw_arc(c, r * 0.80, 0.0, TAU, 20, col, lw, true)
			draw_circle(c, r * 0.22, col)
			draw_line(c + Vector2(-r * 0.76, 0), c + Vector2(r * 0.76, 0), col, lw * 0.9, true)
			draw_line(c, c + Vector2(0, r * 0.76), col, lw * 0.9, true)
		&"vehicle_exit":
			# Door frame + outward arrow
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.1, -r * 0.78), c + Vector2(-r * 0.82, -r * 0.78), c + Vector2(-r * 0.82, r * 0.78), c + Vector2(-r * 0.1, r * 0.78)]), col, lw, true)
			draw_line(c + Vector2(-r * 0.2, 0), c + Vector2(r * 0.82, 0), col, lw, true)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.38, -r * 0.42), c + Vector2(r * 0.86, 0), c + Vector2(r * 0.38, r * 0.42)]), col, lw, true)
		_:
			# Generic interact hand/diamond ring
			draw_arc(c, r * 0.74, 0.0, TAU, 18, col, lw, true)
			draw_circle(c, r * 0.26, col)
