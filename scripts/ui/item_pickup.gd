extends Area2D

@export var item_id: String = "healing_pill"

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	_setup_sprite()
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		var data := ItemDatabase.get_item(item_id)
		if not data:
			return
		if body.inventory.add_item(item_id):
			queue_free()

func _setup_sprite() -> void:
	var img := Image.create(10, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var data := ItemDatabase.get_item(item_id)
	if data and data.type == ItemData.ItemType.CONSUMABLE:
		if data.effect_type == ItemData.ItemEffect.HEAL_HP:
			img.fill_rect(Rect2i(2, 4, 6, 3), Color(0.80, 0.15, 0.15))
			img.fill_rect(Rect2i(1, 7, 8, 4), Color(0.55, 0.45, 0.30))
		elif data.effect_type == ItemData.ItemEffect.HEAL_MANA:
			img.fill_rect(Rect2i(2, 4, 6, 3), Color(0.15, 0.30, 0.80))
			img.fill_rect(Rect2i(1, 7, 8, 4), Color(0.55, 0.45, 0.30))
		img.fill_rect(Rect2i(3, 5, 2, 1), Color(1.0, 1.0, 1.0))
	elif data and data.type == ItemData.ItemType.EQUIPMENT:
		img.fill_rect(Rect2i(3, 1, 4, 3), Color(0.72, 0.72, 0.78))
		img.fill_rect(Rect2i(4, 4, 2, 4), Color(0.72, 0.72, 0.78))
		img.fill_rect(Rect2i(2, 8, 6, 3), Color(0.50, 0.30, 0.12))
	var texture := ImageTexture.create_from_image(img)
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
