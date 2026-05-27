extends CharacterBody2D
class_name Enemy

@export var max_health: int = 30
@export var speed: float = 30.0
@export var damage: int = 10
@export var chase_range: float = 80.0
@export var attack_range: float = 16.0
@export var attack_cooldown: float = 1.0

var health: int
var direction: Vector2 = Vector2.DOWN
var player: Node2D
var is_dead: bool = false
var attack_timer: float = 0.0
va vr hurt_flash_timer: float = 0.0

var hp_bar: ProgressBar
var hp_bar_bg: ColorRectk
var hp_bar_fill: ColorRect

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	_setup_sprite()
	_setup_hp_bar()


func _physics_process(delta: float) -> void:
	if is_dead or not player or not is_inside_tree():
		return

	if not is_instance_valid(player):
		player = null
		return

	if hurt_flash_timer > 0.0:
		hurt_flash_timer -= delta
		sprite.modulate = Color.RED if fmod(hurt_flash_timer, 0.1) < 0.05 else Color.WHITE
		if hurt_flash_timer <= 0.0:
			sprite.modulate = Color.WHITE

	if attack_timer > 0.0:
		attack_timer -= delta

	var to_player := player.global_position - global_position
	var dist := to_player.length()

	if dist <= attack_range:
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			_try_attack_player()
	elif dist <= chase_range:
		direction = to_player.normalized()
		velocity = direction * speed
	else:
		velocity = Vector2.ZERO
		if randf() < 0.02:
			direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
			velocity = direction * speed * 0.3

	move_and_slide()


func take_damage(amount: int) -> void:
	if is_dead:
		return
	health -= amount
	hurt_flash_timer = 0.3
	_update_hp_bar()
	DamageNumber.create(amount, global_position, get_parent())
	if health <= 0:
		is_dead = true
		queue_free()


func _try_attack_player() -> void:
	if player and player.has_method("take_damage"):
		player.take_damage(damage)
		attack_timer = attack_cooldown


func _setup_hp_bar() -> void:
	hp_bar_bg = ColorRect.new()
	hp_bar_bg.size = Vector2(14, 2)
	hp_bar_bg.position = Vector2(-7, -4)
	hp_bar_bg.color = Color(0.2, 0.2, 0.2)
	hp_bar_bg.z_index = 5
	add_child(hp_bar_bg)

	hp_bar_fill = ColorRect.new()
	hp_bar_fill.size = Vector2(14, 2)
	hp_bar_fill.position = Vector2(-7, -4)
	hp_bar_fill.color = Color(0.8, 0.15, 0.15)
	hp_bar_fill.z_index = 6
	add_child(hp_bar_fill)


func _update_hp_bar() -> void:
	var ratio := float(health) / float(max_health)
	hp_bar_fill.size.x = 14.0 * ratio


func _setup_sprite() -> void:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	img.fill_rect(Rect2i(4, 8, 8, 6), Color(0.55, 0.15, 0.15))
	img.fill_rect(Rect2i(3, 14, 3, 2), Color(0.25, 0.22, 0.18))
	img.fill_rect(Rect2i(10, 14, 3, 2), Color(0.25, 0.22, 0.18))
	img.fill_rect(Rect2i(5, 4, 6, 5), Color(0.85, 0.70, 0.55))
	img.fill_rect(Rect2i(3, 8, 1, 3), Color(0.85, 0.70, 0.55))
	img.fill_rect(Rect2i(12, 8, 1, 3), Color(0.85, 0.70, 0.55))
	img.fill_rect(Rect2i(5, 2, 6, 3), Color(0.10, 0.10, 0.10))
	img.fill_rect(Rect2i(5, 6, 2, 1), Color(0.60, 0.10, 0.10))
	img.fill_rect(Rect2i(9, 6, 2, 1), Color(0.60, 0.10, 0.10))
	var texture := ImageTexture.create_from_image(img)
	sprite.z_index = 2
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
