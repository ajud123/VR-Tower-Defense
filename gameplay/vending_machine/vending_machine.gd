extends Node3D
## The card vending machine behind the bench. Pull the lever to buy a random
## card you don't own yet; it pops out of the slot and lands on the ground
## for the player to pick up. Every pull costs more than the last. Cards are
## a mid-game buy: the machine stays shut until wave `opens_at_wave` starts.
## Every card costs `price_step` more than the one before.

const MESSAGE_TIME_MSEC := 2500
## Each common in a row lowers the common weight by this much (6:3:1, then
## 5:3:1, 4:3:1, ...), down to MIN_COMMON_WEIGHT. A rare or epic resets it.
const GRACE_STEP := 1.0
const MIN_COMMON_WEIGHT := 1.0

@export var game: GameState
@export var station: CardStation
## The machine stays locked before this wave.
@export var opens_at_wave: int = 2
@export var price: int = 100
## How much the price goes up after each card.
@export var price_step: int = 100

@onready var _screen: Label3D = $Screen/Text
@onready var _output: Node3D = $Output
@onready var _display: Node3D = $Display

var _message_until: int = 0
var _commons_in_a_row: int = 0
var _base_price: int = 100
var _unlocked_announced: bool = false


func _ready() -> void:
	_base_price = price
	$Lever.pulled.connect(_on_lever_pulled)
	_build_display()


func _process(_delta: float) -> void:
	if not _unlocked_announced and is_open():
		_unlocked_announced = true
		Audio.play_3d("vending_unlock", global_position + Vector3.UP * 1.4)
	if Time.get_ticks_msec() < _message_until:
		return
	if not is_open():
		_screen.text = _closed_text()
		_screen.modulate = Color(1, 0.75, 0.4)
	elif game.upgrades.unowned_cards().is_empty():
		_screen.text = "SOLD OUT"
		_screen.modulate = Color(1, 0.75, 0.4)
	else:
		_screen.text = "RANDOM CARD\n%d gold\n\nPull the lever!" % price
		_screen.modulate = Color.WHITE if game.can_afford(price) else Color(1, 0.5, 0.45)


func _on_lever_pulled() -> void:
	if game.is_over:
		return
	if not is_open():
		Audio.play_3d("action_error", _screen.global_position)
		_say(_closed_text())
		return
	var choices := game.upgrades.unowned_cards()
	if choices.is_empty():
		Audio.play_3d("action_error", _screen.global_position)
		_say("SOLD OUT")
		return
	var cost_paid := price
	if not game.spend(price):
		Audio.play_3d("action_error", _screen.global_position)
		_say("NOT ENOUGH\nGOLD\n\n%d needed" % price)
		return
	price += price_step
	var card := _pick_weighted(choices)
	Audio.play_3d("vending_dispense", _output.global_position)
	_play_rarity_chime(card.rarity)
	# Pop it out of the slot towards the player.
	var view := station.spawn_card(card, _output.global_position, global_basis.z * 1.2 + Vector3.UP * 0.8)
	view.paid = cost_paid
	_say("YOU GOT\n%s!\n\n%s" % [card.title.to_upper(), Card.RARITY_NAMES[card.rarity].to_upper()])
	_build_display()


func _play_rarity_chime(rarity: Card.Rarity) -> void:
	var sound_id := "rarity_common"
	match rarity:
		Card.Rarity.RARE:
			sound_id = "rarity_rare"
		Card.Rarity.EPIC:
			sound_id = "rarity_epic"
	var at := _output.global_position + Vector3.UP * 0.5
	get_tree().create_timer(0.18).timeout.connect(func() -> void:
		Audio.play_3d(sound_id, at)
	)


## Refunds a card: steps the machine's price back down and refreshes the showcase display.
## A recycled common no longer counts towards the commons-in-a-row grace, so
## pulling and shredding commons can't farm rares.
func refund_card(card_view: CardView = null) -> void:
	price = maxi(price - price_step, _base_price)
	if card_view and card_view.card and card_view.card.rarity == Card.Rarity.COMMON:
		_commons_in_a_row = maxi(_commons_in_a_row - 1, 0)
	_build_display()


## Rolls a rarity (Card.RARITY_WEIGHTS, among rarities with cards left),
## then a random card of that rarity. Grace: every common in a row makes
## the next common less likely, until a rare or epic comes out.
func _pick_weighted(cards: Array[Card]) -> Card:
	var weights := {}
	for card in cards:
		weights[card.rarity] = _rarity_weight(card.rarity)
	var total := 0.0
	for rarity in weights:
		total += weights[rarity]
	var roll := randf() * total
	var picked: Card.Rarity = weights.keys().back()
	for rarity in weights:
		roll -= weights[rarity]
		if roll <= 0.0:
			picked = rarity
			break
	_commons_in_a_row = _commons_in_a_row + 1 if picked == Card.Rarity.COMMON else 0
	return cards.filter(func(card: Card) -> bool: return card.rarity == picked).pick_random()


func _rarity_weight(rarity: Card.Rarity) -> float:
	var weight: float = Card.RARITY_WEIGHTS[rarity]
	if rarity == Card.Rarity.COMMON:
		weight = maxf(weight - _commons_in_a_row * GRACE_STEP, MIN_COMMON_WEIGHT)
	return weight


func is_open() -> bool:
	return game.wave >= opens_at_wave


func _closed_text() -> String:
	return "CLOSED\n\nOpens at\nwave %d" % opens_at_wave


func _say(text: String) -> void:
	_screen.text = text
	_screen.modulate = Color(1, 0.9, 0.4)
	_message_until = Time.get_ticks_msec() + MESSAGE_TIME_MSEC


## Fills the window with the cards still for sale.
func _build_display() -> void:
	for child in _display.get_children():
		child.queue_free()
	var cards := game.upgrades.unowned_cards()
	for i in mini(cards.size(), 12):
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.07, 0.1, 0.006)
		var material := StandardMaterial3D.new()
		material.albedo_color = cards[i].color
		mesh.material = material
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = Vector3((i % 3 - 1) * 0.13, 0.27 - (i / 3) * 0.18, 0)
		instance.rotation.x = -0.15
		_display.add_child(instance)
