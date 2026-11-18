extends Control
# ESCAPE FROM BOU - Subway-Surfers style 3-lane runner, camera behind Jamai.
# Swipe LEFT/RIGHT = change lane, UP = jump, DOWN = slide (also cancels a jump).
# Vehicles block a whole lane (switch lanes). Barriers/potholes/dogs = jump. Laundry lines = slide.
# 3 mistakes = Bou catches you. 8 seconds of clean running pushes her back.

const K := 8.0
const SPAWN_Z := 70.0
const CLEAN_TIME := 8.0
const BOU_LINES := ["Dara! Palabi kothay?!", "Bazar er bag ta ke nibe?!", "Ajke ghore dhukte dibo na!", "Tor phone e eto msg keno?!", "Ami jani tumi kothay chhile!", "Dourao, aro joreh dourao!"]
const OOPS := {"vehicle": ["CNG mama, sorry!", "Bus er shathe dhakka!", "Rickshaw!! Bachao!"], "low": ["Pothole!!", "Bhai kukur, sorry!", "Barrier keno ekhane?!"], "high": ["Lungi te kaporer dori!", "Laundry in my face!"]}

var S := Vector2.ZERO
var road_tex: Texture2D
var road_rect := Rect2()
var VP := Vector2.ZERO
var PY := 686.0
var H0 := 450.0
var LANE_W := 500.0
var state := "ready"
var lane := 1
var lane_pos := 1.0
var air_t := 0.0
var slide_t := 0.0
var hit_t := 0.0
var speed := 15.0
var scroll := 0.0
var meters := 0.0
var coins := 0
var mistakes := 0
var clean_t := 0.0
var boost_t := 0.0
var shield := false
var objs := []
var next_row := 20.0
var run_anim := 0.0
var bou_line_t := 4.0
var bou_x := 640.0
var press_pos := Vector2.ZERO
var pressing := false
var swiped := false
var hud_dist: Label
var hud_coin: Label
var hearts := []
var power_label: Label


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    road_tex = Game.tex("landscape_road")
    if road_tex == null:
        road_tex = Game.tex("landscape_street")
    var ts := Vector2(1600, 1067)
    if road_tex:
        ts = road_tex.get_size()
    road_rect = Game.cover_rect(ts, S, Vector2(0.5, 0.75))
    VP = road_rect.position + Vector2(0.515, 0.392) * road_rect.size
    PY = S.y - 34.0
    H0 = PY - VP.y
    var fy := (PY - VP.y) / (road_rect.position.y + road_rect.size.y - VP.y)
    LANE_W = 0.27 * road_rect.size.x * fy
    bou_x = VP.x
    Game.music("run")
    Game.top_bar(self, "ESCAPE FROM BOU", S)
    hud_dist = Game.label("0 m", 40, Color.WHITE, 10)
    hud_dist.position = Vector2(20, 76)
    add_child(hud_dist)
    add_child(Game.icon_rect("ui_coin", Rect2(20, 128, 46, 46)))
    hud_coin = Game.label("0", 30, Game.C_GOLD, 8)
    hud_coin.position = Vector2(72, 132)
    add_child(hud_coin)
    for i in range(3):
        var h := Game.icon_rect("ui_heart", Rect2(S.x - 72 - i * 60, 78, 54, 54))
        add_child(h)
        hearts.append(h)
    power_label = Game.label("", 26, Color("#7fdbff"), 8)
    power_label.position = Vector2(20, 180)
    add_child(power_label)
    _show_ready()


func _show_ready() -> void:
    state = "ready"
    var p := Game.panel(Rect2(S.x * 0.5 - 350, S.y * 0.5 - 175, 700, 350))
    p.name = "ReadyPanel"
    p.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(p)
    Game.clabel(p, "RUN, JAMAI, RUN!", Rect2(0, 12, 700, 56), 42, Game.C_GOLD)
    Game.clabel(p, "SWIPE or TAP LEFT / RIGHT  -  change lane\nSWIPE UP  -  jump barriers, potholes, dogs\nSWIPE DOWN  -  slide under laundry lines\nCNG, bus and rickshaw block the lane - switch lanes!\n3 mistakes and Bou catches you.", Rect2(24, 70, 652, 180), 21)
    var b := Game.button("START RUNNING", Color("#27ae60"), Vector2(330, 74), 28)
    b.position = Vector2(185, 262)
    b.pressed.connect(_begin)
    p.add_child(b)


func _begin() -> void:
    var p = get_node_or_null("ReadyPanel")
    if p:
        p.queue_free()
    state = "run"
    lane = 1
    lane_pos = 1.0
    air_t = 0.0
    slide_t = 0.0
    hit_t = 0.0
    speed = 15.0
    scroll = 0.0
    meters = 0.0
    coins = 0
    mistakes = 0
    clean_t = 0.0
    boost_t = 0.0
    shield = false
    objs.clear()
    next_row = 24.0
    bou_line_t = 3.0
    hud_coin.text = "0"
    _update_hearts()
    Game.bubble(self, "DARA! Kothay jachho?!", Vector2(S.x * 0.5, S.y - 250), Color("#ffe3ec"), 1.6, 300)


# ---------------------------------------------------------------- geometry
func _s(z: float) -> float:
    return K / (maxf(z, -K * 0.6) + K)


func _y(z: float) -> float:
    return VP.y + H0 * _s(z)


func _x(z: float, l: float) -> float:
    return VP.x + (l - 1.0) * LANE_W * _s(z)


func _air_h() -> float:
    if air_t <= 0.0:
        return 0.0
    var t := 1.0 - air_t / 0.78
    return sin(t * PI) * 175.0


# ---------------------------------------------------------------- controls
func _move(dir: int) -> void:
    if state != "run":
        return
    var nl := clampi(lane + dir, 0, 2)
    if nl != lane:
        lane = nl
        Game.sfx("whoosh", 1.3)
    else:
        Game.sfx("miss")


func _jump() -> void:
    if state != "run" or air_t > 0.0:
        return
    air_t = 0.78
    slide_t = 0.0
    Game.sfx("boing", 1.25)


func _slide() -> void:
    if state != "run":
        return
    air_t = 0.0
    slide_t = 0.7
    Game.sfx("whoosh", 0.9)


func _gui_input(event) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            press_pos = event.position
            pressing = true
            swiped = false
        else:
            if pressing and not swiped and press_pos.y > 80:
                if press_pos.x < S.x * 0.33:
                    _move(-1)
                elif press_pos.x > S.x * 0.67:
                    _move(1)
                else:
                    _jump()
            pressing = false
        return
    if event is InputEventMouseMotion and pressing and not swiped:
        var d: Vector2 = event.position - press_pos
        if d.length() > 45.0:
            swiped = true
            if absf(d.x) > absf(d.y):
                _move(1 if d.x > 0 else -1)
            elif d.y < 0:
                _jump()
            else:
                _slide()


func _unhandled_input(event) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_LEFT, KEY_A:
                _move(-1)
            KEY_RIGHT, KEY_D:
                _move(1)
            KEY_UP, KEY_W, KEY_SPACE:
                _jump()
            KEY_DOWN, KEY_S:
                _slide()


# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
    if state == "run":
        _update(delta)
    queue_redraw()


func _update(delta: float) -> void:
    var spd := speed * (1.4 if boost_t > 0.0 else 1.0)
    speed = minf(32.0, speed + delta * 0.16)
    scroll += spd * delta
    meters += spd * delta * 0.5
    hud_dist.text = "%d m" % int(meters)
    run_anim += delta
    lane_pos = move_toward(lane_pos, float(lane), delta * 8.0)
    air_t = maxf(0.0, air_t - delta)
    slide_t = maxf(0.0, slide_t - delta)
    hit_t = maxf(0.0, hit_t - delta)
    if boost_t > 0.0:
        boost_t -= delta
        power_label.text = "CHA POWER!  %.1fs" % boost_t
    else:
        power_label.text = "PILLOW SHIELD ON" if shield else ""
    clean_t += delta
    if clean_t >= CLEAN_TIME and mistakes > 0:
        clean_t = 0.0
        mistakes -= 1
        _update_hearts()
        Game.float_text(self, "CLEAN RUN! Bou falls back", Vector2(S.x * 0.5, S.y * 0.32), Color("#7dff8a"), 36)
        Game.sfx("heal")
    bou_line_t -= delta
    if bou_line_t <= 0.0:
        bou_line_t = randf_range(5.0, 8.0)
        Game.bubble(self, "BOU: " + str(BOU_LINES.pick_random()), Vector2(bou_x, S.y - 250 + (2 - mistakes) * 50), Color("#ffe3ec"), 1.6, 300)
    next_row -= spd * delta
    if next_row <= 0.0:
        _spawn_row()
        next_row = randf_range(26.0, 34.0)
    var keep := []
    for o in objs:
        var z_before: float = o["z"]
        o["z"] = z_before - (spd + float(o.get("vz", 0.0))) * delta
        var z: float = o["z"]
        if not o["done"] and z_before > 0.7 and z <= 0.7:
            _check(o)
        if z > -3.0 and not (o["done"] and o["kind"] in ["coin", "cha", "flower", "shield"]):
            keep.append(o)
    objs = keep
    bou_x = lerpf(bou_x, _x(0.0, lane_pos), 0.06)
    var m := int(meters)
    if m >= 500:
        Game.unlock("survivor")


func _add(kind: String, l: int, z: float, extra: Dictionary = {}) -> void:
    var o := {"kind": kind, "lane": l, "z": z, "done": false}
    for k in extra.keys():
        o[k] = extra[k]
    objs.append(o)


func _spawn_row() -> void:
    var r := randf()
    var z := SPAWN_Z
    var vehicles := ["ob_cng", "ob_bus", "ob_rickshaw", "ob_teacart"]
    var lows := ["ob_barrier", "ob_pothole", "ob_dog"]
    if r < 0.28:
        var free_lane := randi_range(0, 2)
        for l in range(3):
            if l != free_lane and randf() < 0.45:
                var v: String = vehicles.pick_random()
                _add("vehicle", l, z + randf_range(0, 4), {"art": v, "vz": 8.0 if v == "ob_bus" and randf() < 0.5 else 0.0})
        for k in range(5):
            _add("coin", free_lane, z + k * 3.0)
    elif r < 0.45:
        for l in range(3):
            _add("low", l, z, {"art": str(lows.pick_random())})
        for k in range(3):
            _add("coin", randi_range(0, 2), z + 1.0 + k * 2.0, {"high": true})
    elif r < 0.6:
        _add("high", 0, z, {"span": true})
        _add("high", 1, z)
        _add("high", 2, z)
    elif r < 0.82:
        var l1 := randi_range(0, 2)
        if randf() < 0.5:
            _add("low", l1, z, {"art": str(lows.pick_random())})
        else:
            _add("vehicle", l1, z, {"art": str(vehicles.pick_random())})
        var l2 := (l1 + randi_range(1, 2)) % 3
        for k in range(6):
            _add("coin", l2, z + k * 2.6)
    else:
        var pk := "cha"
        var rr := randf()
        if rr < 0.33:
            pk = "flower"
        elif rr < 0.6:
            pk = "shield"
        _add(pk, randi_range(0, 2), z)
        for k in range(4):
            _add("coin", randi_range(0, 2), z + 6 + k * 2.5)
    for o in objs:
        if o["kind"] == "vehicle" and str(o.get("art", "")) == "" :
            o["art"] = "ob_cng"
        if o["kind"] == "low" and str(o.get("art", "")) == "":
            o["art"] = "ob_barrier"


func _check(o: Dictionary) -> void:
    var pl := int(round(lane_pos))
    if int(o["lane"]) != pl:
        return
    var kind: String = o["kind"]
    match kind:
        "coin":
            if bool(o.get("high", false)) and _air_h() < 60.0:
                return
            o["done"] = true
            coins += 1
            hud_coin.text = str(coins)
            Game.sfx("coin", 1.2)
        "cha":
            o["done"] = true
            boost_t = 4.0
            Game.sfx("power")
            Game.float_text(self, "CHA POWER! Nothing can stop you!", Vector2(S.x * 0.5, S.y * 0.35), Color("#ffb347"), 34)
        "flower":
            o["done"] = true
            mistakes = maxi(0, mistakes - 1)
            _update_hearts()
            Game.sfx("heal")
            Game.float_text(self, "FLOWERS! Bou stops to smell them", Vector2(S.x * 0.5, S.y * 0.35), Color("#ff9ecb"), 32)
            Game.bubble(self, "BOU: Awww... phool! ...EKHONO RAAG!", Vector2(bou_x, S.y - 260), Color("#ffe3ec"), 1.5, 300)
        "shield":
            o["done"] = true
            shield = true
            Game.sfx("power", 1.2)
            Game.float_text(self, "PILLOW SHIELD!", Vector2(S.x * 0.5, S.y * 0.35), Color("#7fdbff"), 34)
        "low":
            if _air_h() > 55.0:
                Game.float_text(self, "NICE JUMP!", Vector2(_x(0.0, lane_pos), PY - 330), Color.WHITE, 26)
                return
            _crash(o, "low")
        "high":
            if slide_t > 0.0:
                Game.float_text(self, "SLIDE!", Vector2(_x(0.0, lane_pos), PY - 200), Color.WHITE, 26)
                return
            _crash(o, "high")
        "vehicle":
            _crash(o, "vehicle")


func _crash(o: Dictionary, kind: String) -> void:
    o["done"] = true
    if boost_t > 0.0:
        Game.float_text(self, "SMASH!", Vector2(_x(0.0, lane_pos), PY - 300), Color.WHITE, 40)
        Game.sfx("bonk")
        return
    if shield:
        shield = false
        Game.sfx("boing")
        Game.float_text(self, "SHIELD SAVED YOU!", Vector2(S.x * 0.5, S.y * 0.35), Color("#7fdbff"), 34)
        return
    mistakes += 1
    clean_t = 0.0
    hit_t = 0.45
    _update_hearts()
    Game.sfx("hit")
    Game.vibrate(70)
    Game.shake(self, 14, 0.3)
    var arr: Array = OOPS[kind]
    Game.bubble(self, str(arr.pick_random()), Vector2(_x(0.0, lane_pos), PY - 360), Color("#e3f2ff"), 1.0, 230)
    if mistakes >= 3:
        _caught()


func _update_hearts() -> void:
    for i in range(hearts.size()):
        var h: TextureRect = hearts[i]
        h.modulate = Color(1, 1, 1, 1) if i < 3 - mistakes else Color(0.25, 0.25, 0.3, 0.55)


func _caught() -> void:
    state = "caught"
    Game.sfx("bonk")
    Game.float_text(self, "CAUGHT!", Vector2(S.x * 0.5, S.y * 0.32), Color("#ff3b3b"), 80)
    Game.bubble(self, "BOU: Dhorechi! Ebar bolo, kothay chhile?!", Vector2(S.x * 0.5, S.y * 0.45), Color("#ffe3ec"), 2.0, 380)
    var m := int(meters)
    var taka := coins * 2 + m / 10
    var stars := 0
    if m >= 1000:
        stars = 1
    if m >= 2500:
        stars = 2
    Game.add_rewards(taka, stars, 0)
    var new_best := Game.set_best("run", m)
    Game.report("run", m)
    if m >= 1000:
        Game.unlock("runner_1000")
    if m >= 3000:
        Game.unlock("runner_3000")
    var lines := ["Distance: %d m" % m, "Taka collected: %d" % coins, "Reward: +%d Taka   +%d stars" % [taka, stars]]
    lines.append("NEW BEST!" if new_best else "Best: %d m" % Game.get_best("run"))
    var tw := create_tween()
    tw.tween_interval(1.6)
    tw.tween_callback(Game.result_panel.bind(self, S, "BOU CAUGHT YOU!", lines, _restart, new_best))


func _restart() -> void:
    _begin()


# ---------------------------------------------------------------- drawing
func _draw() -> void:
    if road_tex:
        draw_texture_rect(road_tex, road_rect, false)
    _draw_dashes()
    var sorted := objs.duplicate()
    sorted.sort_custom(_far_first)
    for o in sorted:
        if not o["done"] and float(o["z"]) > 0.7:
            _draw_obj(o)
    _draw_player()
    for o in sorted:
        if not o["done"] and float(o["z"]) <= 0.7:
            _draw_obj(o)
    _draw_bou()


func _far_first(a, b) -> bool:
    return float(a["z"]) > float(b["z"])


func _draw_dashes() -> void:
    var spacing := 7.0
    var phase := fmod(scroll, spacing)
    var z := -phase
    while z < SPAWN_Z:
        var z0 := maxf(z, -2.0)
        var z1 := z + 3.0
        if z1 > z0:
            for off in [0.5, 1.5]:
                var w0 := 7.0 * _s(z0)
                var w1 := 7.0 * _s(z1)
                var pts := PackedVector2Array([
                    Vector2(_x(z0, off) - w0, _y(z0)), Vector2(_x(z0, off) + w0, _y(z0)),
                    Vector2(_x(z1, off) + w1, _y(z1)), Vector2(_x(z1, off) - w1, _y(z1))])
                draw_colored_polygon(pts, Color(1, 1, 1, 0.85))
        z += spacing


func _tex_draw(t: Texture2D, foot: Vector2, h: float, max_w: float = 0.0, col: Color = Color.WHITE) -> void:
    if t == null:
        return
    var w := h * t.get_width() / float(t.get_height())
    if max_w > 0.0 and w > max_w:
        h = h * max_w / w
        w = max_w
    draw_texture_rect(t, Rect2(foot.x - w * 0.5, foot.y - h, w, h), false, col)


func _draw_obj(o: Dictionary) -> void:
    var z: float = o["z"]
    if z > SPAWN_Z:
        return
    var s := _s(z)
    var l: float = float(o["lane"])
    var foot := Vector2(_x(z, l), _y(z))
    var fade := clampf((SPAWN_Z - z) / 8.0, 0.0, 1.0)
    var col := Color(1, 1, 1, fade)
    var kind: String = o["kind"]
    match kind:
        "vehicle":
            var art: String = o.get("art", "ob_cng")
            var h := 380.0 if art == "ob_bus" else 300.0
            draw_set_transform(foot + Vector2(0, -4 * s), 0.0, Vector2(1.0, 0.25))
            draw_circle(Vector2.ZERO, LANE_W * 0.42 * s, Color(0, 0, 0, 0.3 * fade))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            _tex_draw(Game.tex(art), foot, h * s, LANE_W * 0.95 * s, col)
        "low":
            var art2: String = o.get("art", "ob_barrier")
            if art2 == "ob_pothole":
                _tex_draw(Game.tex(art2), foot + Vector2(0, 20 * s), 70 * s, LANE_W * 0.8 * s, col)
            elif art2 == "ob_dog":
                _tex_draw(Game.tex(art2), foot, 120 * s, LANE_W * 0.7 * s, col)
            else:
                _tex_draw(Game.tex(art2), foot, 110 * s, LANE_W * 0.85 * s, col)
        "high":
            var top := 330.0 * s
            var low := 190.0 * s
            var hw := LANE_W * 0.5 * s
            draw_line(foot + Vector2(-hw, 0), foot + Vector2(-hw, -top - 20 * s), Color(0.35, 0.22, 0.15, fade), maxf(2.0, 9 * s))
            draw_line(foot + Vector2(hw, 0), foot + Vector2(hw, -top - 20 * s), Color(0.35, 0.22, 0.15, fade), maxf(2.0, 9 * s))
            draw_line(foot + Vector2(-hw, -top), foot + Vector2(hw, -top), Color(1, 1, 1, fade), maxf(1.0, 4 * s))
            var cols := [Color("#e74c3c"), Color("#2e86de"), Color("#27ae60"), Color("#f1c40f")]
            for k in range(4):
                var cx := foot.x - hw + (k + 0.5) * hw * 0.5
                var cw := hw * 0.21
                var c: Color = cols[(k + int(l)) % 4]
                c.a = fade
                draw_colored_polygon(PackedVector2Array([Vector2(cx - cw, foot.y - top), Vector2(cx + cw, foot.y - top), Vector2(cx + cw * 0.9, foot.y - low), Vector2(cx - cw * 0.9, foot.y - low)]), c)
        "coin":
            var lift := 40.0 * s
            if bool(o.get("high", false)):
                lift = 190.0 * s
            var cs := 64.0 * s * (0.75 + 0.25 * absf(sin(run_anim * 6.0 + z)))
            var t := Game.tex("ui_coin")
            if t:
                draw_texture_rect(t, Rect2(foot.x - cs * 0.5, foot.y - lift - 64 * s, cs, 64 * s), false, col)
        _:
            var icon := "pw_cha"
            if kind == "flower":
                icon = "pw_flower"
            elif kind == "shield":
                icon = "pw_jshield"
            var bob := sin(run_anim * 5.0) * 10.0 * s
            _tex_draw(Game.tex(icon), foot + Vector2(0, -50 * s + bob), 120 * s, 0.0, col)


func _draw_player() -> void:
    var x := _x(0.0, lane_pos)
    var hgt := _air_h()
    var foot := Vector2(x, PY - hgt)
    var sh := 1.0 - hgt / 400.0
    draw_set_transform(Vector2(x, PY - 6), 0.0, Vector2(1.0, 0.25))
    draw_circle(Vector2.ZERO, 70.0 * sh, Color(0, 0, 0, 0.35))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    var tex_name := "jb_run1" if int(run_anim * 8.0) % 2 == 0 else "jb_run2"
    var h := 250.0
    if state != "run" and state != "ready":
        tex_name = "jb_hit"
    elif hit_t > 0.0:
        tex_name = "jb_hit"
    elif hgt > 0.0:
        tex_name = "jb_jump"
    elif slide_t > 0.0:
        tex_name = "jb_slide"
        h = 140.0
    var col := Color.WHITE
    if boost_t > 0.0:
        col = Color(1.0, 0.9, 0.6)
    _tex_draw(Game.tex(tex_name), foot, h, 0.0, col)
    if shield:
        var t := Game.tex("pw_jshield")
        if t:
            draw_texture_rect(t, Rect2(x - 70, PY - 330, 140, 140), false, Color(1, 1, 1, 0.45))


func _draw_bou() -> void:
    var offs := [230.0, 150.0, 70.0, 10.0]
    var y: float = PY + float(offs[clampi(mistakes, 0, 3)]) + sin(run_anim * 12.0) * 6.0
    var tex_name := "bb_run1" if int(run_anim * 7.0) % 2 == 0 else "bb_run2"
    if mistakes >= 2 or state == "caught":
        tex_name = "bb_grab"
    if state == "ready":
        y = PY + 260
    _tex_draw(Game.tex(tex_name), Vector2(bou_x - 40, y), 330.0)


func on_back() -> bool:
    return false


func ci_poke() -> void:
    _begin()
    for i in range(6):
        _spawn_row()
    _move(1)
    _jump()
    for i in range(60):
        _update(0.05)
    _slide()
    for i in range(30):
        _update(0.05)
    queue_redraw()
    _crash({"done": false}, "low")
    _crash({"done": false}, "vehicle")
    _crash({"done": false}, "high")
