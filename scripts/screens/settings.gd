extends Control
# SETTINGS + ABOUT (the credit lives only here).

var S := Vector2.ZERO
var music_btn: Button
var sfx_btn: Button
var vibe_btn: Button
var reset_btn: Button
var reset_armed := false


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.65)
    Game.top_bar(self, "SETTINGS", S)
    music_btn = _toggle_btn(130, _toggle.bind("music"))
    sfx_btn = _toggle_btn(240, _toggle.bind("sfx"))
    vibe_btn = _toggle_btn(350, _toggle.bind("vibe"))
    reset_btn = Game.button("RESET PROGRESS", Color("#7f2a2a"), Vector2(S.x - 80, 80), 24)
    reset_btn.position = Vector2(40, 470)
    reset_btn.pressed.connect(_reset)
    add_child(reset_btn)
    var p := Game.panel(Rect2(30, 590, S.x - 60, 420))
    add_child(p)
    Game.clabel(p, "ABOUT", Rect2(0, 16, S.x - 60, 50), 34, Color("#ffd23f"))
    Game.clabel(p, "Don't Angry Me!\nDhaka Couple Chaos", Rect2(10, 70, S.x - 80, 90), 30)
    Game.clabel(p, "An affectionate, chaotic Dhaka couple comedy. Only cartoon slapstick - nobody gets really hurt!", Rect2(20, 165, S.x - 100, 100), 22, Color(1, 0.92, 0.85))
    Game.clabel(p, "Version 1.0", Rect2(10, 275, S.x - 80, 40), 20, Color(0.8, 0.8, 0.85))
    Game.clabel(p, "Developed by Yeamin Kabir", Rect2(10, 320, S.x - 80, 50), 26, Color("#ff9ecb"))
    _refresh()


func _toggle_btn(y: float, cb: Callable) -> Button:
    var b := Game.button("", Color("#34495e"), Vector2(S.x - 80, 90), 28)
    b.position = Vector2(40, y)
    b.pressed.connect(cb)
    add_child(b)
    return b


func _toggle(key: String) -> void:
    Game.data[key] = not bool(Game.data[key])
    Game.save()
    if key == "music":
        Game.refresh_music()
    if key == "vibe" and bool(Game.data["vibe"]):
        Game.vibrate(80)
    _refresh()


func _refresh() -> void:
    music_btn.text = "MUSIC: " + ("ON" if bool(Game.data["music"]) else "OFF")
    sfx_btn.text = "SOUND EFFECTS: " + ("ON" if bool(Game.data["sfx"]) else "OFF")
    vibe_btn.text = "VIBRATION: " + ("ON" if bool(Game.data["vibe"]) else "OFF")


func _reset() -> void:
    if not reset_armed:
        reset_armed = true
        reset_btn.text = "TAP AGAIN TO ERASE EVERYTHING"
        return
    reset_armed = false
    Game.reset_progress()
    reset_btn.text = "RESET PROGRESS"
    Game.toast("Progress reset. Fresh start!", Color.WHITE)
    _refresh()


func ci_poke() -> void:
    _toggle("vibe")
    _toggle("vibe")
