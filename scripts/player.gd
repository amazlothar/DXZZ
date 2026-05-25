extends CharacterBody2D
class_name Player

signal health_changed(current: int, max: int)
signal mana_changed(current: int, max: int)
signal died

@export var max_health: int = 100
@export var max_mana: int = 50
@export var mana_regen_rate: float = 3.0
@export var speed: float = 60.0
@export var dash_speed: float = 180.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.5
@export var dash_mana_cost: int = 10
@export var attack_duration: float = 0.3
@export var heavy_attack_duration: float = 0.5
@export var heavy_attack_mana_cost: int = 15
@export var invincible_duration: float = 0.5

var current_health: int
var current_mana: int
var direction: Vector2 = Vector2.DOWN
var is_dashing: bool = false
var is_attacking: bool = false
var can_dash: bool = true
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var attack_timer: float = 0.0
var invincible_timer: float = 0.0
var mana_regen_timer: float = 0.0
var inventory: Inventory
var equipment: Equipment
var attack_damage_multiplier: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var attack_area: Area2D = $AttackArea
@onready var attack_collision: CollisionShape2D = $AttackArea/CollisionShape2D


func _ready() -> void:
	current_health = max_health
	current_mana = max_mana
	inventory = Inventory.new()
	inventory.add_item("healing_pill")
	inventory.add_item("mana_pill")
	inventory.add_item("iron_sword")
	inventory.add_item("jade_pendant")
	equipment = Equipment.new()
	attack_collision.disabled = true
	_setup_animations()


func _setup_animations() -> void:
	var lib: AnimationLibrary
	if anim_player.has_animation_library(""):
		lib = anim_player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		anim_player.add_animation_library("", lib)
	for anim_name in ["idle_down", "idle_up", "idle_left", "idle_right"]:
		var anim := Animation.new()
		anim.length = 0.8
		anim.loop_mode = Animation.LOOP_LINEAR
		var track_idx := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track_idx, "Sprite2D:position")
		anim.track_insert_key(track_idx, 0.0, Vector2.ZERO)
		anim.track_insert_key(track_idx, 0.4, Vector2(0, -1))
		lib.add_animation(anim_name, anim)
	for anim_name in ["run_down", "run_up", "run_left", "run_right"]:
		var anim := Animation.new()
		anim.length = 0.4
		anim.loop_mode = Animation.LOOP_LINEAR
		var track_idx := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track_idx, "Sprite2D:position")
		anim.track_insert_key(track_idx, 0.0, Vector2.ZERO)
		anim.track_insert_key(track_idx, 0.1, Vector2(-1, -1))
		anim.track_insert_key(track_idx, 0.2, Vector2.ZERO)
		anim.track_insert_key(track_idx, 0.3, Vector2(1, -1))
		lib.add_animation(anim_name, anim)
	var attack_anim := Animation.new()
	attack_anim.length = 0.3
	var scale_track := attack_anim.add_track(Animation.TYPE_VALUE)
	attack_anim.track_set_path(scale_track, "Sprite2D:scale")
	attack_anim.track_insert_key(scale_track, 0.0, Vector2.ONE)
	attack_anim.track_insert_key(scale_track, 0.05, Vector2(1.2, 1.2))
	attack_anim.track_insert_key(scale_track, 0.15, Vector2(1.1, 1.1))
	attack_anim.track_insert_key(scale_track, 0.3, Vector2.ONE)
	lib.add_animation("attack", attack_anim)


func _physics_process(delta: float) -> void:
	if invincible_timer > 0.0:
		invincible_timer -= delta
		sprite.visible = fmod(invincible_timer, 0.1) < 0.05
		if invincible_timer <= 0.0:
			sprite.visible = true

	if current_mana < effective_max_mana:
		mana_regen_timer += delta
		var interval := 1.0 / mana_regen_rate
		if mana_regen_timer >= interval:
			mana_regen_timer -= interval
			current_mana = min(current_mana + 1, effective_max_mana)
			mana_changed.emit(current_mana, effective_max_mana)

	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0.0:
			is_attacking = false
			attack_collision.disabled = true
			attack_damage_multiplier = 1.0
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
			dash_cooldown_timer = dash_cooldown
		else:
			velocity = direction * dash_speed
			move_and_slide()
			return
	else:
		if dash_cooldown_timer > 0.0:
			dash_cooldown_timer -= delta
			can_dash = dash_cooldown_timer <= 0.0

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir != Vector2.ZERO:
		direction = input_dir.normalized()
		velocity = direction * speed
	else:
		velocity = Vector2.ZERO

	if Input.is_action_just_pressed("attack") and not is_attacking:
		_start_attack()
	elif Input.is_action_just_pressed("heavy_attack") and not is_attacking:
		_start_heavy_attack()
	elif Input.is_action_just_pressed("dash") and can_dash and not is_dashing:
		_start_dash()
	if Input.is_action_just_pressed("hotbar_1"):
		inventory.use_hotbar_item(0, self)
	if Input.is_action_just_pressed("hotbar_2"):
		inventory.use_hotbar_item(1, self)
	if Input.is_action_just_pressed("hotbar_3"):
		inventory.use_hotbar_item(2, self)
	if Input.is_action_just_pressed("hotbar_4"):
		inventory.use_hotbar_item(3, self)
	if Input.is_action_just_pressed("hotbar_5"):
		inventory.use_hotbar_item(4, self)

	_update_animation(input_dir)
	move_and_slide()


func take_damage(amount: int) -> void:
	if current_health <= 0:
		return
	if invincible_timer > 0.0:
		return
	current_health = max(current_health - amount, 0)
	invincible_timer = invincible_duration
	health_changed.emit(current_health, effective_max_health)
	if current_health == 0:
		died.emit()


func heal(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = min(current_health + amount, effective_max_health)
	health_changed.emit(current_health, effective_max_health)


func restore_mana(amount: int) -> void:
	if current_health <= 0:
		return
	current_mana = min(current_mana + amount, effective_max_mana)
	mana_changed.emit(current_mana, effective_max_mana)


var effective_max_health: int:
	get:
		return max_health + (equipment.get_defense_bonus() if equipment else 0)

var effective_max_mana: int:
	get:
		return max_mana + (equipment.get_mana_bonus() if equipment else 0)


func _start_attack() -> void:
	is_attacking = true
	attack_timer = attack_duration
	attack_damage_multiplier = 1.0
	attack_collision.disabled = false
	attack_area.position = direction * 10.0
	if anim_player:
		anim_player.play("attack")


func _start_heavy_attack() -> void:
	if current_mana < heavy_attack_mana_cost:
		return
	is_attacking = true
	attack_timer = heavy_attack_duration
	attack_damage_multiplier = 2.0
	attack_collision.disabled = false
	attack_area.position = direction * 12.0
	current_mana -= heavy_attack_mana_cost
	mana_changed.emit(current_mana, effective_max_mana)
	if anim_player:
		anim_player.play("attack")


func _start_dash() -> void:
	if current_mana < dash_mana_cost:
		return
	is_dashing = true
	can_dash = false
	dash_timer = dash_duration
	current_mana -= dash_mana_cost
	mana_changed.emit(current_mana, effective_max_mana)


func _update_animation(input_dir: Vector2) -> void:
	if not anim_player:
		return
	if is_attacking:
		return
	if input_dir != Vector2.ZERO:
		if abs(direction.x) > abs(direction.y):
			anim_player.play("run_right" if direction.x > 0 else "run_left")
		else:
			anim_player.play("run_down" if direction.y > 0 else "run_up")
	else:
		if abs(direction.x) > abs(direction.y):
			anim_player.play("idle_right" if direction.x > 0 else "idle_left")
		else:
			anim_player.play("idle_down" if direction.y > 0 else "idle_up")
