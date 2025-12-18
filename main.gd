extends Control

# Game Grid Refs
@onready var grid = $CenterContainer/VBoxContainer/GridContainer
@onready var top_label = $CenterContainer/VBoxContainer/MessageLabel

# Game Over Refs
@onready var game_over_screen = $GameOverScreen
@onready var result_label = $GameOverScreen/VBoxContainer/ResultLabel
@onready var restart_button = $GameOverScreen/VBoxContainer/RestartButton

# NEW: Title Screen Refs
@onready var title_screen = $TitleScreen
@onready var start_button = $TitleScreen/VBoxContainer/StartButton

var score = 0
var grid_size = 100
var game_active = false
var total_time = 30.0
var current_time = 0

# Difficulty
var min_diff = 0.05
var max_diff = 0.2
var diff_step = 0.01

func _ready():
	# Connect BOTH buttons
	restart_button.pressed.connect(_on_restart_pressed)
	start_button.pressed.connect(_on_start_pressed) # NEW
	
	# Initial UI State
	game_over_screen.visible = false
	title_screen.visible = true  # Show title
	top_label.text = ""          # Hide score/time initially
	
	# DO NOT call reset_game() here anymore! 
	# We wait for the player to click Start.

func _on_start_pressed():
	title_screen.visible = false
	reset_game()

func _process(delta):
	if game_active:
		current_time -= delta
		top_label.text = "Score: %d | Time: %d" % [score, int(ceil(current_time))]
		if current_time <= 0:
			game_over("TIME UP!")

func reset_game():
	score = 0
	current_time = total_time
	game_active = true
	
	# Ensure overlay is hidden when playing
	game_over_screen.visible = false
	
	start_level()

func start_level():
	# ... (Keep your existing start_level code exactly the same) ...
	# Just ensuring the code block is concise here:
	for child in grid.get_children(): child.queue_free()
	var difficulty = clamp(max_diff - (score * diff_step), min_diff, max_diff)
	var base_color = Color.from_hsv(randf(), randf_range(0.5, 1.0), randf_range(0.8, 1.0))
	var target_color = generate_target_color(base_color, difficulty)
	var winner_index = randi() % grid_size
	
	for i in range(grid_size):
		var square = ColorRect.new()
		var dynamic_size = (get_viewport_rect().size.y - 150) / 10
		square.custom_minimum_size = Vector2(dynamic_size, dynamic_size)
		
		if i == winner_index:
			square.color = target_color
			square.set_meta("is_winner", true) 
		else:
			square.color = base_color
			square.set_meta("is_winner", false)
			
		square.gui_input.connect(_on_square_input.bind(square))
		grid.add_child(square)

func _on_square_input(event: InputEvent, square: ColorRect):
	if not game_active: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if square.get_meta("is_winner"):
			score += 1
			start_level()
		else:
			highlight_correct_square()
			game_over("WRONG CHOICE!")

func generate_target_color(base: Color, diff: float) -> Color:
	var h = base.h
	var s = base.s
	var v = base.v
	if randf() > 0.5: s = s - diff if s > 0.5 else s + diff
	else: v = v - diff if v > 0.5 else v + diff
	return Color.from_hsv(h, clamp(s, 0, 1), clamp(v, 0, 1), 1)

func highlight_correct_square():
	# Loop through grid to find the winner
	for child in grid.get_children():
		if child.get_meta("is_winner"):
			# Create a visual border
			var border = ReferenceRect.new()
			border.editor_only = false # Make it visible in game
			border.border_color = Color.WHITE
			border.border_width = 4.0
			border.size = child.size # Match square size
			border.mouse_filter = Control.MOUSE_FILTER_IGNORE # Don't block clicks
			child.add_child(border)
			
			# Make it blink using a Tween
			var tween = create_tween()
			tween.set_loops() # Loop forever
			tween.tween_property(border, "modulate:a", 0.0, 0.2) # Fade out
			tween.tween_property(border, "modulate:a", 1.0, 0.2) # Fade in

func game_over(reason: String):
	game_active = false
	
	highlight_correct_square()
	await get_tree().create_timer(2.0).timeout
	
	# 3. SHOW THE OVERLAY instead of waiting
	result_label.text = reason + "\nFinal Score: " + str(score)
	game_over_screen.visible = true

# 4. NEW FUNCTION to handle the button click
func _on_restart_pressed():
	reset_game()
