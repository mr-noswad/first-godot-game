
extends Node

# ============================================================
# EXPORTS & VARIABLES
# ============================================================

@export var mob_scene: PackedScene
@export var ammo_scene: PackedScene
@export var debug_mode: bool = false

@onready var healthbar = $HUD/HealthBar
@onready var ammo_spawns: Marker2D = $AmmoSpawns

var score: int = 0
var kill_count: int = 0
var mob_count: int = 0
var debug_mobs: Dictionary = {}

# ============================================================
# INITIALISATION
# ============================================================

func _ready() -> void:
	# Removes default mouse cursor
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

# ============================================================
# GAME MANAGEMENT
# ============================================================

func game_over() -> void:
	$ScoreTimer.stop()
	$MobTimer.stop()
	$HUD.show_game_over()
	$Music.stop()
	$DeathSound.play()


func new_game() -> void:
	# Initialise player health
	healthbar.init_health($Player.max_health)

	# Remove existing mobs
	get_tree().call_group("mobs", "queue_free")

	# Reset game variables
	score = 0
	kill_count = 0
	mob_count = 0

	# Reset HUD
	$HUD.update_score(score)
	$HUD.update_kill_count(kill_count)

	# Start player and game
	$Player.start($StartPosition.position)
	$StartTimer.start()

	$HUD.show_message("Get Ready")
	$Music.play()

	# Spawn debug mobs if debug mode is enabled
	spawn_debug_mobs()


# ============================================================
# MOB SPAWNING
# ============================================================

func spawn_debug_mobs() -> void:
	if not debug_mode:
		return

	var spawn_points = [$debug1, $debug2, $debug3]

	for spawn_point in spawn_points:
		spawn_debug_mob(spawn_point)

func spawn_debug_mob(spawn_point: Marker2D) -> void:
	var mob = mob_scene.instantiate()

	mob.set_health(kill_count)

	add_child(mob)
	mob.global_position = spawn_point.global_position

	debug_mobs[spawn_point] = mob

	mob.mob_death.connect(
		func():
			update_kill_count()
			debug_mobs.erase(spawn_point)
			spawn_debug_mob.call_deferred(spawn_point)
	)

func _on_mob_timer_timeout() -> void:
	# Prevent normal spawning during debug mode
	if debug_mode:
		return

	var mob = mob_scene.instantiate()
	mob_count += 1

	# Set mob properties
	mob.set_health(kill_count)
	mob.mob_number = mob_count

	LoggerGlobal.info(
		"Mob #" + str(mob.mob_number) + " spawned | ID: " + str(mob.get_instance_id())
	)

	# Choose a random location on Path2D
	var mob_spawn_location = $MobPath/MobSpawnLocation
	mob_spawn_location.progress_ratio = randf()

	# Set mob position
	mob.position = mob_spawn_location.position

	# Set direction perpendicular to the path
	var direction = mob_spawn_location.rotation + PI / 2

	# Add directional randomness
	direction += randf_range(-PI / 4, PI / 4)
	mob.rotation = direction

	# Set mob velocity
	
	var velocity = set_velocity_after_kill()
	mob.linear_velocity = velocity.rotated(direction)

	# Add mob to Main scene
	add_child(mob)

	# Connect mob death signal
	mob.mob_death.connect(update_kill_count)

func set_velocity_after_kill():
	if kill_count > 0 and kill_count % 10 == 0:
		var velocity = Vector2(randf_range(250.0, 350.0), 0.0)
		return velocity
	else:
		var velocity = Vector2(randf_range(150.0, 250.0), 0.0)
		return velocity
# ============================================================
# AMMO SPAWNING
# ============================================================

func spawn_ammo() -> void:
	var crate = ammo_scene.instantiate()
	get_parent().add_child(crate)

	crate.ammo_picked_up.connect(_on_ammo_picked_up)
	var spawn_points = ammo_spawns.get_children()
	var random_spawn = spawn_points.pick_random()

	print("Selected spawn: ", random_spawn.name)

	crate.global_position = random_spawn.global_position

func _on_ammo_picked_up() -> void:
	print("Ammo crate collected!")
# ============================================================
# PLAYER & BULLET MANAGEMENT
# ============================================================

func _on_player_shoot(Bullet, player_rotation, location, last_direction) -> void:
	var spawned_bullet = Bullet.instantiate()

	add_child(spawned_bullet)

	spawned_bullet.global_position = location
	spawned_bullet.rotation = player_rotation
	spawned_bullet.direction = last_direction


func update_player_health(new_health) -> void:
	healthbar.health = new_health


# ============================================================
# SCORE & KILL MANAGEMENT
# ============================================================

func _on_score_timer_timeout() -> void:
	score += 1
	$HUD.update_score(score)


func update_kill_count() -> void:
	kill_count += 1
	$HUD.update_kill_count(kill_count)

func _on_player_current_ammo_main(ammo: int) -> void:
	$HUD.update_ammo(ammo)

# ============================================================
# TIMER MANAGEMENT
# ============================================================

func _on_start_timer_timeout() -> void:
	$MobTimer.start()
	$ScoreTimer.start()


# ============================================================
# COLLISION LAYERS & MASKS
# ============================================================
#
# Layer = What this object IS / which layer it exists on.
# Mask  = What this object DETECTS / which layers it looks for.
#
# Think:
#   Layer = "I am here"
#   Mask  = "I am looking for these"
#
# ------------------------------------------------------------
# Object   | Type          | Layer | Mask
# ------------------------------------------------------------
# Player   | Area2D        |   1   |   2
# Mob      | RigidBody2D   |   2   |  1,4
# Bullet   | Area2D        |   4   |   2
# ------------------------------------------------------------
#
# Player:
#   Layer 1 = Player
#   Mask 2  = detects Mobs
#
# Mob:
#   Layer 2 = Mob
#   Mask 1  = detects Player
#   Mask 4  = detects Bullets
#
# Bullet:
#   Layer 4 = Bullet
#   Mask 2  = detects Mobs
#
# Example:
#   Bullet (Layer 4)
#       ↓
#   Bullet Mask includes 2
#       ↓
#   Mob (Layer 2)
#       ↓
#   Collision detected
#
# IMPORTANT:
#   Layer numbers are just categories.
#   The Layer and Mask do NOT need to match.
# ============================================================
