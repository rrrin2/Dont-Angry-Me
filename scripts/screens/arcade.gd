extends Control
# ARCADE: four 30-second mini-games.

const GAMES := [
    ["mosquito", "MOSQUITO BAT MAYHEM", "Zap the Dhaka mosquitoes! Golden ones = +5", "icon_bat", "#c08f12"],
    ["cha", "CHA CATCHER", "Catch the cha. Dodge Bou's flying slippers!", "icon_cha", "#a0522d"],
    ["pillow", "PILLOW POP", "Tap Jamai's face. NEVER tap angry Bou!", "icon_pillow", "#2f86c4"],
    ["reflex", "RICKSHAW REFLEX", "Wait for GREEN, then tap as fast as you can!", "icon_coin", "#25a065"],
]

var S := Vector2.ZERO
var game := ""
var state := "menu"
var bg_tex: Texture2D
var bg_rect := Rect2()
var time_left := 30.0
var score := 0
var lives := 3
var objs := []
var spawn_t := 0.0
var zaps := []
var tray_x := 0.0
var jam: Node2D
var holes := []
var pops := []
var light := "red"
var light_t := 0.0
var green_at := 0
var reflex_round := 0
var reflex_times := []
var hud: Label
var hud2: Label
var info: Label
var font: Font


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    font = ThemeDB.fallback_font
    Game.music("home")
    _menu()


func _clear() -> void:
    for c in get_children():
        c.queue_free()
    objs.clear()
    zaps.clear()
    pops.clear()
    hud = null
    jam = null


func _menu() -> void:
    _clear()
    state = "menu"
    game = ""
    bg_tex = Game.tex("bg_apartment")
    bg_rect = Game.cover_rect(bg_tex.get_size(), S)
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.02, 0.08, 0.55)
    dim.size = S
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(dim)
    Game.clabel(self, "ARCADE", Rect2(0, 110, S.x, 80), 64, Color("#ffd23f"), 14)
    for i in range(GAMES.size()):
        var g: Array = GAMES[i]
        var best := Game.get_best("arcade_" + str(g[0]))
        var t := Game.tile(str(g[1]), str(g[2]) + "\nBest: %d" % best, str(g[3]), Color(str(g[4])), Vector2(S.x - 40, 190))
        t.position = Vector2(20, 220 + i * 206)
        t.pressed.connect(_start.bind(i))
        add_child(t)
    Game.top_bar(self, "ARCADE", S)
    queue_redraw()


func _start(i: int) -> void:
    _clear()
    var g: Array = GAMES[i]
    game = g[0]
    state = "play"
    score = 0
    lives = 3
    time_left = 30.0
    spawn_t = 0.3
    var bgname := "bg_apartment"
    if game == "reflex":
        bgname = "bg_street"
    elif game == "pillow":
        bgname = "bg_rooftop"
    bg_tex = Game.tex(bgname)
    bg_rect = Game.cover_rect(bg_tex.get_size(), S)
    if game == "cha":
        tray_x = S.x * 0.5
        jam = Game.make_char("jamai", "idle", 260)
        jam.position = Vector2(tray_x, S.y - 30)
        add_child(jam)
    elif game == "pillow":
        holes.clear()
        var w := (S.x - 80) / 3.0
        for r in range(3):
            for c in range(3):
                holes.append(Vector2(40 + w * (c + 0.5), S.y * 0.32 + r * (w + 30) + w * 0.5))
    elif game == "reflex":
        reflex_round = 0
        reflex_times.clear()
        _reflex_wait()
    Game.top_bar(self, str(g[1]), S)
    hud = Game.label("0", 40, Color.WHITE, 10)
    hud.position = Vector2(20, 100)
    add_child(hud)
    hud2 = Game.label("", 36, Color("#ffd23f"), 10)
    hud2.position = Vector2(S.x - 200, 100)
    add_child(hud2)
    info = Game.clabel(self, str(g[2]), Rect2(20, 150, S.x - 40, 60), 22, Color(1, 0.95, 0.85), 6)
    var tw := info.create_tween()
    tw.tween_interval(2.5)
    tw.tween_property(info, "modulate:a", 0.0, 0.5)


func _process(delta: float) -> void:
    if state == "play":
        if game != "reflex":
            time_left -= delta
            if time_left <= 0.0:
                _end()
                return
        match game:
            "mosquito":
                _mosquito(delta)
            "cha":
                _cha(delta)
            "pillow":
                _pillow(delta)
            "reflex":
                _reflex(delta)
        if hud:
            hud.text = str(score) if game != "reflex" else "Round %d/5" % mini(reflex_round + 1, 5)
            if game == "reflex":
                hud2.text = ""
            elif game == "cha":
                hud2.text = "%ds  Lives %d" % [int(ceil(time_left)), lives]
            else:
                hud2.text = "%ds" % int(ceil(time_left))
    var keep := []
    for z in zaps:
        z["t"] = float(z["t"]) - delta
        if z["t"] > 0:
            keep.append(z)
    zaps = keep
    queue_redraw()


# ---------------- mosquito
func _mosquito(delta: float) -> void:
    spawn_t -= delta
    if spawn_t <= 0.0 and objs.size() < 9:
        spawn_t = randf_range(0.3, 0.7)
        var from_left := randf() < 0.5
        objs.append({"pos": Vector2(-30 if from_left else S.x + 30, randf_range(S.y * 0.25, S.y * 0.85)), "vel": Vector2(randf_range(120, 260) * (1 if from_left else -1), randf_range(-60, 60)), "ph": randf_range(0, TAU), "gold": randf() < 0.1})
    var keep := []
    for m in objs:
        m["ph"] = float(m["ph"]) + delta * 9.0
        var v: Vector2 = m["vel"]
        var p: Vector2 = m["pos"]
        p += v * delta + Vector2(0, sin(float(m["ph"])) * 90.0 * delta)
        m["pos"] = p
        if p.x > -60 and p.x < S.x + 60:
            keep.append(m)
    objs = keep


# ---------------- cha catcher
func _cha(delta: float) -> void:
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = randf_range(0.45, 0.8) * clampf(time_left / 30.0 + 0.4, 0.5, 1.2)
        var r := randf()
        var kind := "cha"
        if r < 0.3:
            kind = "slipper"
        elif r < 0.4:
            kind = "coin"
        objs.append({"kind": kind, "pos": Vector2(randf_range(50, S.x - 50), 160), "vy": randf_range(260, 420), "rot": 0.0})
    var catch_y := S.y - 300.0
    var keep := []
    for o in objs:
        var p: Vector2 = o["pos"]
        p.y += float(o["vy"]) * delta
        o["pos"] = p
        o["rot"] = float(o["rot"]) + delta * 4.0
        if p.y > catch_y - 30 and p.y < catch_y + 40 and absf(p.x - tray_x) < 95:
            match str(o["kind"]):
                "cha":
                    score += 1
                    Game.sfx("coin")
                    Game.float_text(self, "+1", p, Color("#ffd23f"), 30)
                "coin":
                    score += 3
                    Game.sfx("coin", 1.3)
                    Game.float_text(self, "+3", p, Color("#ffd23f"), 34)
                _:
                    lives -= 1
                    Game.sfx("bonk")
                    Game.vibrate(50)
                    Game.set_pose(jam, "hit")
                    var tw := create_tween()
                    tw.tween_interval(0.4)
                    tw.tween_callback(Game.set_pose.bind(jam, "idle"))
                    Game.float_text(self, "JUTA!", p, Color("#ff6b6b"), 40)
                    if lives <= 0:
                        _end()
                        return
            continue
        if p.y < S.y + 40:
            keep.append(o)
    objs = keep
    if jam:
        jam.position = Vector2(tray_x, S.y - 30)


# ---------------- pillow pop (whack-a-face)
func _pillow(delta: float) -> void:
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = randf_range(0.35, 0.7) * clampf(time_left / 30.0 + 0.5, 0.6, 1.3)
        var open_holes := []
        for i in range(holes.size()):
            var used := false
            for pp in pops:
                if int(pp["hole"]) == i:
                    used = true
            if not used:
                open_holes.append(i)
        if open_holes.size() > 0:
            var r := randf()
            var face := "jamai"
            if r < 0.28:
                face = "bou"
            elif r < 0.36:
                face = "gold"
            pops.append({"hole": open_holes.pick_random(), "face": face, "t": 0.0, "life": randf_range(0.8, 1.3), "hit": false})
    var keep := []
    for pp in pops:
        pp["t"] = float(pp["t"]) + delta
        if float(pp["t"]) < float(pp["life"]):
            keep.append(pp)
    pops = keep


# ---------------- rickshaw reflex
func _reflex_wait() -> void:
    light = "red"
    light_t = randf_range(1.4, 3.6)


func _reflex(delta: float) -> void:
    if light == "red":
        light_t -= delta
        if light_t <= 0.0:
            light = "green"
            green_at = Time.get_ticks_msec()
            Game.sfx("pop")
    elif light == "result":
        light_t -= delta
        if light_t <= 0.0:
            if reflex_round >= 5:
                var total := 0
                for t in reflex_times:
                    total += int(t)
                var avg := total / maxi(1, reflex_times.size())
                score = maxi(0, 1000 - avg)
                _end()
            else:
                _reflex_wait()


func _gui_input(event) -> void:
    if state != "play":
        return
    if event is InputEventMouseMotion and game == "cha":
        tray_x = clampf(event.position.x, 70, S.x - 70)
        return
    if not (event is InputEventMouseButton):
        return
    if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
        return
    var p: Vector2 = event.position
    if p.y < 96:
        return
    match game:
        "mosquito":
            _tap_mosquito(p)
        "cha":
            tray_x = clampf(p.x, 70, S.x - 70)
        "pillow":
            _tap_pillow(p)
        "reflex":
            _tap_reflex()


func _tap_mosquito(p: Vector2) -> void:
    var best = null
    for m in objs:
        if p.distance_to(m["pos"]) < 70:
            best = m
    if best == null:
        Game.sfx("miss")
        return
    objs.erase(best)
    var pts := 5 if best["gold"] else 1
    score += pts
    zaps.append({"pos": best["pos"], "t": 0.2})
    Game.sfx("zap")
    Game.vibrate(15)
    Game.burst(self, best["pos"], Color(0.6, 0.9, 1), 8, "")
    Game.float_text(self, "ZAP +%d" % pts, best["pos"], Color("#7fdbff"), 30)


func _tap_pillow(p: Vector2) -> void:
    var w := (S.x - 80) / 3.0
    for pp in pops:
        if pp["hit"]:
            continue
        var c: Vector2 = holes[int(pp["hole"])]
        if p.distance_to(c) < w * 0.45:
            pp["hit"] = true
            pp["life"] = float(pp["t"]) + 0.25
            if pp["face"] == "bou":
                score = maxi(0, score - 3)
                Game.sfx("lose")
                Game.vibrate(60)
                Game.float_text(self, "BOU IS ANGRY! -3", c, Color("#ff6b6b"), 34)
                Game.shake(self, 12, 0.25)
            else:
                var pts := 3 if pp["face"] == "gold" else 1
                score += pts
                Game.sfx("bonk")
                Game.burst(self, c, Color(1, 1, 1), 8, "icon_pillow")
                Game.float_text(self, "POP +%d" % pts, c, Color.WHITE, 34)
            return


func _tap_reflex() -> void:
    if light == "red":
        reflex_times.append(900)
        reflex_round += 1
        light = "result"
        light_t = 1.4
        Game.sfx("lose")
        Game.float_text(self, "TOO EARLY! +900 ms", Vector2(S.x * 0.5, S.y * 0.7), Color("#ff6b6b"), 38)
    elif light == "green":
        var ms := Time.get_ticks_msec() - green_at
        reflex_times.append(ms)
        reflex_round += 1
        light = "result"
        light_t = 1.4
        Game.sfx("coin")
        Game.float_text(self, "%d ms!" % ms, Vector2(S.x * 0.5, S.y * 0.7), Color("#7dff8a"), 48)


func _draw() -> void:
    if bg_tex:
        draw_texture_rect(bg_tex, bg_rect, false, Color(0.75, 0.72, 0.8) if state == "play" else Color(1, 1, 1))
    if state == "menu":
        return
    match game:
        "mosquito":
            for m in objs:
                _draw_mosquito(m["pos"], float(m["ph"]), bool(m["gold"]))
            for z in zaps:
                var c: Vector2 = z["pos"]
                for k in range(5):
                    var a := TAU * k / 5.0 + float(z["t"]) * 10.0
                    var mid := c + Vector2(cos(a), sin(a)) * 30.0 + Vector2(randf_range(-8, 8), randf_range(-8, 8))
                    draw_line(c, mid, Color(0.7, 0.95, 1), 4.0)
                    draw_line(mid, c + Vector2(cos(a), sin(a)) * 64.0, Color(1, 1, 0.6), 3.0)
        "cha":
            var cy := S.y - 300.0
            draw_rect(Rect2(tray_x - 95, cy, 190, 16), Color(0.75, 0.75, 0.8))
            draw_rect(Rect2(tray_x - 95, cy + 12, 190, 6), Color(0.45, 0.45, 0.5))
            for o in objs:
                var icon := "icon_cha"
                if o["kind"] == "slipper":
                    icon = "icon_slipper"
                elif o["kind"] == "coin":
                    icon = "icon_coin"
                var p: Vector2 = o["pos"]
                draw_set_transform(p, float(o["rot"]) if o["kind"] == "slipper" else 0.0, Vector2.ONE)
                draw_texture_rect(Game.tex(icon), Rect2(-48, -48, 96, 96), false)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        "pillow":
            var w := (S.x - 80) / 3.0
            for h in holes:
                var hc: Vector2 = h
                draw_rect(Rect2(hc.x - w * 0.45, hc.y - w * 0.45, w * 0.9, w * 0.9), Color(0.25, 0.18, 0.12))
                draw_rect(Rect2(hc.x - w * 0.4, hc.y - w * 0.4, w * 0.8, w * 0.8), Color(0.08, 0.06, 0.12))
            for pp in pops:
                var hc2: Vector2 = holes[int(pp["hole"])]
                var t: float = pp["t"]
                var life: float = pp["life"]
                var k := clampf(minf(t / 0.15, (life - t) / 0.15), 0.0, 1.0)
                var face := "face_jamai_shocked"
                if pp["face"] == "bou":
                    face = "face_bou_angry"
                elif pp["face"] == "gold":
                    face = "face_jamai_love"
                if pp["hit"]:
                    face = "face_jamai_worried"
                var sz := w * 0.78
                var rect := Rect2(hc2.x - sz * 0.5, hc2.y - sz * 0.5 + (1.0 - k) * sz * 0.5, sz, sz * k)
                draw_texture_rect(Game.tex(face), rect, false)
                if pp["face"] == "gold":
                    draw_rect(rect, Color(1, 0.85, 0.2), false, 5.0)
        "reflex":
            var cx := S.x * 0.5
            var cy2 := S.y * 0.42
            draw_rect(Rect2(cx - 90, cy2 - 230, 180, 460), Color(0.1, 0.1, 0.12))
            draw_rect(Rect2(cx - 12, cy2 + 230, 24, 300), Color(0.2, 0.2, 0.22))
            var red_on := light == "red"
            var green_on := light == "green"
            draw_circle(Vector2(cx, cy2 - 140), 62, Color(1, 0.15, 0.1) if red_on else Color(0.3, 0.08, 0.06))
            draw_circle(Vector2(cx, cy2), 62, Color(0.35, 0.3, 0.05))
            draw_circle(Vector2(cx, cy2 + 140), 62, Color(0.2, 1, 0.3) if green_on else Color(0.06, 0.25, 0.08))
            var msg := "WAIT..." if red_on else ("GO GO GO! TAP!" if green_on else "")
            draw_string(font, Vector2(0, S.y * 0.86), msg, HORIZONTAL_ALIGNMENT_CENTER, S.x, 48, Color.WHITE)


func _draw_mosquito(p: Vector2, ph: float, gold: bool) -> void:
    var body := Color(0.95, 0.8, 0.1) if gold else Color(0.15, 0.13, 0.12)
    var wing := Color(0.8, 0.9, 1.0, 0.55)
    var flap := absf(sin(ph * 3.0)) * 10.0 + 6.0
    draw_set_transform(p + Vector2(-8, -12), 0.0, Vector2(1.0, flap / 16.0))
    draw_circle(Vector2.ZERO, 16, wing)
    draw_set_transform(p + Vector2(8, -12), 0.0, Vector2(1.0, flap / 16.0))
    draw_circle(Vector2.ZERO, 16, wing)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    draw_circle(p, 10, body)
    draw_circle(p + Vector2(14, 0), 7, body)
    draw_line(p + Vector2(20, 0), p + Vector2(36, 4), body, 2.0)
    for k in range(3):
        draw_line(p + Vector2(-6 + k * 6, 6), p + Vector2(-12 + k * 8, 22), body, 2.0)
    draw_circle(p + Vector2(16, -2), 2.5, Color(1, 0.2, 0.2))


func _end() -> void:
    if state != "play":
        return
    state = "done"
    var key := "arcade_" + game
    var new_best := Game.set_best(key, score)
    var taka := score * 2 if game != "reflex" else score / 8
    Game.add_rewards(taka, 1 if new_best and score > 0 else 0, 0)
    Game.report("arcade", score)
    var all_best := true
    for g in GAMES:
        if Game.get_best("arcade_" + str(g[0])) <= 0:
            all_best = false
    if all_best:
        Game.unlock("arcade_master")
    var lines := ["Score: %d" % score, "Best: %d" % Game.get_best(key), "+%d Taka" % taka]
    if game == "reflex" and reflex_times.size() > 0:
        lines.insert(1, "Reaction times: " + ", ".join(PackedStringArray(reflex_times.map(func(t): return str(t)))) + " ms")
    if new_best:
        lines.append("NEW BEST SCORE!")
    var idx := 0
    for i in range(GAMES.size()):
        if GAMES[i][0] == game:
            idx = i
    Game.result_panel(self, S, "TIME'S UP!" if game != "reflex" else "RESULTS", lines, _start.bind(idx), true)


func on_back() -> bool:
    if state != "menu":
        _menu()
        return true
    return false


func ci_poke() -> void:
    _start(0)
    for i in range(10):
        _mosquito(0.1)
    if objs.size() > 0:
        _tap_mosquito(objs[0]["pos"])
    _start(1)
    for i in range(10):
        _cha(0.1)
    _start(2)
    for i in range(10):
        _pillow(0.1)
    if pops.size() > 0:
        _tap_pillow(holes[int(pops[0]["hole"])])
    _start(3)
    _tap_reflex()
    light = "green"
    _tap_reflex()
    reflex_round = 5
    light = "result"
    light_t = 0.0
    _reflex(0.1)
