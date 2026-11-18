extends Control
# Landscape home: couple on the left, Excuse Me Jamai as the big first card, icon dock.

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.check_daily()
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.15)
    var shade := ColorRect.new()
    shade.color = Color(0.05, 0.02, 0.09, 0.55)
    shade.position = Vector2(S.x * 0.355, 70)
    shade.size = Vector2(S.x * 0.645, S.y - 70)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(shade)
    Game.top_bar(self, "", S, false)
    var chip := Game.button("", Color("#5b3590"), Vector2(300, 58), 22)
    chip.position = Vector2(12, 6)
    chip.add_child(Game.icon_rect("ui_profile", Rect2(4, 2, 54, 54)))
    Game.llabel(chip, str(Game.data["name"]), Rect2(64, 0, 226, 58), 22, Color.WHITE, 6)
    chip.pressed.connect(Game.goto.bind("wardrobe"))
    add_child(chip)

    var hero_w := S.x * 0.355
    var title := Game.clabel(self, "DON'T ANGRY ME!", Rect2(0, 78, hero_w, 60), 40, Game.C_PINK, 12)
    title.pivot_offset = title.size * 0.5
    var wob := title.create_tween().set_loops()
    wob.tween_property(title, "scale", Vector2(1.04, 1.04), 0.8).set_trans(Tween.TRANS_SINE)
    wob.tween_property(title, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
    var mp := Game.panel(Rect2(20, 142, hero_w - 40, 104), Color(0.08, 0.03, 0.12, 0.82), 20)
    add_child(mp)
    Game.clabel(mp, Game.mood_text(), Rect2(8, 4, mp.size.x - 16, 30), 20, Game.C_GOLD, 5)
    Game.llabel(mp, "RAG", Rect2(14, 38, 70, 26), 16, Color.WHITE, 4)
    Game.bar(mp, Rect2(80, 42, mp.size.x - 96, 18), Color("#e74c3c"), float(Game.data["rag"]))
    Game.llabel(mp, "SUSPICION", Rect2(14, 68, 90, 26), 14, Color.WHITE, 4)
    Game.bar(mp, Rect2(108, 72, mp.size.x - 124, 18), Color("#9b59b6"), float(Game.data["suspicion"]))
    var ch: float = minf(S.y - 280.0, 440.0)
    bou = Game.make_char("bou", "idle", ch)
    bou.position = Vector2(hero_w * 0.3, S.y - 14)
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", ch * 0.97)
    jam.position = Vector2(hero_w * 0.74, S.y - 14)
    Game.set_flip(jam, true)
    add_child(jam)
    Game.idle_bob(jam, 0.025, 0.7)

    var x0 := hero_w + 18.0
    var area_w := S.x - x0 - 18.0
    var gap := 14.0
    # big first card
    var main_card := Game.tile("EXCUSE ME, JAMAI!", "Bou's main game. Pick juta, jharu, balish or mosha bat and bonk Jamai's lame excuses. 5 story chapters!", "pw_juta", Color("#c23866"), Vector2(area_w, 170))
    main_card.position = Vector2(x0, 84)
    main_card.pressed.connect(Game.goto.bind("excuse"))
    add_child(main_card)
    var star := Game.icon_rect("ui_star", Rect2(x0 + area_w - 70, 92, 56, 56))
    add_child(star)
    var pulse := main_card.create_tween().set_loops()
    pulse.tween_property(main_card, "scale", Vector2(1.015, 1.015), 0.7).set_trans(Tween.TRANS_SINE)
    pulse.tween_property(main_card, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
    var cw := (area_w - gap) / 2.0
    var chh := 118.0
    var modes := [
        ["escape", "ESCAPE FROM BOU", "3-lane Dhaka runner", "jr_run", "#d9762a"],
        ["arcade", "ARCADE", "Hit-a-Jamai, Flappy, Cha", "fl_flap", "#a97a14"],
        ["kombat", "COUPLE KOMBAT", "CPU, 2 players, room code", "pw_bat", "#a7202f"],
        ["apartment", "OUR APARTMENT", "Funny quiet moments", "ui_home", "#6c3fa0"],
    ]
    for i in range(modes.size()):
        var m: Array = modes[i]
        var b := Game.tile(str(m[1]), str(m[2]), str(m[3]), Color(str(m[4])), Vector2(cw, chh))
        b.position = Vector2(x0 + (i % 2) * (cw + gap), 268 + int(i / 2) * (chh + gap))
        b.pressed.connect(Game.goto.bind(str(m[0])))
        add_child(b)
        _pop_in(b, i * 0.06)
    var dock_y := 268 + 2 * (chh + gap) + 4
    var dock := Game.panel(Rect2(x0, dock_y, area_w, S.y - dock_y - 12), Color(0.08, 0.03, 0.12, 0.78), 22)
    add_child(dock)
    var icons := [["ui_wardrobe", "WARDROBE", "wardrobe"], ["ui_chest", "DAILY", "daily"], ["ui_trophy", "AWARDS", "awards"], ["ui_gear", "SETTINGS", "settings"]]
    var isz := minf(dock.size.y - 12, 120.0)
    var step := area_w / icons.size()
    for i in range(icons.size()):
        var it: Array = icons[i]
        var ib := Game.icon_button(str(it[0]), Vector2(isz - 8, isz), str(it[1]))
        ib.position = Vector2(x0 + step * (i + 0.5) - (isz - 8) * 0.5, dock_y + 4)
        var act: String = it[2]
        if act == "daily":
            ib.pressed.connect(_daily)
        elif act == "awards":
            ib.pressed.connect(_awards)
        else:
            ib.pressed.connect(Game.goto.bind(act))
        add_child(ib)


func _pop_in(c: Control, delay: float) -> void:
    c.scale = Vector2(0.6, 0.6)
    c.modulate.a = 0.0
    var tw := c.create_tween().set_parallel(true)
    tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
    tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)


func _daily() -> void:
    Game.open_daily(self, S)


func _awards() -> void:
    Game.open_achievements(self, S)


func _gui_input(event) -> void:
    if event is InputEventMouseButton and event.pressed:
        var p: Vector2 = event.position
        if p.distance_to(Game.char_center(bou)) < 110:
            Game.sfx("boing", 1.2)
            Game.pose_then(bou, "talk", 1.2)
            Game.bubble(self, str(Game.BOU_BAD.pick_random()), Game.char_head(bou) + Vector2(40, -40), Color("#ffe3ec"), 1.6, 230)
        elif p.distance_to(Game.char_center(jam)) < 110:
            Game.sfx("boing", 0.8)
            Game.pose_then(jam, "talk", 1.2)
            Game.bubble(self, str(Game.JAMAI_LINES.pick_random()), Game.char_head(jam) + Vector2(0, -40), Color("#e3f2ff"), 1.6, 230)


func ci_poke() -> void:
    _daily()
    _awards()
