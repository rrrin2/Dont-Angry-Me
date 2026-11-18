extends Control
# SETTINGS + ABOUT (the credit lives only here).

var S := Vector2.ZERO
var toggles := {}
var reset_btn: Button
var reset_armed := false


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.65)
    Game.top_bar(self, "SETTINGS", S)
    var w := (S.x - 60) / 2.0
    var a := Game.panel(Rect2(20, 86, w, S.y - 106))
    add_child(a)
    Game.clabel(a, "SOUND & FEEDBACK", Rect2(0, 10, w, 46), 28, Game.C_GOLD)
    var defs := [["music", "MUSIC", "ui_sound"], ["sfx", "SOUND EFFECTS", "ui_star"], ["vibe", "VIBRATION", "ui_heart"]]
    for i in range(defs.size()):
        var d: Array = defs[i]
        var b := Game.button("", Color("#33475f"), Vector2(w - 60, 92), 24)
        b.position = Vector2(30, 70 + i * 106)
        b.add_child(Game.icon_rect(str(d[2]), Rect2(10, 8, 76, 76)))
        Game.llabel(b, str(d[1]), Rect2(100, 0, w - 330, 92), 26, Color.WHITE, 6)
        var sw := Panel.new()
        sw.name = "Sw"
        sw.position = Vector2(w - 60 - 140, 24)
        sw.size = Vector2(110, 44)
        sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
        b.add_child(sw)
        var sl := Game.clabel(sw, "", Rect2(0, 0, 110, 44), 22, Color.WHITE, 5)
        sl.name = "T"
        b.pressed.connect(_toggle.bind(str(d[0])))
        a.add_child(b)
        toggles[d[0]] = b
    reset_btn = Game.button("RESET ALL PROGRESS", Color("#7f2a2a"), Vector2(w - 60, 70), 22)
    reset_btn.position = Vector2(30, a.size.y - 90)
    reset_btn.pressed.connect(_reset)
    a.add_child(reset_btn)
    var ab := Game.panel(Rect2(40 + w, 86, w, S.y - 106))
    add_child(ab)
    Game.clabel(ab, "ABOUT", Rect2(0, 10, w, 46), 28, Game.C_GOLD)
    ab.add_child(Game.icon_rect("ui_profile", Rect2(w * 0.5 - 80, 62, 160, 160)))
    Game.clabel(ab, "Don't Angry Me!", Rect2(10, 228, w - 20, 50), 36, Game.C_PINK, 10)
    Game.clabel(ab, "Dhaka Couple Chaos", Rect2(10, 274, w - 20, 36), 24, Color.WHITE, 6)
    Game.clabel(ab, "An affectionate, chaotic Dhaka couple comedy. Only cartoon slapstick - nobody really gets hurt!", Rect2(30, 314, w - 60, 80), 19, Color(1, 0.92, 0.85), 4)
    Game.clabel(ab, "Version 2.0  -  Landscape Edition", Rect2(10, ab.size.y - 96, w - 20, 30), 17, Color(0.8, 0.8, 0.85), 4)
    Game.clabel(ab, "Developed by Yeamin Kabir", Rect2(10, ab.size.y - 62, w - 20, 40), 24, Color("#ff9ecb"), 6)
    _refresh()


func _toggle(key: String) -> void:
    Game.data[key] = not bool(Game.data[key])
    Game.save()
    if key == "music":
        Game.refresh_music()
    if key == "vibe" and bool(Game.data["vibe"]):
        Game.vibrate(80)
    _refresh()


func _refresh() -> void:
    for key in toggles.keys():
        var b: Button = toggles[key]
        var on := bool(Game.data[key])
        var sw: Panel = b.get_node("Sw")
        sw.add_theme_stylebox_override("panel", Game.style(Color("#27ae60") if on else Color("#6b6b78"), 22))
        var t: Label = sw.get_node("T")
        t.text = "ON" if on else "OFF"


func _reset() -> void:
    if not reset_armed:
        reset_armed = true
        reset_btn.text = "TAP AGAIN TO ERASE EVERYTHING"
        return
    reset_armed = false
    Game.reset_progress()
    reset_btn.text = "RESET ALL PROGRESS"
    Game.toast("Progress reset. Fresh start!", Color.WHITE)
    _refresh()


func ci_poke() -> void:
    _toggle("vibe")
    _toggle("vibe")
