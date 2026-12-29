class_name SmokeTest
extends RefCounted
## End-to-end verification suite for Gone to the Birds (Section 21 P13).
## Validates Art keys, Db catalogs, 20 Bird Island seeds, Welcome Pack, Shipping Crate
## rollover payout, Field Guide discovery, and Save/Reload round-trip.


static func run_all() -> Dictionary:
	var errors: Array[String] = []

	# 1. Art placeholder textures (all 140 keys)
	var keys: Array[String] = Art.get_all_keys()
	for k: String in keys:
		var tex: Texture2D = Art.get_texture(k)
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			errors.append("Art texture failed: %s" % k)

	# 2. Db resource catalog completeness
	if Db.items.size() < 37:
		errors.append("Expected >=37 items, got %d" % Db.items.size())
	if Db.crops.size() < 3:
		errors.append("Expected >=3 crops, got %d" % Db.crops.size())
	if Db.critters.size() < 8:
		errors.append("Expected >=8 critters, got %d" % Db.critters.size())
	if Db.fish.size() < 4:
		errors.append("Expected >=4 fish, got %d" % Db.fish.size())
	if Db.npcs.size() < 5:
		errors.append("Expected >=5 npcs, got %d" % Db.npcs.size())
	if Db.tasks.size() < 11:
		errors.append("Expected >=11 tutorial tasks, got %d" % Db.tasks.size())

	# 3. 20-seed Bird Island geography & flood-fill verification
	var seed_rep: Dictionary = BirdIslandGenerator.verify_seeds(12345, Config.ISLAND_VERIFY_SEED_COUNT)
	if int(seed_rep["passed"]) != int(seed_rep["total"]):
		errors.append("Island seed validation failed: %s" % str(seed_rep["failures"]))

	# 4. Simulated New Game -> Intro -> Welcome Pack -> Crate Rollover -> Save/Load round-trip
	var prev_seed: int = Game.world_seed
	Game.world_seed = 42424
	GameClock.reset_for_new_game()
	Inventory.reset_all()
	SaveManager.reset_state()
	TaskManager.reset_for_new_game()

	GameClock.intro_completed = true
	Game.mom_intro_shown = true
	Game.welcome_pack_opened = true
	Inventory.grant_welcome_pack()
	if Inventory.coins != Config.WELCOME_PACK_COINS:
		errors.append("Welcome Pack coins mismatch: %d" % Inventory.coins)
	if not Inventory.has_item("turnip_seed", Config.WELCOME_PACK_SEEDS):
		errors.append("Welcome Pack turnip seeds missing")

	# Field Guide discovery + Shipping Crate payout on rollover
	Inventory.add_item("cherry", 2, false)
	if not Inventory.collection_log.has("cherry"):
		errors.append("Field Guide failed to log first discovery for cherry")
	Inventory.shipping_crate.append({"id": "cherry", "count": 2})
	var coins_before: int = Inventory.coins
	GameClock.check_rollover(true, 1)
	if Inventory.coins != coins_before + 60:
		errors.append("Expected +60 coins from 2 cherries, got delta %d" % (Inventory.coins - coins_before))

	# Save & Reload verification
	var saved_ok: bool = SaveManager.save_game()
	if not saved_ok:
		errors.append("SaveManager.save_game() returned false")
	else:
		var expected_coins: int = Inventory.coins
		Inventory.reset_all()
		var loaded_ok: bool = SaveManager.load_game()
		if not loaded_ok or Inventory.coins != expected_coins or Game.world_seed != 42424:
			errors.append("Save/Load round-trip mismatch")

	Game.world_seed = prev_seed
	return {
		"ok": errors.is_empty(),
		"art_keys": keys.size(),
		"seeds_passed": int(seed_rep["passed"]),
		"errors": errors,
	}
