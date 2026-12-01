extends SceneTree

func _initialize() -> void:
	call_deferred("_run_colossus_tests")

func _run_colossus_tests() -> void:
	var boss := SkyColossusController.new()
	root.add_child(boss)

	assert(boss.phase == "idle", "Colossus must begin idle.")
	assert(not boss.can_charge_tethers(), "Tethers must not be chargeable before the event.")
	boss.start_event()
	assert(boss.phase == "telegraph", "Event must begin with a telegraph phase.")
	assert(not boss.can_charge_tethers(), "Tethers must remain locked during telegraph.")

	boss.advance(10.1)
	assert(boss.phase == "pressure", "Telegraph must transition to pressure.")
	assert(boss.can_charge_tethers(), "Tethers must become active during pressure.")

	assert(not boss.charge_tether(0, "rain", 50.0), "Wrong tool must be rejected.")
	assert(boss.charge_tether(0, "wind", 50.0), "Wind tether must accept Wind.")
	assert(not boss.tether_active[0], "One charge must not finish a tether.")
	assert(boss.charge_tether(0, "wind", 50.0), "Wind tether must accept a second charge.")
	assert(boss.tether_active[0], "Wind tether must activate at 100 progress.")

	assert(boss.charge_tether(1, "rain", 50.0), "Rain tether must accept Rain.")
	assert(boss.charge_tether(1, "rain", 50.0), "Rain tether must complete.")
	assert(boss.charge_tether(2, "lightning", 50.0), "Lightning tether must accept Lightning.")
	assert(boss.charge_tether(2, "lightning", 50.0), "Lightning tether must complete.")

	assert(boss.all_tethers_complete(), "All three tethers must be complete.")
	assert(boss.defeated, "Colossus must be defeated when all tethers are complete.")
	assert(boss.phase == "resolution", "Defeat must enter resolution.")
	assert(not boss.charge_tether(0, "wind", 50.0), "Completed event must reject further tether charging.")

	var receiver := SkyColossusController.new()
	root.add_child(receiver)
	receiver.apply_network_state(boss.state_snapshot())
	assert(receiver.defeated, "Network snapshot must replicate defeat state.")
	assert(receiver.tether_active == boss.tether_active, "Network snapshot must replicate all tether states.")

	print("SKYJAM Sky Colossus: telegraph, pressure, three tool tethers, resolution and state replication passed.")
	boss.queue_free()
	receiver.queue_free()
	quit(0)
