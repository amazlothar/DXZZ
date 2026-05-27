extends Node2D

const TILE_SIZE := 16
const MAP_WIDTH := 30
const MAP_HEIGHT := 20
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PLAYER_ATTACK_DAMAGE := 15

@onready var player: CharacterBody2D = $Player
@onready var health_bar: ProgressBar = $HUD/HealthBar


func _ready() -> void:
	_setup_camera()
	_generate_map()
	_setup_player_sprite()
	_spawn_enemies()
	player.attack_area.body_entered.connect(_on_attack_hit)
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)


func _on_attack_hit(body: Node2D) -> void:
	if body is Enemy:
		body.take_damage(PLAYER_ATTACK_DAMAGE)


func _on_player_health_changed(current: int, max_health: int) -> void:
	health_bar.value = (float(current) / float(max_health)) * 100.0


func _on_player_died() -> void:
	get_tree().reload_current_scene()


func _spawn_enemies() -> void:
	var enemy_positions := [
		Vector2(80, 80),
		Vector2(200, 120),
		Vector2(350, 100),
		Vector2(150, 200),
		Vector2(300, 220),
	]
	for pos in enemy_positions:
		var enemy := ENEMY_SCENE.instantiate()
		enemy.position = pos
		add_child(enemy)


func _setup_camera() -> void:
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = MAP_WIDTH * TILE_SIZE
	camera.limit_bottom = MAP_HEIGHT * TILE_SIZE


func _generate_map() -> void:
	var ground_color := Color(0.36, 0.56, 0.30)
	var path_color := Color(0.62, 0.52, 0.37)
	var water_color := Color(0.25, 0.47, 0.65)
	var tree_trunk := Color(0.42, 0.30, 0.18)
	var tree_leaves := Color(0.20, 0.48, 0.18)
	var wall_color := Color(0.50, 0.42, 0.33)

	for x in range(MAP_WIDTH):
		for y in range(MAP_HEIGHT):
			var tile := ColorRect.new()
			tile.size = Vector2(TILE_SIZE, TILE_SIZE)
			tile.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			tile.color = ground_color
			add_child(tile)

	var path_positions := []
	for x in range(3, 27):
		path_positions.append(Vector2i(x, 10))
	for y in range(5, 15):
		path_positions.append(Vector2i(15, y))
	for pos in path_positions:
		var tile := ColorRect.new()
		tile.size = Vector2(TILE_SIZE, TILE_SIZE)
		tile.position = Vector2(pos.x * TILE_SIZE, pos.y * TILE_SIZE)
		tile.color = path_color
		add_child(tile)

	var water_tiles := [
		Vector2i(22, 3), Vector2i(23, 3), Vector2i(24, 3),
		Vector2i(22, 4), Vector2i(23, 4), Vector2i(24, 4), Vector2i(25, 4),
		Vector2i(23, 5), Vector2i(24, 5), Vector2i(25, 5),
		Vector2i(24, 6), Vector2i(25, 6),
	]
	for pos in water_tiles:
		var tile := ColorRect.new()
		tile.size = Vector2(TILE_SIZE, TILE_SIZE)
		tile.position = Vector2(pos.x * TILE_SIZE, pos.y * TILE_SIZE)
		tile.color = water_color
		var collider := StaticBody2D.new()
		collider.collision_layer = 8
		var col_shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(TILE_SIZE, TILE_SIZE)
		col_shape.shape = rect
		collider.add_child(col_shape)
		collider.position = Vector2(pos.x * TILE_SIZE + TILE_SIZE / 2.0, pos.y * TILE_SIZE + TILE_SIZE / 2.0)
		tile.name = "Water_%d_%d" % [pos.x, pos.y]
		add_child(tile)
		add_child(collider)

	var tree_positions := [
		Vector2i(2, 2), Vector2i(5, 3), Vector2i(8, 1), Vector2i(11, 4),
		Vector2i(1, 7), Vector2i(4, 12), Vector2i(7, 15), Vector2i(10, 17),
		Vector2i(18, 2), Vector2i(20, 6), Vector2i(26, 8),
		Vector2i(3, 17), Vector2i(6, 14), Vector2i(9, 16),
		Vector2i(25, 15), Vector2i(27, 17), Vector2i(22, 16),
		Vector2i(13, 2), Vector2i(17, 5),
	]
	for pos in tree_positions:
		var trunk := ColorRect.new()
		trunk.size = Vector2(4, 6)
		trunk.position = Vector2(pos.x * TILE_SIZE + 6, pos.y * TILE_SIZE + 6)
		trunk.color = tree_trunk
		trunk.z_index = 1
		add_child(trunk)

		var leaves := ColorRect.new()
		leaves.size = Vector2(12, 10)
		leaves.position = Vector2(pos.x * TILE_SIZE + 2, pos.y * TILE_SIZE)
		leaves.color = tree_leaves
		leaves.z_index = 1
		add_child(leaves)

		var collider := StaticBody2D.new()
		collider.collision_layer = 8
		var col_shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(12, 14)
		col_shape.shape = rect
		collider.add_child(col_shape)
		collider.position = Vector2(pos.x * TILE_SIZE + TILE_SIZE / 2.0, pos.y * TILE_SIZE + TILE_SIZE / 2.0)
		add_child(collider)

	for x in range(MAP_WIDTH):
		for y in [0, MAP_HEIGHT - 1]:
			var wall := ColorRect.new()
			wall.size = Vector2(TILE_SIZE, TILE_SIZE)
			wall.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			wall.color = wall_color
			wall.z_index = 1
			add_child(wall)
			var collider := StaticBody2D.new()
			collider.collision_layer = 8
			var col_shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(TILE_SIZE, TILE_SIZE)
			col_shape.shape = rect
			collider.add_child(col_shape)
			collider.position = Vector2(x * TILE_SIZE + TILE_SIZE / 2.0, y * TILE_SIZE + TILE_SIZE / 2.0)
			add_child(collider)

	for y in range(1, MAP_HEIGHT - 1):
		for x in [0, MAP_WIDTH - 1]:
			var wall := ColorRect.new()
			wall.size = Vector2(TILE_SIZE, TILE_SIZE)
			wall.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			wall.color = wall_color
			wall.z_index = 1
			add_child(wall)
			var collider := StaticBody2D.new()
			collider.collision_layer = 8
			var col_shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(TILE_SIZE, TILE_SIZE)
			col_shape.shape = rect
			collider.add_child(col_shape)
			collider.position = Vector2(x * TILE_SIZE + TILE_SIZE / 2.0, y * TILE_SIZE + TILE_SIZE / 2.0)
			add_child(collider)


func _setup_player_sprite() -> void:
	var sprite: Sprite2D = player.get_node("Sprite2D")
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	img.fill_rect(Rect2i(4, 8, 8, 6), Color(0.18, 0.20, 0.55))
	img.fill_rect(Rect2i(3, 14, 3, 2), Color(0.25, 0.22, 0.18))
	img.fill_rect(Rect2i(10, 14, 3, 2), Color(0.25, 0.22, 0.18))
	img.fill_rect(Rect2i(5, 4, 6, 5), Color(0.91, 0.76, 0.60))
	img.fill_rect(Rect2i(3, 8, 1, 3), Color(0.91, 0.76, 0.60))
	img.fill_rect(Rect2i(12, 8, 1, 3), Color(0.91, 0.76, 0.60))
	img.fill_rect(Rect2i(5, 2, 6, 3), Color(0.12, 0.12, 0.12))
	img.fill_rect(Rect2i(7, 1, 2, 2), Color(0.12, 0.12, 0.12))
	img.fill_rect(Rect2i(5, 6, 2, 1), Color(0.08, 0.08, 0.08))
	img.fill_rect(Rect2i(9, 6, 2, 1), Color(0.08, 0.08, 0.08))
	var texture := ImageTexture.create_from_image(img)
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
