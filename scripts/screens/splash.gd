extends Control
# Title screen.

var S := Vector2.ZERO
var tap_label: Label
var ready_to_go := false


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.add_bg(self, "bg_apartment", S, 0.45)
    Game.music("home")
    var bou := Game.make_char("bou", "idle", 560)
    bou.position = Vector2(-260, S.y * 0.83)
    add_child(bou)
    var jam := Game.make_char("jamai", "idle", 540)
    jam.position = Vector2(S.x + 260, S.y * 0.83)
    add_child(jam)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position:x", S.x * 0.27, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(jam, "position:x", S.x * 0.74, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)
    Game.idle_bob(bou)
    Game.idle_bob(jam, 0.03, 0.7)
    var t1 := Game.clabel(self, "DON'T", Rect2(0, S.y * 0.08, S.x, 90), 74, Color("#ffffff"), 14)
    var t2 := Game.clabel(self, "ANGRY ME!", Rect2(0, S.y * 0.08 + 80, S.x, 110), 92, Color("#ff4d6d"), 16)
    var t3 := Game.clabel(self, "DHAKA COUPLE CHAOS", Rect2(0, S.y * 0.08 + 190, S.x, 50), 32, Color("#ffd23f"), 8)
    for l in [t1, t2, t3]:
        l.pivot_offset = l.size * 0.5
        l.scale = Vector2(0.2, 0.2)
    var tw2 := create_tween()
    tw2.tween_property(t1, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw2.tween_property(t2, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    tw2.tween_property(t3, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw2.tween_callback(_on_intro_done)
    var wob := t2.create_tween().set_loops()
    wob.tween_property(t2, "rotation", 0.04, 0.5).set_trans(Tween.TRANS_SINE)
    wob.tween_property(t2, "rotation", -0.04, 0.5).set_trans(Tween.TRANS_SINE)
    tap_label = Game.clabel(self, "TAP TO START", Rect2(0, S.y * 0.88, S.x, 60), 36, Color.WHITE, 10)
    tap_label.modulate.a = 0.0


func _on_intro_done() -> void:
    ready_to_go = true
    Game.sfx("boing")
    Game.bubble(self, "Ei je! Kothay chhile?!", Vector2(S.x * 0.27, S.y * 0.36), Color("#ffe3ec"), 2.5, 260)
    var blink := tap_label.create_tween().set_loops()
    blink.tween_property(tap_label, "modulate:a", 1.0, 0.5)
    blink.tween_property(tap_label, "modulate:a", 0.25, 0.5)


func _gui_input(event) -> void:
    if event is InputEventMouseButton and event.pressed and ready_to_go:
        ready_to_go = false
        Game.sfx("pop")
        Game.goto("home")
