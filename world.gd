extends Node2D
## Bosque de Kurihara — mundo de supervivencia top-down para Aiko Yukishiro.

@export var world_size := Vector2i(1600, 1000)
@export var tree_count := 46

const CAMPFIRE_POSITION := Vector2(800, 610)

@onready var ground = $Ground
@onready var world_items: Node2D = $WorldItems
@onready var player = $WorldItems/Aiko
@onready var resources_label: Label = $HUD/Panel/Box/Resources
@onready var note_label: Label = $HUD/Note

var rng := RandomNumberGenerator.new()
var collected := {"wood": 0, "berries": 0, "water": 0}
var _tree_positions: Array[Vector2] = []
var _tree_textures: Array[ImageTexture] = []
var _pickup_textures: Dictionary = {}


func _ready() -> void:
	rng.seed = 1907
	ground.world_size = world_size
	ground.queue_redraw()
	_setup_camera()
	_create_bounds()
	_build_textures()
	_create_campfire()
	_spawn_trees()
	_spawn_pickups()
	player.interaction_requested.connect(_on_player_interaction)
	player.rest_requested.connect(_on_player_rest)
	player.animation_missing.connect(_on_animation_missing)
	_update_hud()


func _setup_camera() -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world_size.x
	camera.limit_bottom = world_size.y


func _create_bounds() -> void:
	var thickness := 32.0
	_add_wall(Vector2(-thickness * 0.5, world_size.y * 0.5), Vector2(thickness, world_size.y * 2.0))
	_add_wall(Vector2(world_size.x + thickness * 0.5, world_size.y * 0.5), Vector2(thickness, world_size.y * 2.0))
	_add_wall(Vector2(world_size.x * 0.5, -thickness * 0.5), Vector2(world_size.x * 2.0, thickness))
	_add_wall(Vector2(world_size.x * 0.5, world_size.y + thickness * 0.5), Vector2(world_size.x * 2.0, thickness))


func _add_wall(center: Vector2, size: Vector2) -> void:
	var wall := StaticBody2D.new()
	wall.position = center
	wall.collision_layer = 1
	wall.collision_mask = 2
	var collision := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	collision.shape = rect
	wall.add_child(collision)
	add_child(wall)


func _build_textures() -> void:
	for variant in 3:
		_tree_textures.append(_make_tree_texture(variant))
	_pickup_textures["wood"] = _make_pickup_texture("wood")
	_pickup_textures["berries"] = _make_pickup_texture("berries")
	_pickup_textures["water"] = _make_pickup_texture("water")


func _spawn_trees() -> void:
	var attempts := 0
	while _tree_positions.size() < tree_count and attempts < 3000:
		attempts += 1
		var x := float(rng.randi_range(48, world_size.x - 48))
		var y := float(rng.randi_range(82, world_size.y - 46))
		var pos := Vector2(x, y)
		if pos.distance_to(Vector2(800, 635)) < 205.0:
			continue
		if pos.distance_to(Vector2(280, 690)) < 112.0:
			continue
		if y > 640.0 and absf(x - (800.0 + sin(y * 0.012) * 34.0)) < 58.0:
			continue
		var too_close := false
		for other in _tree_positions:
			if pos.distance_to(other) < 54.0:
				too_close = true
				break
		if too_close:
			continue
		_tree_positions.append(pos)
		_create_tree(pos, _tree_positions.size() - 1)


func _create_tree(pos: Vector2, index: int) -> void:
	var body := StaticBody2D.new()
	body.name = "Tree_%02d" % index
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 2

	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.5
	shape_node.shape = shape
	shape_node.position = Vector2(0, -2)
	body.add_child(shape_node)

	var sprite := Sprite2D.new()
	sprite.texture = _tree_textures[index % _tree_textures.size()]
	sprite.centered = false
	sprite.offset = Vector2(-28, -82)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body.add_child(sprite)
	world_items.add_child(body)


func _create_campfire() -> void:
	var fire := StaticBody2D.new()
	fire.name = "Campfire"
	fire.position = CAMPFIRE_POSITION
	fire.collision_layer = 1
	fire.collision_mask = 2
	fire.add_to_group("campfire")

	var shape_node := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	shape_node.shape = shape
	shape_node.position = Vector2(0, -4)
	fire.add_child(shape_node)

	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(_make_campfire_image())
	sprite.centered = false
	sprite.offset = Vector2(-17, -36)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fire.add_child(sprite)
	world_items.add_child(fire)


func _spawn_pickups() -> void:
	var spots := [
		["wood", Vector2(694, 652)],
		["wood", Vector2(900, 662)],
		["wood", Vector2(746, 736)],
		["wood", Vector2(876, 738)],
		["berries", Vector2(680, 588)],
		["berries", Vector2(922, 584)],
		["berries", Vector2(842, 760)],
		["water", Vector2(858, 548)],
		["water", Vector2(704, 704)],
	]
	var counter := 0
	for entry in spots:
		counter += 1
		var node := Node2D.new()
		node.name = "Pickup_%s_%02d" % [entry[0], counter]
		node.position = entry[1]
		node.add_to_group("pickup")
		node.set_meta("kind", entry[0])
		var sprite := Sprite2D.new()
		sprite.texture = _pickup_textures[entry[0]]
		sprite.centered = false
		sprite.offset = Vector2(-9, -13)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.add_child(sprite)
		world_items.add_child(node)


func _on_player_interaction() -> void:
	var nearest: Node2D = null
	var best := 46.0
	for node in get_tree().get_nodes_in_group("pickup"):
		if not is_instance_valid(node):
			continue
		var distance := (node as Node2D).global_position.distance_to(player.global_position + Vector2(0, -12))
		if distance < best:
			best = distance
			nearest = node as Node2D
	if nearest == null:
		return
	var kind := String(nearest.get_meta("kind"))
	collected[kind] = int(collected.get(kind, 0)) + 1
	_update_hud()
	nearest.queue_free()


func _on_player_rest() -> void:
	if player.global_position.distance_to(CAMPFIRE_POSITION) < 78.0:
		note_label.text = "Descanso: falta la animación en la hoja, no se inventa."


func _on_animation_missing(animation_name: String) -> void:
	if animation_name == "walk_up":
		note_label.text = "Caminar arriba: sin fotogramas de espaldas en la hoja."
	elif animation_name == "rest":
		note_label.text = "Descansar: sin fotograma de descanso en la hoja."


func _update_hud() -> void:
	resources_label.text = "Madera %d   ·   Bayas %d   ·   Agua %d" % [
		collected["wood"], collected["berries"], collected["water"]
	]


# --------------------------------------------------------------------------
# Texturas pixel art generadas por código para el escenario (no para Aiko).
# --------------------------------------------------------------------------

func _make_tree_texture(variant: int) -> ImageTexture:
	var img := _blank_image(56, 84)
	# Sombra
	for y in range(73, 86):
		for x in range(12, 45):
			var dx := (x - 28.0) / 15.0
			var dy := (y - 79.0) / 5.2
			if dx * dx + dy * dy <= 1.0:
				_set_pixel(img, x, y, Color(0.06, 0.14, 0.09, 0.42))
	# Tronco
	_rect(img, 24, 54, 8, 29, Color("4a3223"))
	_rect(img, 24, 54, 3, 29, Color("352318"))
	_rect(img, 30, 54, 2, 27, Color("62452e"))
	_rect(img, 21, 79, 5, 3, Color("4a3223"))
	_rect(img, 30, 79, 5, 3, Color("3c281c"))

	var dark: Color = [Color("173a2b"), Color("183b2a"), Color("1b3f2b")][variant]
	var mid: Color = [Color("23573a"), Color("255b3c"), Color("285f3c")][variant]
	var light: Color = [Color("34714a"), Color("36754c"), Color("3a7a4e")][variant]
	var bright: Color = [Color("4f8b59"), Color("518e5b"), Color("57935e")][variant]
	_disk(img, 28, 39, 22, dark)
	_disk(img, 18, 34, 14, mid)
	_disk(img, 38, 35, 15, mid)
	_disk(img, 28, 24, 16, mid)
	_disk(img, 22, 24, 11, light)
	_disk(img, 35, 29, 11, light)
	_disk(img, 25, 20, 8, bright)
	_disk(img, 34, 25, 5, bright)
	_rect(img, 20, 30, 4, 3, light)
	_rect(img, 37, 39, 3, 3, light)
	_rect(img, 29, 42, 2, 4, dark)
	_rect(img, 14, 27, 3, 2, bright)
	# Borde inferior de la copa en bloques para conservar aspecto pixelado.
	_rect(img, 17, 51, 7, 4, dark)
	_rect(img, 36, 50, 6, 4, dark)
	return ImageTexture.create_from_image(img)


func _make_pickup_texture(kind: String) -> ImageTexture:
	var img := _blank_image(18, 18)
	if kind == "wood":
		_rect(img, 3, 10, 11, 4, Color("5b3c25"))
		_rect(img, 4, 8, 12, 4, Color("8b623a"))
		_rect(img, 6, 8, 7, 2, Color("b28753"))
		_rect(img, 5, 13, 8, 3, Color("6b472b"))
		_rect(img, 2, 8, 2, 4, Color("c19a66"))
		_rect(img, 14, 8, 2, 4, Color("c19a66"))
	elif kind == "berries":
		_disk(img, 9, 10, 6, Color("285f3b"))
		_disk(img, 7, 8, 4, Color("3d7b4b"))
		_rect(img, 5, 9, 3, 3, Color("d74e58"))
		_rect(img, 10, 7, 3, 3, Color("b9376d"))
		_rect(img, 12, 11, 2, 2, Color("e7655c"))
		_rect(img, 6, 12, 2, 2, Color("a83360"))
		_rect(img, 8, 4, 2, 3, Color("5f8d47"))
	else:
		_rect(img, 7, 3, 4, 3, Color("b6d9d8"))
		_rect(img, 6, 5, 6, 3, Color("5d9ea3"))
		_rect(img, 5, 7, 8, 8, Color("3d7f8b"))
		_rect(img, 6, 9, 3, 5, Color("86c6ca"))
		_rect(img, 11, 9, 2, 4, Color("2b5e6e"))
		_rect(img, 7, 14, 4, 2, Color("244e5c"))
	return ImageTexture.create_from_image(img)


func _make_campfire_image() -> Image:
	var img := _blank_image(34, 40)
	# Aro de piedras
	_disk(img, 17, 34, 13, Color("4a4639"))
	_disk(img, 17, 33, 10, Color("33291f"))
	for i in 7:
		var angle := float(i) / 7.0 * TAU
		_disk(img, 17 + int(cos(angle) * 10.0), 33 + int(sin(angle) * 3.5), 2, Color("777569"))
	# Leños
	_rect(img, 9, 28, 16, 4, Color("5a3a22"))
	_rect(img, 12, 25, 4, 9, Color("714827"))
	_rect(img, 18, 25, 4, 9, Color("4c2f1d"))
	# Llama en bloques
	_rect(img, 12, 20, 10, 9, Color("c95a23"))
	_rect(img, 14, 14, 7, 13, Color("e87a26"))
	_rect(img, 16, 8, 4, 13, Color("f2a535"))
	_rect(img, 17, 4, 2, 10, Color("f6c85a"))
	_rect(img, 11, 24, 3, 5, Color("d96527"))
	_rect(img, 20, 22, 3, 6, Color("e47a28"))
	_rect(img, 16, 17, 3, 7, Color("ffe08c"))
	_rect(img, 15, 30, 5, 2, Color("fdde70"))
	return img


func _blank_image(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _set_pixel(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, color)


func _rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + h)):
		for px in range(maxi(0, x), mini(img.get_width(), x + w)):
			img.set_pixel(px, py, color)


func _disk(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for y in range(cy - radius, cy + radius + 1):
		for x in range(cx - radius, cx + radius + 1):
			var dx := float(x - cx)
			var dy := float(y - cy)
			if dx * dx + dy * dy <= float(radius * radius):
				_set_pixel(img, x, y, color)
