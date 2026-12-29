class_name WeatherFx
extends RefCounted
## Configures and updates Bird Island's CPUParticles2D weather emitter for clear/rain/snow (Section 12).


static func apply(emitter: CPUParticles2D, weather: String) -> void:
	if emitter == null:
		return
	emitter.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emitter.emission_rect_extents = Vector2(float(Config.VIEW_W) * 0.6, 8.0)
	emitter.z_index = 500
	match weather:
		"rain":
			emitter.emitting = true
			emitter.amount = 65
			emitter.lifetime = 0.9
			emitter.direction = Vector2(-0.25, 1.0)
			emitter.spread = 4.0
			emitter.initial_velocity_min = 210.0
			emitter.initial_velocity_max = 260.0
			emitter.gravity = Vector2.ZERO
			emitter.scale_amount_min = 1.5
			emitter.scale_amount_max = 2.0
			emitter.color = Color("#B8DCFA", 0.72)
		"snow":
			emitter.emitting = true
			emitter.amount = 48
			emitter.lifetime = 3.2
			emitter.direction = Vector2(-0.15, 1.0)
			emitter.spread = 22.0
			emitter.initial_velocity_min = 26.0
			emitter.initial_velocity_max = 46.0
			emitter.gravity = Vector2(0.0, 6.0)
			emitter.scale_amount_min = 2.0
			emitter.scale_amount_max = 3.0
			emitter.color = Color("#F2F9FC", 0.85)
		_:
			emitter.emitting = false


static func follow_camera(emitter: CPUParticles2D, vp: Viewport) -> void:
	if emitter == null or vp == null:
		return
	var cam: Camera2D = vp.get_camera_2d()
	if cam != null:
		var center: Vector2 = cam.get_screen_center_position()
		emitter.global_position = Vector2(center.x, center.y - float(Config.VIEW_H) * 0.52)
