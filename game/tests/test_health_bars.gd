extends "res://tests/test_case.gd"
## Player and enemy health bars.

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func run() -> void:
	var run_scene: Run = open_run(1)
	await ticks(4)
	var p: Player = current_scene.get_node("Player")
	var hud: HealthBar = current_scene.get_node("PlayerHud/HealthBar")
	var w: UndeadWarrior = run_scene.room.get_node("Enemies/WarriorGuard")
	var bar: HealthBar = w.get_node("HealthBar")
	var other: HealthBar = run_scene.room.get_node("Enemies/WarriorShaft/HealthBar")
	check("player bar shown and full at start", hud.visible and hud.get_fill_width() == 120, str(hud.get_fill_width()))
	check("enemy bars hidden at full health", not bar.visible and not other.visible, "ok")
	w.health.take_damage(30)
	check("hit shows only that enemy's bar", bar.visible and not other.visible and bar.get_fill_width() == 12, str(bar.get_fill_width()))
	await ticks(10)
	check("lost health lingers", bar._lost_ratio == 1.0, str(bar._lost_ratio))
	await ticks(60)
	check("then drains to the real value", is_equal_approx(bar._lost_ratio, 0.5), str(bar._lost_ratio))
	w.health.take_damage(29)
	check("a sliver of health still shows", bar.get_fill_width() >= 1, str(bar.get_fill_width()))
	w.health.take_damage(5)
	check("empty when defeated", bar.get_fill_width() == 0, "0")
	await ticks(90)
	check("bar leaves after defeat", not bar.visible, str(bar.visible))
	p.health.take_damage(50)
	check("player bar halves", hud.get_fill_width() == 60, str(hud.get_fill_width()))
	p.health.restore()
	check("restoring refills at once", hud.get_fill_width() == 120 and hud._lost_ratio == 1.0 and hud.visible, "ok")
