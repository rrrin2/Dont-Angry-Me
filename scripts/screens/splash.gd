extends Control
# Title screen.

var S := Vector2.ZERO
var tap_label: Label
var ready_to_go := false


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.35)
    var bou := Game.make_char("bou", "idle", 470)
    bou.position = Vector2(-300, S.y - 20)
    add_child(bou)
    var jam := Game.make_char("jamai", "talk", 450)
    jam.position = Vector2(S.x + 300, S.y - 20)
    Game.set_flip(jam, true)
    add_child(jam)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position:x", S.x * 0.16, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(jam, "position:x", S.x * 0.84, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
    Game.idle_bob(bou)
    Game.idle_bob(jam, 0.025, 0.7)
    var t1 := Game.clabel(self, "DON'T ANGRY ME!", Rect2(0, S.y * 0.18, S.x, 130), 96, Game.C_PINK, 18)
    var t2 := Game.clabel(self, "DHAKA COUPLE CHAOS", Rect2(0, S.y * 0.18 + 120, S.x, 60), 36, Game.C_GOLD, 10)
    for l in [t1, t2]:
        l.pivot_offset = l.size * 0.5
        l.scale = Vector2(0.2, 0.2)
    var tw2 := create_tween()
    tw2.tween_property(t1, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    tw2.tween_property(t2, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw2.tween_callback(_on_intro_done)
    var wob := t1.create_tween().set_loops()
    wob.tween_property(t1, "rotation", 0.03, 0.6).set_trans(Tween.TRANS_SINE)
    wob.tween_property(t1, "rotation", -0.03, 0.6).set_trans(Tween.TRANS_SINE)
    tap_label = Game.clabel(self, "TAP TO START", Rect2(0, S.y * 0.7, S.x, 60), 36, Color.WHITE, 10)
    tap_label.modulate.a = 0.0


func _on_intro_done() -> void:
    ready_to_go = true
    Game.sfx("boing")
    Game.bubble(self, "Ei je! Kothay chhile?!", Vector2(S.x * 0.2, S.y * 0.2), Color("#ffe3ec"), 2.4, 260)
    var blink := tap_label.create_tween().set_loops()
    blink.tween_property(tap_label, "modulate:a", 1.0, 0.5)
    blink.tween_property(tap_label, "modulate:a", 0.25, 0.5)


func _gui_input(event) -> void:
    if event is InputEventMouseButton and event.pressed and ready_to_go:
        ready_to_go = false
        Game.sfx("pop")
        Game.goto("home")


func ci_poke() -> void:
    ready_to_go = false
