extends Node2D
## Suelo pixel art dibujado por código. No contiene personajes ni reemplaza sprites.

@export var world_size := Vector2i(1600, 1000)


func _draw() -> void:
	var w := float(world_size.x)
	var h := float(world_size.y)
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color("4f783b"))

	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	# Mosaico de hierba con variaciones de 4x4 píxeles.
	for i in 1500:
		var x := float(rng.randi_range(0, world_size.x - 8))
		var y := float(rng.randi_range(0, world_size.y - 8))
		var shade := Color("5f8d47") if i % 3 else Color("416832")
		draw_rect(Rect2(x, y, 8.0, 4.0), shade)
		if i % 5 == 0:
			draw_rect(Rect2(x + 4.0, y - 4.0, 2.0, 4.0), Color("6e9b4c"))

	# Claro de tierra alrededor de la hoguera.
	var center := Vector2(800, 630)
	draw_circle(center, 160.0, Color("7c704b"))
	draw_circle(center, 142.0, Color("897b53"))
	for i in 90:
		var angle := rng.randf() * TAU
		var radius := rng.randf_range(20.0, 138.0)
		var p := center + Vector2(cos(angle), sin(angle)) * radius
		draw_rect(Rect2(round(p.x), round(p.y), 6.0, 4.0), Color("756845"))

	# Sendero de entrada desde el sur.
	for i in 58:
		var y := 1000.0 - float(i) * 6.2
		var x := 800.0 + sin(y * 0.012) * 34.0
		draw_circle(Vector2(x, y), 34.0, Color("75694a"))
		draw_circle(Vector2(x - 6.0, y), 22.0, Color("827451"))

	# Flores y piedrecitas dispersas.
	for i in 140:
		var p := Vector2(rng.randi_range(24, world_size.x - 24), rng.randi_range(24, world_size.y - 24))
		if p.distance_to(center) < 170.0:
			continue
		var kind := i % 4
		if kind == 0:
			draw_rect(Rect2(p.x, p.y, 2.0, 5.0), Color("315f34"))
			draw_rect(Rect2(p.x - 2.0, p.y - 2.0, 6.0, 3.0), Color("e8c96d"))
		elif kind == 1:
			draw_rect(Rect2(p.x, p.y, 5.0, 2.0), Color("c9ba93"))
		else:
			draw_rect(Rect2(p.x, p.y, 2.0, 5.0), Color("3e7438"))
			draw_rect(Rect2(p.x - 2.0, p.y, 6.0, 2.0), Color("3e7438"))

	# Pequeño estanque al oeste, con borde de barro y brillo pixelado.
	var pond := Vector2(280, 690)
	draw_circle(pond, 78.0, Color("6c6549"))
	draw_circle(pond, 68.0, Color("315e6d"))
	draw_circle(pond + Vector2(-8, -4), 56.0, Color("3d7480"))
	for i in 18:
		var x := pond.x + rng.randf_range(-46.0, 30.0)
		var y := pond.y + rng.randf_range(-42.0, 42.0)
		draw_rect(Rect2(x, y, 12.0, 2.0), Color("73a8a4"))
	for i in 10:
		var angle := float(i) / 10.0 * TAU
		var p := pond + Vector2(cos(angle), sin(angle)) * 71.0
		draw_rect(Rect2(p.x, p.y, 10.0, 4.0), Color("6d6545"))
