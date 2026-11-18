extends Control
# ARCADE: Hit-a-Jamai, Flappy Jamai, Cha Catcher.

const GAMES := [
    ["hit", "HIT-A-JAMAI", "Jamai pops up everywhere. Bonk him! Never hit Bou!", "hit_j2", "#c23866"],
    ["flappy", "FLAPPY JAMAI", "Fly through the rings over Dhaka rooftops to reach Bou", "fl_arrive", "#2878b8"],
    ["cha", "CHA CATCHER", "Catch the cha Bou throws. Dodge her juta and jharu!", "pw_cha", "#a0522d"],
]
const RINGS_TO_BOU := 20
const FLAPPY_MSGS := {3: "Bou is waiting...", 6: "She checked WhatsApp...", 9: "Last seen 2 minutes ago", 12: "Her mother is calling YOU", 15: "BRO... FLY FASTER!", 18: "You can see her balcony!"}

var S := Vector2.ZERO
var game := ""
var state := "menu"
var score := 0
var lives := 3
var time_left := 30.0
var hud: Label
var hud2: Label
# hit-a-jamai
var holes := []
var pops := []
var spawn_t := 0.0
# flappy
var fl_tex: Texture2D
var fl_w := 1280.0
var fl_h := 853.0
var fl_scroll := 0.0
var fly_y := 360.0
var fly_v := 0.0
var flyer: Sprite2D
var rings := []
var ring_gap := 0.0
var passed := 0
var bou_goal: Node2D
# cha catcher
var catcher: Node2D
var tray_x := 640.0
var drops := []
var thrower: Node2D
var throw_side := 0


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    _menu()


func _clear() -> void:
    for c in get_children():
        c.queue_free()
    holes.clear()
    pops.clear()
    rings.clear()
    drops.clear()
    hud = null
    flyer = null
    catcher = null
    thrower = null
    bou_goal = null


func _menu() -> void:
    _clear()
    state = "menu"
    game = ""
    Game.add_bg(self, "landscape_flappy", S, 0.45)
    Game.clabel(self, "ARCADE", Rect2(0, 76, S.x, 70), 58, Game.C_GOLD, 14)
    var w := (S.x - 80) / 3.0
    for i in range(GAMES.size()):
        var g: Array = GAMES[i]
        var b := Game.button("", Color(str(g[4])), Vector2(w, S.y - 250), 22)
        b.position = Vector2(20 + i * (w + 20), 160)
        b.add_child(Game.icon_rect(str(g[3]), Rect2(20, 14, w - 40, b.size.y * 0.5)))
        Game.clabel(b, str(g[1]), Rect2(10, b.size.y * 0.54, w - 20, 50), 30, Color.WHITE, 8)
        Game.clabel(b, str(g[2]), Rect2(16, b.size.y * 0.54 + 50, w - 32, 70), 18, Color(1, 0.94, 0.84), 4)
        Game.clabel(b, "Best: %d" % Game.get_best("arcade_" + str(g[0])), Rect2(10, b.size.y - 46, w - 20, 36), 20, Game.C_GOLD, 5)
        b.pressed.connect(_start.bind(str(g[0])))
        add_child(b)
    Game.top_bar(self, "ARCADE", S)
    queue_redraw()


func _start(g: String) -> void:
    _clear()
    game = g
    state = "play"
    score = 0
    lives = 3
    time_left = 30.0
    spawn_t = 0.4
    match g:
        "hit":
            Game.add_bg(self, "landscape_apartment", S, 0.35)
            var cols := 4
            var rw := (S.x - 160) / cols
            for r in range(2):
                for c in range(cols):
                    holes.append(Vector2(80 + rw * (c + 0.5), 330 + r * 220))
        "flappy":
            fl_tex = Game.tex("landscape_flappy")
            var ts := Vector2(1600, 1067)
            if fl_tex:
                ts = fl_tex.get_size()
            var sc: float = maxf(S.x / ts.x, S.y / ts.y)
            fl_w = ts.x * sc
            fl_h = ts.y * sc
            fl_scroll = 0.0
            fly_y = S.y * 0.45
            fly_v = 0.0
            passed = 0
            ring_gap = 300.0
            flyer = Sprite2D.new()
            flyer.texture = Game.tex("fl_glide")
            var fs := 150.0 / float(maxi(1, flyer.texture.get_height()))
            flyer.scale = Vector2(fs, fs)
            add_child(flyer)
        "cha":
            Game.add_bg(self, "landscape_rooftop", S, 0.1)
            tray_x = S.x * 0.5
            catcher = Game.make_char("jamai", "talk", 230)
            catcher.position = Vector2(tray_x, S.y - 20)
            add_child(catcher)
            thrower = Game.make_char("bou", "attack", 200)
            thrower.position = Vector2(S.x * 0.12, 330)
            add_child(thrower)
    Game.top_bar(self, str(_game_title(g)), S)
    hud = Game.label("", 34, Color.WHITE, 10)
    hud.position = Vector2(20, 76)
    add_child(hud)
    hud2 = Game.label("", 30, Game.C_GOLD, 8)
    hud2.position = Vector2(S.x - 300, 76)
    hud2.size = Vector2(280, 40)
    hud2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(hud2)
    var help := ""
    if g == "hit":
        help = "Tap Jamai when he pops up. Golden sunglasses Jamai = +3. Bou = -3!"
    elif g == "flappy":
        help = "Tap to flap. Fly through the centre of every ring. 3 crashes and you fall!"
    else:
        help = "Drag Jamai left and right. Cha = +1, coin = +3. Juta or jharu = lose a life."
    var info := Game.clabel(self, help, Rect2(S.x * 0.15, 124, S.x * 0.7, 50), 21, Color(1, 0.95, 0.85), 6)
    var tw := info.create_tween()
    tw.tween_interval(3.0)
    tw.tween_property(info, "modulate:a", 0.0, 0.5)


func _game_title(g: String) -> String:
    for x in GAMES:
        if x[0] == g:
            return str(x[1])
    return "ARCADE"


func _process(delta: float) -> void:
    if state == "play":
        match game:
            "hit":
                _hit_update(delta)
            "flappy":
                _flappy_update(delta)
            "cha":
                _cha_update(delta)
        if hud:
            if game == "flappy":
                hud.text = "Rings %d / %d" % [passed, RINGS_TO_BOU]
                hud2.text = "Lives %d" % lives
            elif game == "hit":
                hud.text = "Score %d" % score
                hud2.text = "%ds" % int(ceil(maxf(time_left, 0.0)))
            else:
                hud.text = "Score %d" % score
                hud2.text = "%ds   Lives %d" % [int(ceil(maxf(time_left, 0.0))), lives]
    queue_redraw()


# ================================================================ HIT-A-JAMAI
func _hit_update(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0:
        _end()
        return
    spawn_t -= delta
    if spawn_t <= 0.0:
        var pace := clampf(time_left / 30.0 + 0.35, 0.45, 1.2)
        spawn_t = randf_range(0.35, 0.65) * pace
        var free_holes := []
        for i in range(holes.size()):
            var used := false
            for pp in pops:
                if int(pp["hole"]) == i:
                    used = true
            if not used:
                free_holes.append(i)
        if not free_holes.is_empty():
            var r := randf()
            var face := "hit_j%d" % randi_range(1, 6)
            var kind := "jamai"
            if r < 0.22:
                face = "hit_b%d" % randi_range(1, 2)
                kind = "bou"
            elif face == "hit_j2":
                kind = "gold"
            pops.append({"hole": free_holes.pick_random(), "face": face, "kind": kind, "t": 0.0, "life": randf_range(0.8, 1.3) * pace + 0.25, "hit": false})
    var keep := []
    for pp in pops:
        pp["t"] = float(pp["t"]) + delta
        if float(pp["t"]) < float(pp["life"]):
            keep.append(pp)
    pops = keep


func _hit_tap(p: Vector2) -> void:
    for pp in pops:
        if pp["hit"]:
            continue
        var c: Vector2 = holes[int(pp["hole"])]
        if p.distance_to(c + Vector2(0, -60)) < 110:
            pp["hit"] = true
            pp["life"] = float(pp["t"]) + 0.25
            if pp["kind"] == "bou":
                score = maxi(0, score - 3)
                Game.sfx("lose")
                Game.vibrate(60)
                Game.float_text(self, "YOU HIT BOU?! -3", c + Vector2(0, -150), Color("#ff6b6b"), 34)
                Game.shake(self, 12, 0.25)
            else:
                var pts := 3 if pp["kind"] == "gold" else 1
                score += pts
                Game.sfx("bonk")
                Game.burst(self, c + Vector2(0, -60), Color(1, 1, 0.7), 8)
                Game.float_text(self, "%s +%d" % [str(["BONK!", "THAP!", "PAK!"].pick_random()), pts], c + Vector2(0, -150), Color.WHITE, 34)
            return
    Game.sfx("miss")


# ================================================================ FLAPPY JAMAI
func _flappy_update(delta: float) -> void:
    var spd := 300.0 + passed * 6.0
    fl_scroll += spd * delta
    fly_v += 1500.0 * delta
    fly_y += fly_v * delta
    var fx := S.x * 0.24
    if fly_v < -150.0:
        flyer.texture = Game.tex("fl_flap")
    elif fly_v > 420.0:
        flyer.texture = Game.tex("fl_drop")
    else:
        flyer.texture = Game.tex("fl_glide")
    flyer.position = Vector2(fx, fly_y)
    flyer.rotation = clampf(fly_v / 2400.0, -0.35, 0.45)
    if fly_y < 90.0 or fly_y > S.y - 30.0:
        _flap_crash("Too high!" if fly_y < 90.0 else "Into the rooftop!")
        return
    if bou_goal != null:
        bou_goal.position.x -= spd * delta
        if bou_goal.position.x < fx + 140.0:
            _flappy_arrive()
        return
    ring_gap -= spd * delta
    var total := passed + rings.size()
    if ring_gap <= 0.0 and total < RINGS_TO_BOU:
        ring_gap = maxf(330.0, 470.0 - passed * 6.0)
        rings.append({"x": S.x + 120.0, "y": randf_range(190.0, S.y - 150.0), "tex": "fl_ring%d" % randi_range(1, 3), "done": false})
    if total >= RINGS_TO_BOU and rings.is_empty() and bou_goal == null:
        bou_goal = Game.make_char("bou", "idle", 260)
        bou_goal.position = Vector2(S.x + 200, S.y - 40)
        Game.set_flip(bou_goal, true)
        add_child(bou_goal)
        Game.toast("There she is! Fly to Bou!", Color("#ff9ecb"))
    var keep := []
    for r in rings:
        r["x"] = float(r["x"]) - spd * delta
        if not r["done"] and float(r["x"]) <= fx:
            r["done"] = true
            if absf(fly_y - float(r["y"])) < 62.0:
                passed += 1
                score = passed
                Game.sfx("coin", 1.2)
                Game.burst(self, Vector2(fx, float(r["y"])), Color(1, 0.9, 0.4), 8)
                if FLAPPY_MSGS.has(passed):
                    Game.toast(str(FLAPPY_MSGS[passed]), Color.WHITE)
            else:
                _flap_crash("Missed the ring!")
        if float(r["x"]) > -150.0:
            keep.append(r)
    rings = keep


func _flap_crash(msg: String) -> void:
    lives -= 1
    Game.sfx("hit")
    Game.vibrate(60)
    Game.shake(self, 12, 0.3)
    Game.float_text(self, msg, Vector2(S.x * 0.5, S.y * 0.35), Color("#ff6b6b"), 38)
    fly_y = S.y * 0.45
    fly_v = -300.0
    if lives <= 0:
        _end()


func _flappy_arrive() -> void:
    state = "done"
    flyer.texture = Game.tex("fl_arrive")
    flyer.rotation = 0.0
    Game.set_pose(bou_goal, "win")
    Game.bubble(self, "Eto deri keno?! ...Phool ta shundor.", Game.char_head(bou_goal) + Vector2(-80, -60), Color("#ffe3ec"), 2.0, 300)
    Game.burst(self, Game.char_center(bou_goal), Color(1, 0.6, 0.8), 20, "ui_heart")
    Game.unlock("flappy_reach")
    Game.report("flappy_reach")
    score = passed + lives * 5
    var tw := create_tween()
    tw.tween_interval(2.0)
    tw.tween_callback(_end_result.bind(true))


# ================================================================ CHA CATCHER
func _cha_update(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0:
        _end()
        return
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = randf_range(0.45, 0.8) * clampf(time_left / 30.0 + 0.4, 0.55, 1.2)
        throw_side = 1 - throw_side if randf() < 0.3 else throw_side
        thrower.position.x = S.x * (0.12 if throw_side == 0 else 0.88)
        Game.set_flip(thrower, throw_side == 1)
        Game.pose_then(thrower, "attack", 0.3, "talk")
        var r := randf()
        var kind := "cha"
        if r < 0.3:
            kind = str(["pw_juta", "pw_jharu"].pick_random())
        elif r < 0.42:
            kind = "coin"
        var from := Vector2(thrower.position.x, 220.0)
        var tx := randf_range(120.0, S.x - 120.0)
        drops.append({"kind": kind, "p": from, "v": Vector2((tx - from.x) / 1.2, -260.0), "rot": 0.0})
    var catch_y := S.y - 250.0
    var keep := []
    for o in drops:
        var v: Vector2 = o["v"]
        v.y += 520.0 * delta
        o["v"] = v
        var p: Vector2 = o["p"]
        p += v * delta
        o["p"] = p
        o["rot"] = float(o["rot"]) + delta * 6.0
        if p.y > catch_y - 30.0 and p.y < catch_y + 40.0 and absf(p.x - tray_x) < 95.0 and v.y > 0.0:
            match str(o["kind"]):
                "cha":
                    score += 1
                    Game.sfx("coin")
                    Game.float_text(self, "+1 cha", p, Game.C_GOLD, 28)
                "coin":
                    score += 3
                    Game.sfx("coin", 1.3)
                    Game.float_text(self, "+3", p, Game.C_GOLD, 32)
                _:
                    lives -= 1
                    Game.sfx("bonk")
                    Game.vibrate(50)
                    Game.pose_then(catcher, "hit", 0.4, "talk")
                    Game.float_text(self, "OUCH!", p, Color("#ff6b6b"), 38)
                    if lives <= 0:
                        _end()
                        return
            continue
        if p.y < S.y + 60.0:
            keep.append(o)
    drops = keep
    catcher.position.x = lerpf(catcher.position.x, tray_x, 0.35)


# ================================================================ INPUT + DRAW
func _gui_input(event) -> void:
    if state != "play":
        return
    if game == "cha":
        if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            tray_x = clampf(event.position.x, 90.0, S.x - 90.0)
        elif event is InputEventMouseButton and event.pressed:
            tray_x = clampf(event.position.x, 90.0, S.x - 90.0)
        return
    if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.position.y < 74:
        return
    if game == "hit":
        _hit_tap(event.position)
    elif game == "flappy":
        fly_v = -560.0
        Game.sfx("flap")


func _draw() -> void:
    if state == "menu":
        return
    match game:
        "hit":
            for i in range(holes.size()):
                var c: Vector2 = holes[i]
                draw_set_transform(c, 0.0, Vector2(1.0, 0.32))
                draw_circle(Vector2.ZERO, 105.0, Color(0.16, 0.1, 0.08))
                draw_circle(Vector2.ZERO, 92.0, Color(0.04, 0.02, 0.03))
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            for pp in pops:
                var hc: Vector2 = holes[int(pp["hole"])]
                var t: float = pp["t"]
                var life: float = pp["life"]
                var k := clampf(minf(t / 0.15, (life - t) / 0.15), 0.0, 1.0)
                var tx := Game.tex(str(pp["face"]))
                if tx == null:
                    continue
                var w := 200.0
                var h := w * tx.get_height() / float(tx.get_width())
                var hh := h * k
                var col := Color(1, 0.6, 0.6) if pp["hit"] else Color.WHITE
                draw_texture_rect_region(tx, Rect2(hc.x - w * 0.5, hc.y + 30 - hh, w, hh), Rect2(0, 0, tx.get_width(), tx.get_height() * k), col)
                if pp["kind"] == "gold" and not pp["hit"]:
                    draw_arc(hc + Vector2(0, -h * 0.5 * k), 110, 0, TAU, 40, Game.C_GOLD, 5)
        "flappy":
            if fl_tex:
                var top := S.y - fl_h
                var base := floori(fl_scroll / fl_w)
                for i in range(3):
                    var kk := base + i
                    var x := kk * fl_w - fl_scroll
                    if absi(kk) % 2 == 1:
                        draw_set_transform(Vector2(x + fl_w, top), 0.0, Vector2(-1, 1))
                        draw_texture_rect(fl_tex, Rect2(0, 0, fl_w, fl_h), false)
                        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
                    else:
                        draw_texture_rect(fl_tex, Rect2(x, top, fl_w, fl_h), false)
            for r in rings:
                var rt := Game.tex(str(r["tex"]))
                if rt:
                    var rh := 190.0
                    var rw := rh * rt.get_width() / float(rt.get_height())
                    var col2 := Color(1, 1, 1, 0.45) if r["done"] else Color.WHITE
                    draw_texture_rect(rt, Rect2(float(r["x"]) - rw * 0.5, float(r["y"]) - rh * 0.5, rw, rh), false, col2)
        "cha":
            var cy := S.y - 250.0
            draw_rect(Rect2(tray_x - 95, cy, 190, 14), Color(0.8, 0.8, 0.85))
            draw_rect(Rect2(tray_x - 95, cy + 10, 190, 6), Color(0.45, 0.45, 0.5))
            for o in drops:
                var icon := "pw_cha"
                if o["kind"] == "coin":
                    icon = "ui_coin"
                elif o["kind"] != "cha":
                    icon = str(o["kind"])
                var p: Vector2 = o["p"]
                var tx2 := Game.tex(icon)
                draw_set_transform(p, float(o["rot"]) if icon != "pw_cha" else 0.0, Vector2.ONE)
                draw_texture_rect(tx2, Rect2(-46, -46, 92, 92), false)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ================================================================ END
func _end() -> void:
    if state != "play":
        return
    state = "done"
    _end_result(false)


func _end_result(reached: bool) -> void:
    var key := "arcade_" + game
    var new_best := Game.set_best(key, score)
    var taka := score * 4
    if reached:
        taka += 150
    Game.add_rewards(taka, 2 if reached else (1 if new_best and score > 0 else 0), 1 if reached else 0)
    if game == "hit":
        Game.report("hit", score)
        if score >= 40:
            Game.unlock("hit_master")
    elif game == "cha":
        Game.report("cha", score)
        if score >= 30:
            Game.unlock("cha_master")
    var lines := ["Score: %d" % score, "Best: %d" % Game.get_best(key), "+%d Taka" % taka]
    if reached:
        lines.insert(0, "YOU REACHED BOU!")
    if new_best:
        lines.append("NEW BEST SCORE!")
    var title := "RESULT"
    if game == "flappy":
        title = "LOVE DELIVERED!" if reached else "JAMAI FELL!"
    else:
        title = "TIME'S UP!" if lives > 0 else "OUT OF LIVES!"
    Game.result_panel(self, S, title, lines, _start.bind(game), reached or new_best or score > 0)


func on_back() -> bool:
    if state != "menu":
        _menu()
        return true
    return false


func ci_poke() -> void:
    _start("hit")
    for i in range(20):
        _hit_update(0.1)
    if not pops.is_empty():
        _hit_tap(holes[int(pops[0]["hole"])] + Vector2(0, -60))
    queue_redraw()
    _start("flappy")
    for i in range(30):
        fly_v = -400.0
        _flappy_update(0.05)
    queue_redraw()
    _start("cha")
    for i in range(30):
        _cha_update(0.1)
    queue_redraw()
    _end()
