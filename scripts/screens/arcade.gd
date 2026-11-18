extends Control
# ARCADE: Hit-a-Jamai (whack-a-mole), Flappy Jamai (fly to Bou), Cha Catcher.
# All game drawing happens on a "canvas" child placed ABOVE the background.

const GAMES := [
    ["hit", "HIT-A-JAMAI", "Jamai pops out of 9 holes. Bonk him! Never bonk Bou!", "hit_j2", "#c23866"],
    ["flappy", "FLAPPY JAMAI", "Tap to fly over Dhaka rooftops through the rings to reach Bou", "fl_arrive", "#2878b8"],
    ["cha", "CHA CATCHER", "Bou throws cha from the rooftop. Catch it on your tray, dodge her juta!", "pw_cha", "#a0522d"],
]
const HIT_TIME := 40.0
const CHA_TIME := 40.0
const RINGS_TO_BOU := 15
const BOU_CHEER := [
    "BOU: Kothay tumi? Fuchka thanda hoye jacche!",
    "BOU: Aar ektu! Ami balcony te dariye achhi!",
    "BOU: Ma phone korechilo... TUMI KOTHAY?!",
    "BOU: Tomar jonno biryani raanna korechi!",
    "BOU: Jaldi asho, natok shuru hobe!",
    "BOU: Flowers niye asho... na hole dorja bondho!",
]
const BOU_FAIL := [
    "BOU: Eto boro manush, ekta ring par hote paro na?!",
    "BOU: Superman na tumi, aste aste!",
    "BOU: Abar porle? Ami ki ambulance dakbo?",
    "BOU: Ring dekhte paowna? Chosma lagbe!",
]
const JAMAI_FAIL := ["Ami thik achi... mone hoy.", "Ouch! Chhad e dhakka!", "Kaker shathe dhakka!", "Lungi ta atke gelo!"]
const BOU_DECOY := ["Amake marbe?!", "EKBAR MARO, dekhi!", "Tumi amake bonk korle?!"]

var S := Vector2.ZERO
var game := ""
var state := "menu"
var score := 0
var lives := 3
var time_left := 40.0
var combo := 0
var canvas: Control
var hud: Label
var hud2: Label
var t_anim := 0.0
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
var fly_k := 1.0
var flyer: Sprite2D
var rings := []
var ring_gap := 0.0
var passed := 0
var spawned := 0
var invuln := 0.0
var fall_t := 0.0
var bou_goal: Node2D
var call_box: Control
var progress: ProgressBar
# cha
var catcher: Node2D
var thrower: Node2D
var tray_x := 640.0
var tray_y := 560.0
var drops := []
var stack := 0
var thrower_dir := 1.0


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
    hud2 = null
    canvas = null
    flyer = null
    catcher = null
    thrower = null
    bou_goal = null
    call_box = null
    progress = null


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
        Game.clabel(b, str(g[2]), Rect2(16, b.size.y * 0.54 + 48, w - 32, 76), 18, Color(1, 0.94, 0.84), 4)
        Game.clabel(b, "Best: %d" % Game.get_best("arcade_" + str(g[0])), Rect2(10, b.size.y - 46, w - 20, 36), 20, Game.C_GOLD, 5)
        b.pressed.connect(_start.bind(str(g[0])))
        add_child(b)
    Game.top_bar(self, "ARCADE", S)


func _make_canvas() -> void:
    canvas = Control.new()
    canvas.size = S
    canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    canvas.draw.connect(_paint)
    add_child(canvas)


func _start(g: String) -> void:
    _clear()
    game = g
    state = "play"
    score = 0
    lives = 3
    combo = 0
    spawn_t = 0.6
    match g:
        "hit":
            time_left = HIT_TIME
            Game.add_bg(self, "landscape_apartment", S, 0.45)
            var xs := [S.x * 0.2, S.x * 0.5, S.x * 0.8]
            var ys := [S.y * 0.4, S.y * 0.66, S.y * 0.92]
            for r in range(3):
                for c in range(3):
                    holes.append(Vector2(xs[c], ys[r]))
            _make_canvas()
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
            spawned = 0
            invuln = 0.0
            fall_t = 0.0
            ring_gap = 420.0
            _make_canvas()
            flyer = Sprite2D.new()
            var gl := Game.tex("fl_glide")
            flyer.texture = gl
            fly_k = 165.0 / float(maxi(1, gl.get_height())) if gl else 1.0
            flyer.scale = Vector2(fly_k, fly_k)
            add_child(flyer)
        "cha":
            time_left = CHA_TIME
            stack = 0
            Game.add_bg(self, "landscape_rooftop", S, 0.05, Vector2(0.5, 0.6))
            thrower = Game.make_char("bou", "talk", 220)
            thrower.position = Vector2(S.x * 0.2, 290)
            add_child(thrower)
            catcher = Game.make_char("jamai", "talk", 250)
            tray_x = S.x * 0.5
            catcher.position = Vector2(tray_x, S.y - 8)
            add_child(catcher)
            tray_y = S.y - 8 - 250 * 0.6
            _make_canvas()
    Game.top_bar(self, _title(g), S)
    hud = Game.label("", 32, Color.WHITE, 10)
    hud.position = Vector2(20, 76)
    add_child(hud)
    hud2 = Game.label("", 30, Game.C_GOLD, 8)
    hud2.position = Vector2(S.x - 420, 76)
    hud2.size = Vector2(400, 40)
    hud2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    add_child(hud2)
    if g == "flappy":
        Game.llabel(self, "TO BOU", Rect2(S.x * 0.3 - 90, 122, 90, 30), 18, Color("#ff9ecb"), 5)
        progress = Game.bar(self, Rect2(S.x * 0.3, 126, S.x * 0.4, 22), Color("#ff5c8a"), 0)
        add_child(Game.icon_rect("hit_b1", Rect2(S.x * 0.7 + 4, 106, 60, 60)))
        _bou_call("BOU: Jaldi asho! Ami opekkha korchi...", false)
    var help := ""
    if g == "hit":
        help = "Tap Jamai when he pops up! Sunglasses Jamai = +3. Tap Bou = -3!"
    elif g == "flappy":
        help = "Tap to flap and fly to Bou! Rings are bonus points. Just don't hit the rooftops!"
    else:
        help = "Drag Jamai left and right. Catch cha (+1) and coins (+3). Juta and jharu cost a life!"
    var info := Game.clabel(self, help, Rect2(S.x * 0.12, S.y - 60, S.x * 0.76, 50), 22, Color(1, 0.95, 0.85), 7)
    var tw := info.create_tween()
    tw.tween_interval(3.5)
    tw.tween_property(info, "modulate:a", 0.0, 0.5)


func _title(g: String) -> String:
    for x in GAMES:
        if x[0] == g:
            return str(x[1])
    return "ARCADE"


func _process(delta: float) -> void:
    t_anim += delta
    if state == "play":
        match game:
            "hit":
                _hit_update(delta)
            "flappy":
                _flappy_update(delta)
            "cha":
                _cha_update(delta)
    elif state == "fall":
        _fall_update(delta)
    if hud and state != "menu":
        if game == "flappy":
            hud.text = "Rings collected: %d" % passed
            hud2.text = "Lives %d" % lives
            if progress:
                progress.value = 100.0 * spawned / RINGS_TO_BOU
        else:
            hud.text = "Score %d" % score + ("    COMBO x%d" % combo if combo > 2 else "")
            hud2.text = "%ds" % int(ceil(maxf(time_left, 0.0))) + ("    Lives %d" % lives if game == "cha" else "")
    if canvas:
        canvas.queue_redraw()


# ================================================================ HIT-A-JAMAI
func _hit_update(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0:
        _end()
        return
    var prog := 1.0 - time_left / HIT_TIME
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = lerpf(0.85, 0.33, prog) * randf_range(0.8, 1.2)
        var max_up := 2 if prog < 0.4 else 3
        if pops.size() < max_up:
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
                var face: String = "hit_j%d" % int([1, 3, 4, 5, 6].pick_random())
                var kind := "jamai"
                if r < 0.2:
                    face = "hit_b%d" % randi_range(1, 2)
                    kind = "bou"
                elif r < 0.32:
                    face = "hit_j2"
                    kind = "gold"
                pops.append({"hole": free_holes.pick_random(), "face": face, "kind": kind, "t": 0.0, "life": lerpf(1.25, 0.7, prog) + 0.3, "hit": false})
    var keep := []
    for pp in pops:
        pp["t"] = float(pp["t"]) + delta
        if float(pp["t"]) < float(pp["life"]):
            keep.append(pp)
        elif not pp["hit"] and pp["kind"] != "bou":
            combo = 0
            Game.float_text(self, "Hehe! Missed me!", holes[int(pp["hole"])] + Vector2(0, -60), Color(0.8, 0.9, 1), 24)
    pops = keep


func _pop_k(pp: Dictionary) -> float:
    var t: float = pp["t"]
    var life: float = pp["life"]
    if pp["hit"]:
        return clampf((life - t) / 0.2, 0.0, 1.0)
    return clampf(minf(t / 0.16, (life - t) / 0.16), 0.0, 1.0)


func _hit_tap(p: Vector2) -> void:
    for pp in pops:
        if pp["hit"]:
            continue
        var c: Vector2 = holes[int(pp["hole"])]
        var k := _pop_k(pp)
        if k < 0.35:
            continue
        if Rect2(c.x - 95, c.y - 175 * k, 190, 185 * k + 20).has_point(p):
            pp["hit"] = true
            pp["life"] = float(pp["t"]) + 0.2
            Game.throw_prop(self, "pw_juta", p + Vector2(90, -90), p, 0.09, 100, 0.3)
            if pp["kind"] == "bou":
                score = maxi(0, score - 3)
                combo = 0
                Game.sfx("lose")
                Game.vibrate(70)
                Game.shake(self, 12, 0.25)
                Game.bubble(self, "BOU: " + str(BOU_DECOY.pick_random()), c + Vector2(0, -230), Color("#ffe3ec"), 1.1, 240)
                Game.float_text(self, "-3", c + Vector2(0, -120), Color("#ff6b6b"), 44)
            else:
                combo += 1
                var pts := 3 if pp["kind"] == "gold" else 1
                if combo >= 5:
                    pts += 1
                score += pts
                Game.sfx("bonk")
                Game.vibrate(20)
                Game.burst(self, c + Vector2(0, -90), Color(1, 1, 0.7), 10)
                Game.float_text(self, "%s +%d" % [str(["BONK!", "THAP!", "PAK!", "DHUM!"].pick_random()), pts], c + Vector2(0, -140), Color.WHITE, 36)
            return
    combo = 0
    Game.sfx("miss")


# ================================================================ FLAPPY JAMAI
func _bou_call(text: String, angry: bool) -> void:
    if call_box and is_instance_valid(call_box):
        call_box.queue_free()
    call_box = Game.panel(Rect2(S.x - 470, 160, 450, 104), Color(1, 0.94, 0.96, 0.96), 22)
    add_child(call_box)
    call_box.add_child(Game.icon_rect("hit_b1" if angry else "bou_o1_win", Rect2(6, 4, 96, 96)))
    var l := Game.llabel(call_box, text, Rect2(108, 4, 332, 96), 19, Color(0.4, 0.05, 0.2), 0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    call_box.position.x = S.x + 10
    var tw := call_box.create_tween()
    tw.tween_property(call_box, "position:x", S.x - 470, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_interval(2.4)
    tw.tween_property(call_box, "position:x", S.x + 10, 0.25)
    Game.sfx("pop", 1.2)


func _flappy_update(delta: float) -> void:
    var spd := 220.0 + spawned * 3.0
    fl_scroll += spd * delta
    fly_v += 900.0 * delta
    fly_y += fly_v * delta
    invuln = maxf(0.0, invuln - delta)
    var fx := S.x * 0.24
    if fly_v < -120.0:
        flyer.texture = Game.tex("fl_flap")
    elif fly_v > 450.0:
        flyer.texture = Game.tex("fl_drop")
    else:
        flyer.texture = Game.tex("fl_glide")
    flyer.scale = Vector2(fly_k, fly_k)
    flyer.position = Vector2(fx, fly_y)
    flyer.rotation = clampf(fly_v / 2600.0, -0.3, 0.4)
    flyer.modulate.a = 0.5 if invuln > 0.0 and int(invuln * 10) % 2 == 0 else 1.0
    if invuln <= 0.0 and fly_y > S.y - 40.0:
        _flap_fail()
        return
    fly_y = clampf(fly_y, 100.0, S.y - 30.0)
    if fly_y <= 100.0:
        fly_v = maxf(fly_v, 0.0)
    if bou_goal != null:
        bou_goal.position.x = maxf(bou_goal.position.x - spd * delta, S.x * 0.72)
        if bou_goal.position.x <= S.x * 0.72 + 1.0:
            _flappy_arrive()
        return
    ring_gap -= spd * delta
    var total := spawned
    if ring_gap <= 0.0 and total < RINGS_TO_BOU:
        ring_gap = maxf(430.0, 560.0 - spawned * 6.0)
        rings.append({"x": S.x + 120.0, "y": randf_range(220.0, S.y - 160.0), "tex": "fl_ring%d" % randi_range(1, 3), "done": false})
        spawned += 1
        if spawned % 4 == 0 and spawned < RINGS_TO_BOU:
            _bou_call(str(BOU_CHEER.pick_random()), false)
    if total >= RINGS_TO_BOU and rings.is_empty():
        bou_goal = Game.make_char("bou", "win", 300)
        bou_goal.position = Vector2(S.x + 200, S.y - 30)
        Game.set_flip(bou_goal, true)
        add_child(bou_goal)
        _bou_call("BOU: EKHANE! Ami ekhane! Aar ektu!", false)
    var keep := []
    for r in rings:
        r["x"] = float(r["x"]) - spd * delta
        if not r["done"] and float(r["x"]) <= fx:
            r["done"] = true
            if absf(fly_y - float(r["y"])) < 95.0 or invuln > 0.0:
                passed += 1
                score = passed
                Game.sfx("coin", 1.2)
                Game.burst(self, Vector2(fx, float(r["y"])), Color(1, 0.9, 0.4), 8)
            else:
                Game.float_text(self, "Missed a ring - no problem!", Vector2(fx + 60, fly_y - 90), Color(0.9, 0.9, 1), 22)
        if float(r["x"]) > -150.0:
            keep.append(r)
    rings = keep


func _flap_fail() -> void:
    lives -= 1
    state = "fall"
    fall_t = 1.3
    fly_v = -250.0
    flyer.texture = Game.tex("fl_drop")
    Game.sfx("hit")
    Game.vibrate(60)
    Game.shake(self, 12, 0.3)
    Game.bubble(self, "JAMAI: " + str(JAMAI_FAIL.pick_random()), Vector2(flyer.position.x + 60, flyer.position.y - 140), Color("#e3f2ff"), 1.2, 260)
    _bou_call(str(BOU_FAIL.pick_random()), true)


func _fall_update(delta: float) -> void:
    if game != "flappy":
        return
    fall_t -= delta
    fly_v += 1300.0 * delta
    fly_y = minf(fly_y + fly_v * delta, S.y + 120)
    flyer.position.y = fly_y
    flyer.rotation += delta * 6.0
    if fall_t <= 0.0:
        if lives <= 0:
            state = "play"
            _end()
            return
        state = "play"
        fly_y = S.y * 0.45
        fly_v = -300.0
        flyer.rotation = 0.0
        invuln = 1.6
        rings.clear()
        ring_gap = 380.0


func _flappy_arrive() -> void:
    state = "done"
    var tw := create_tween().set_parallel(true)
    tw.tween_property(flyer, "position", Vector2(S.x * 0.6, S.y - 190), 0.6)
    tw.tween_property(flyer, "rotation", 0.0, 0.3)
    flyer.texture = Game.tex("fl_arrive")
    Game.bubble(self, "BOU: Eto deri keno?! ...Accha, phool gulo dao.", Game.char_head(bou_goal) + Vector2(-60, -70), Color("#ffe3ec"), 2.4, 320)
    Game.burst(self, Game.char_center(bou_goal), Color(1, 0.6, 0.8), 22, "ui_heart")
    Game.sfx("win")
    Game.unlock("flappy_reach")
    Game.report("flappy_reach")
    score = passed + lives * 5
    var t2 := create_tween()
    t2.tween_interval(2.6)
    t2.tween_callback(_end_result.bind(true))


# ================================================================ CHA CATCHER
func _cha_update(delta: float) -> void:
    time_left -= delta
    if time_left <= 0.0:
        _end()
        return
    var prog := 1.0 - time_left / CHA_TIME
    thrower.position.x += thrower_dir * (140.0 + prog * 160.0) * delta
    if thrower.position.x > S.x - 140 or thrower.position.x < 140:
        thrower_dir *= -1.0
        Game.set_flip(thrower, thrower_dir < 0.0)
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = lerpf(0.95, 0.42, prog) * randf_range(0.85, 1.15)
        Game.pose_then(thrower, "attack", 0.3, "talk")
        var r := randf()
        var kind := "cha"
        if r < lerpf(0.18, 0.34, prog):
            kind = str(["pw_juta", "pw_jharu"].pick_random())
        elif r > 0.9:
            kind = "coin"
        var from := Game.char_center(thrower) + Vector2(0, -20)
        var tx := clampf(randf_range(120.0, S.x - 120.0), 100.0, S.x - 100.0)
        var tt := randf_range(1.15, 1.5) - prog * 0.3
        var vx := (tx - from.x) / tt
        var vy := (tray_y - from.y - 0.5 * 700.0 * tt * tt) / tt
        drops.append({"kind": kind, "p": from, "v": Vector2(vx, vy), "rot": 0.0})
    var keep := []
    for o in drops:
        var v: Vector2 = o["v"]
        v.y += 700.0 * delta
        o["v"] = v
        var p: Vector2 = o["p"]
        var prev_y := p.y
        p += v * delta
        o["p"] = p
        o["rot"] = float(o["rot"]) + delta * 7.0
        if v.y > 0.0 and prev_y <= tray_y and p.y >= tray_y - 4.0 and absf(p.x - tray_x) < 105.0:
            match str(o["kind"]):
                "cha":
                    score += 1
                    combo += 1
                    stack = mini(stack + 1, 6)
                    Game.sfx("coin")
                    Game.float_text(self, "+1 CHA", p + Vector2(0, -40), Game.C_GOLD, 28)
                "coin":
                    score += 3
                    combo += 1
                    Game.sfx("coin", 1.3)
                    Game.float_text(self, "+3", p + Vector2(0, -40), Game.C_GOLD, 32)
                _:
                    lives -= 1
                    combo = 0
                    stack = 0
                    Game.sfx("bonk")
                    Game.vibrate(60)
                    Game.pose_then(catcher, "hit", 0.45, "talk")
                    Game.bubble(self, str(["Juta keno?!", "Ami ki korlam?!", "Cha chai, jharu na!"].pick_random()), Game.char_head(catcher) + Vector2(0, -60), Color("#e3f2ff"), 0.9, 220)
                    if lives <= 0:
                        _end()
                        return
            continue
        if p.y > S.y + 60.0:
            if o["kind"] == "cha":
                combo = 0
                Game.float_text(self, "Splash! Cha gelo!", Vector2(p.x, S.y - 60), Color(0.9, 0.8, 0.6), 24)
            continue
        keep.append(o)
    drops = keep
    catcher.position.x = lerpf(catcher.position.x, tray_x, 0.3)


# ================================================================ INPUT
func _gui_input(event) -> void:
    if state != "play":
        return
    if game == "cha":
        if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            tray_x = clampf(event.position.x, 100.0, S.x - 100.0)
        elif event is InputEventMouseButton and event.pressed:
            tray_x = clampf(event.position.x, 100.0, S.x - 100.0)
        return
    if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.position.y < 72:
        return
    if game == "hit":
        _hit_tap(event.position)
    elif game == "flappy":
        fly_v = -420.0
        Game.sfx("flap")


# ================================================================ DRAW (on canvas, above background)
func _paint() -> void:
    match game:
        "hit":
            _paint_hit()
        "flappy":
            _paint_flappy()
        "cha":
            _paint_cha()


func _paint_hit() -> void:
    # rows drawn top to bottom so lower pop-ups overlap upper holes naturally
    for i in range(holes.size()):
        var c: Vector2 = holes[i]
        canvas.draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
        canvas.draw_circle(Vector2(0, 14), 128.0, Color(0.36, 0.22, 0.12))
        canvas.draw_circle(Vector2.ZERO, 112.0, Color(0.2, 0.12, 0.07))
        canvas.draw_circle(Vector2(0, 6), 98.0, Color(0.03, 0.02, 0.02))
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        for pp in pops:
            if int(pp["hole"]) != i:
                continue
            var tx := Game.tex(str(pp["face"]))
            if tx == null:
                continue
            var k := _pop_k(pp)
            if k <= 0.0:
                continue
            var w := 180.0
            var h := w * tx.get_height() / float(tx.get_width())
            var vis := h * k
            var col := Color(1, 0.55, 0.55) if pp["hit"] else Color.WHITE
            var squash := 0.85 if pp["hit"] else 1.0
            canvas.draw_texture_rect_region(tx, Rect2(c.x - w * 0.5 / squash, c.y + 16 - vis * squash, w / squash, vis * squash), Rect2(0, 0, tx.get_width(), tx.get_height() * k), col)
            if pp["kind"] == "gold" and not pp["hit"]:
                canvas.draw_arc(Vector2(c.x, c.y - vis * 0.5), 112.0 + sin(t_anim * 10.0) * 6.0, 0, TAU, 40, Game.C_GOLD, 5)
        canvas.draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
        canvas.draw_arc(Vector2(0, 14), 120.0, 0.15, PI - 0.15, 30, Color(0.45, 0.28, 0.15), 16.0)
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_flappy() -> void:
    if fl_tex:
        var top := S.y - fl_h
        var base := floori(fl_scroll / fl_w)
        for i in range(3):
            var kk := base + i
            var x := kk * fl_w - fl_scroll
            if absi(kk) % 2 == 1:
                canvas.draw_set_transform(Vector2(x + fl_w, top), 0.0, Vector2(-1, 1))
                canvas.draw_texture_rect(fl_tex, Rect2(0, 0, fl_w, fl_h), false)
                canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            else:
                canvas.draw_texture_rect(fl_tex, Rect2(x, top, fl_w, fl_h), false)
    for r in rings:
        var rt := Game.tex(str(r["tex"]))
        if rt:
            var rh := 200.0
            var rw := rh * rt.get_width() / float(rt.get_height())
            var col := Color(1, 1, 1, 0.4) if r["done"] else Color.WHITE
            canvas.draw_texture_rect(rt, Rect2(float(r["x"]) - rw * 0.5, float(r["y"]) - rh * 0.5, rw, rh), false, col)


func _paint_cha() -> void:
    # tray in Jamai's hands
    var tx := catcher.position.x if catcher else tray_x
    canvas.draw_rect(Rect2(tx - 105, tray_y, 210, 12), Color(0.85, 0.85, 0.9))
    canvas.draw_rect(Rect2(tx - 105, tray_y + 10, 210, 6), Color(0.5, 0.5, 0.56))
    var cup := Game.tex("pw_cha")
    if cup:
        for i in range(stack):
            canvas.draw_texture_rect(cup, Rect2(tx - 95 + i * 32, tray_y - 50, 48, 48), false)
    for o in drops:
        var icon := "pw_cha"
        if o["kind"] == "coin":
            icon = "ui_coin"
        elif o["kind"] != "cha":
            icon = str(o["kind"])
        var p: Vector2 = o["p"]
        var t2 := Game.tex(icon)
        if t2 == null:
            continue
        var sz := 104.0 if icon == "pw_cha" else 92.0
        canvas.draw_set_transform(p, float(o["rot"]) if icon != "pw_cha" else sin(float(o["rot"])) * 0.15, Vector2.ONE)
        canvas.draw_texture_rect(t2, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
        canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
    elif game == "flappy":
        lines.insert(0, "BOU: Thak, ami nijei ashchi. Tumi bari jao.")
    if new_best:
        lines.append("NEW BEST SCORE!")
    var title := "TIME'S UP!"
    if game == "flappy":
        title = "LOVE DELIVERED!" if reached else "JAMAI CRASHED!"
    elif lives <= 0:
        title = "OUT OF LIVES!"
    Game.result_panel(self, S, title, lines, _start.bind(game), reached or score > 0)


func on_back() -> bool:
    if state != "menu":
        _menu()
        return true
    return false


func ci_poke() -> void:
    _start("hit")
    for i in range(30):
        _hit_update(0.1)
    if not pops.is_empty():
        var c: Vector2 = holes[int(pops[0]["hole"])]
        pops[0]["t"] = 0.4
        _hit_tap(c + Vector2(0, -60))
    canvas.queue_redraw()
    _start("flappy")
    for i in range(40):
        fly_v = -400.0
        _flappy_update(0.05)
    _flap_fail()
    for i in range(30):
        _fall_update(0.05)
    canvas.queue_redraw()
    _start("cha")
    for i in range(40):
        _cha_update(0.1)
    canvas.queue_redraw()
    _end()
