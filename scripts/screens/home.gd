extends Control
# Main menu: Dhaka apartment, mood meters, all modes open from the start.

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.check_daily()
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.38)
    Game.top_bar(self, "", S, false)
    var chip := Game.button("  " + str(Game.data["name"]), Color("#6b3fa0"), Vector2(260, 64), 22)
    chip.position = Vector2(12, 14)
    chip.alignment = HORIZONTAL_ALIGNMENT_LEFT
    chip.clip_text = true
    chip.pressed.connect(Game.goto.bind("profile"))
    add_child(chip)

    var extra: float = max(0.0, S.y - 1280.0)
    var title := Game.clabel(self, "DON'T ANGRY ME!", Rect2(0, 96 + extra * 0.1, S.x, 76), 58, Color("#ff4d6d"), 14)
    title.pivot_offset = title.size * 0.5
    var wob := title.create_tween().set_loops()
    wob.tween_property(title, "scale", Vector2(1.04, 1.04), 0.7).set_trans(Tween.TRANS_SINE)
    wob.tween_property(title, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

    var feet := 452.0 + extra * 0.2
    bou = Game.make_char("bou", "idle", 270)
    bou.position = Vector2(S.x * 0.2, feet)
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", 262)
    jam.position = Vector2(S.x * 0.8, feet)
    add_child(jam)
    Game.idle_bob(jam, 0.03, 0.7)

    # Mood panel between the two characters
    var mp := Game.panel(Rect2(S.x * 0.33, 186 + extra * 0.15, S.x * 0.34, 250), Color(0.1, 0.04, 0.14, 0.8), 22)
    add_child(mp)
    var face := Game.icon_rect(Game.mood_face(), Rect2(mp.size.x * 0.5 - 55, 10, 110, 110))
    mp.add_child(face)
    Game.clabel(mp, Game.mood_text(), Rect2(4, 118, mp.size.x - 8, 34), 18, Color("#ffd23f"), 5)
    Game.clabel(mp, "RAG", Rect2(8, 152, 70, 28), 16, Color.WHITE, 4)
    Game.bar(mp, Rect2(70, 158, mp.size.x - 82, 18), Color("#e74c3c"), float(Game.data["rag"]))
    Game.clabel(mp, "SUS", Rect2(8, 190, 70, 28), 16, Color.WHITE, 4)
    Game.bar(mp, Rect2(70, 196, mp.size.x - 82, 18), Color("#9b59b6"), float(Game.data["suspicion"]))

    # Mode tiles
    var top := 470.0 + extra * 0.35
    var gap := 14.0
    var tw_w := (S.x - 3 * gap) / 2.0
    var th := 146.0
    var tiles := [
        ["bou", "BOU EDITION", "Story, taps, combos", "icon_slipper", "#d63a6a"],
        ["jamai", "JAMAI EDITION", "Excuses, choices, survive", "icon_sorry", "#2f86c4"],
        ["escape", "ESCAPE FROM BOU", "Dhaka endless run", "icon_jharu", "#e07b2a"],
        ["excuse", "EXCUSE ME, JAMAI!", "Ask, excuse, bonk", "icon_pillow", "#8a4fd0"],
        ["coop", "COUPLE CHAOS", "Team up on one phone", "icon_heart", "#25a065"],
        ["arcade", "ARCADE", "4 quick mini-games", "icon_bat", "#c08f12"],
    ]
    for i in range(tiles.size()):
        var d: Array = tiles[i]
        var b := Game.tile(d[1], d[2], d[3], Color(d[4]), Vector2(tw_w, th))
        b.position = Vector2(gap + (i % 2) * (tw_w + gap), top + int(i / 2) * (th + gap))
        b.pressed.connect(Game.goto.bind(d[0]))
        add_child(b)
        _pop_in(b, i * 0.05)
    var ky := top + 3 * (th + gap)
    var kb := Game.tile("COUPLE KOMBAT", "1v1 cartoon fight: vs CPU, 2 players, or 2 phones", "icon_star", Color("#b8202e"), Vector2(S.x - 2 * gap, 130))
    kb.position = Vector2(gap, ky)
    kb.pressed.connect(Game.goto.bind("kombat"))
    add_child(kb)
    _pop_in(kb, 0.3)

    var by: float = max(ky + 144.0, S.y - 108.0)
    var bw := (S.x - 5 * 10.0) / 4.0
    var small := [["APARTMENT", "apartment", "#a0522d"], ["WARDROBE", "profile", "#6b3fa0"], ["DAILY", "daily", "#e67e22"], ["SETTINGS", "settings", "#34495e"]]
    for i in range(small.size()):
        var s: Array = small[i]
        var b2 := Game.button(s[0], Color(s[2]), Vector2(bw, 92), 20)
        b2.position = Vector2(10 + i * (bw + 10), by)
        if s[1] == "daily":
            b2.pressed.connect(_open_daily)
            if Game.chest_ready():
                b2.text = "DAILY (!)"
        else:
            b2.pressed.connect(Game.goto.bind(s[1]))
        add_child(b2)


func _pop_in(c: Control, delay: float) -> void:
    c.scale = Vector2(0.6, 0.6)
    c.modulate.a = 0.0
    var tw := c.create_tween().set_parallel(true)
    tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
    tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


func _open_daily() -> void:
    Game.open_daily(self, S)


func _gui_input(event) -> void:
    if event is InputEventMouseButton and event.pressed:
        var p: Vector2 = event.position
        if p.distance_to(Game.char_center(bou)) < 110:
            Game.sfx("boing", 1.2)
            Game.set_pose(bou, "attack")
            Game.bubble(self, Game.BOU_BAD.pick_random(), Vector2(S.x * 0.3, 150), Color("#ffe3ec"), 1.6, 240)
            var tw := create_tween()
            tw.tween_interval(0.6)
            tw.tween_callback(Game.set_pose.bind(bou, "idle"))
        elif p.distance_to(Game.char_center(jam)) < 110:
            Game.sfx("boing", 0.8)
            Game.bubble(self, Game.JAMAI_LINES.pick_random(), Vector2(S.x * 0.7, 150), Color("#e3f2ff"), 1.6, 240)


func ci_poke() -> void:
    _open_daily()
