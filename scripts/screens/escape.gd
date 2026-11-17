extends Control
# ESCAPE FROM BOU: 3-lane Dhaka endless runner. Swipe left/right to dodge, swipe up to jump.

const D_FAR := 60.0
const K := 6.0
const PLAYER_D := 3.0
const ZONES := ["Gulshan", "Banani", "Farmgate", "Motijheel", "Old Dhaka", "Mirpur", "Sadarghat"]
const ZONE_TINT := [Color(1, 1, 1), Color(1, 0.95, 0.9), Color(1, 0.9, 0.85), Color(0.95, 0.95, 1), Color(1, 0.88, 0.75), Color(0.9, 1, 0.92), Color(0.85, 0.9, 1)]

var S := Vector2.ZERO
var vp := Vector2.ZERO
var bg_rect := Rect2()
var bg_tex: Texture2D
var state := "ready"
var lane := 1
var lane_x := 1.0
var jump_t := 0.0
var speed := 14.0
var dist := 0.0
var scroll := 0.0
var coins := 0
var gap := 1.0
var items := []
var spawn_d := 20.0
var boost_t := 0.0
var shield := false
var slow_t := 0.0
var zone := 0
var step_t := 0.0
var press_pos := Vector2.ZERO
var pressing := false
var jam: Node2D
var bou: Node2D
var hud_dist: Label
var hud_coin: Label
var gap_bar: ProgressBar
var power_label: Label
var font: Font


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    font = ThemeDB.fallback_font
    bg_tex = Game.tex("bg_street")
    bg_rect = Game.cover_rect(bg_tex.get_size(), S)
    vp = Game.cover_point("bg_street", S, Vector2(0.5, 0.285))
    Game.music("run")
    jam = Game.make_char("jamai", "run", 300)
    add_child(jam)
    bou = Game.make_char("bou", "run", 330)
    add_child(bou)
    Game.top_bar(self, "ESCAPE FROM BOU", S)
    hud_dist = Game.label("0 m", 40, Color.WHITE, 10)
    hud_dist.position = Vector2(20, 100)
    add_child(hud_dist)
    add_child(Game.icon_rect("icon_coin", Rect2(S.x - 170, 104, 44, 44)))
    hud_coin = Game.label("0", 34, Color("#ffd23f"), 8)
    hud_coin.position = Vector2(S.x - 120, 104)
    add_child(hud_coin)
    Game.clabel(self, "BOU", Rect2(16, 156, 70, 30), 20, Color("#ff6b6b"), 5)
    gap_bar = Game.bar(self, Rect2(86, 160, S.x * 0.5, 22), Color("#2ecc71"), 100)
    power_label = Game.label("", 26, Color("#7fdbff"), 8)
    power_label.position = Vector2(20, 196)
    add_child(power_label)
    _place_chars()
    _show_ready()


func _show_ready() -> void:
    state = "ready"
    var p := Game.panel(Rect2(40, S.y * 0.3, S.x - 80, 330))
    p.name = "ReadyPanel"
    add_child(p)
    Game.clabel(p, "RUN, JAMAI, RUN!", Rect2(0, 20, S.x - 80, 60), 40, Color("#ffd23f"))
    Game.clabel(p, "Swipe LEFT / RIGHT to dodge\nSwipe UP to jump potholes\nGrab Taka, Cha (boost), Flowers (distract Bou) and Shields", Rect2(20, 90, S.x - 120, 150), 23)
    var b := Game.button("START", Color("#27ae60"), Vector2(300, 80), 32)
    b.position = Vector2((S.x - 80) * 0.5 - 150, 236)
    b.pressed.connect(_begin)
    p.add_child(b)
    p.mouse_filter = Control.MOUSE_FILTER_STOP


func _begin() -> void:
    var p = get_node_or_null("ReadyPanel")
    if p:
        p.queue_free()
    state = "run"
    lane = 1
    lane_x = 1.0
    speed = 14.0
    dist = 0.0
    coins = 0
    gap = 1.0
    items.clear()
    spawn_d = 18.0
    boost_t = 0.0
    shield = false
    slow_t = 0.0
    zone = 0
    jump_t = 0.0
    Game.set_pose(jam, "run")
    Game.set_pose(bou, "run")
    Game.toast("Zone: " + ZONES[0], Color("#ffd23f"))


# --------------------------------------------------------- perspective helpers
func _f(d: float) -> float:
    return K / (max(d, -2.5) + K)


func _sy(d: float) -> float:
    return vp.y + (S.y - vp.y) * _f(d)


func _sx(d: float, offset: float) -> float:
    return vp.x + offset * _f(d) * S.x * 0.36


func _quad(d1: float, d2: float, o1: float, o2: float, col: Color) -> void:
    var pts := PackedVector2Array([
        Vector2(_sx(d1, o1), _sy(d1)), Vector2(_sx(d1, o2), _sy(d1)),
        Vector2(_sx(d2, o2), _sy(d2)), Vector2(_sx(d2, o1), _sy(d2))])
    draw_colored_polygon(pts, col)


# --------------------------------------------------------- update
func _process(delta: float) -> void:
    if state == "run":
        _update(delta)
    _place_chars()
    queue_redraw()


func _update(delta: float) -> void:
    var spd := speed
    if slow_t > 0.0:
        slow_t -= delta
        spd *= 0.65
    if boost_t > 0.0:
        boost_t -= delta
        spd *= 1.35
        power_label.text = "CHA POWER! %.1fs" % boost_t
    else:
        power_label.text = "SHIELD READY" if shield else ""
    speed = min(34.0, speed + delta * 0.22)
    dist += spd * delta
    scroll += spd * delta
    jump_t = max(0.0, jump_t - delta)
    lane_x = move_toward(lane_x, float(lane), delta * 9.0)
    gap = min(1.0, gap + delta * 0.025)
    gap_bar.value = gap * 100.0
    hud_dist.text = "%d m" % int(dist)
    var z := int(dist / 600.0) % ZONES.size()
    if z != zone:
        zone = z
        Game.toast("Zone: " + ZONES[zone], Color("#ffd23f"))
        Game.sfx("power")
    spawn_d -= spd * delta
    if spawn_d <= 0.0:
        _spawn()
        spawn_d = randf_range(7.0, 12.0) * clampf(18.0 / speed, 0.55, 1.2) + 4.0
    var keep := []
    for it in items:
        it["d"] = float(it["d"]) - spd * delta
        var d: float = it["d"]
        if not it["done"] and d <= PLAYER_D + 0.6 and d >= PLAYER_D - 0.9:
            if abs(float(it["lane"]) - lane_x) < 0.5:
                _collide(it)
        if d > -3.0 and not (it["done"] and it["kind"] in ["coin", "cha", "flower", "shield"]):
            keep.append(it)
    items = keep


func _spawn() -> void:
    var r := randf()
    var kinds := ["pothole", "puddle", "rickshaw", "cng", "stall"]
    var kind: String = kinds.pick_random()
    if r < 0.3:
        kind = "coin"
    elif r < 0.36:
        kind = "cha"
    elif r < 0.41:
        kind = "flower"
    elif r < 0.45:
        kind = "shield"
    var ln := randi_range(0, 2)
    if kind == "coin":
        for k in range(4):
            items.append({"kind": "coin", "lane": ln, "d": D_FAR + k * 2.2, "done": false})
    else:
        items.append({"kind": kind, "lane": ln, "d": D_FAR, "done": false})
        if randf() < 0.25 and kind in ["rickshaw", "cng", "stall"]:
            var other := (ln + randi_range(1, 2)) % 3
            items.append({"kind": "pothole", "lane": other, "d": D_FAR, "done": false})


func _collide(it: Dictionary) -> void:
    var kind: String = it["kind"]
    match kind:
        "coin":
            it["done"] = true
            coins += 1
            hud_coin.text = str(coins)
            Game.sfx("coin")
        "cha":
            it["done"] = true
            boost_t = 3.5
            Game.sfx("power")
            Game.float_text(self, "CHA POWER!", Game.char_center(jam), Color("#ffb347"), 40)
        "flower":
            it["done"] = true
            gap = min(1.0, gap + 0.45)
            Game.sfx("heal")
            Game.float_text(self, "FLOWERS! Bou is distracted", Game.char_center(jam), Color("#ff9ecb"), 32)
            Game.bubble(self, "Awww... phool!", Vector2(bou.position.x, S.y - 380), Color("#ffe3ec"), 1.2, 200)
        "shield":
            it["done"] = true
            shield = true
            Game.sfx("power")
            Game.float_text(self, "PILLOW SHIELD!", Game.char_center(jam), Color("#7fdbff"), 36)
        _:
            var low := kind == "pothole" or kind == "puddle"
            if low and jump_t > 0.15:
                return
            if boost_t > 0.0:
                it["done"] = true
                Game.float_text(self, "SMASH!", Game.char_center(jam), Color.WHITE, 36)
                return
            it["done"] = true
            if shield:
                shield = false
                Game.sfx("boing")
                Game.float_text(self, "SHIELD SAVED YOU!", Game.char_center(jam), Color("#7fdbff"), 34)
                return
            gap -= 0.34
            slow_t = 1.0
            Game.sfx("hit")
            Game.vibrate(60)
            Game.shake(self, 14, 0.3)
            Game.set_pose(jam, "hit")
            var tw := create_tween()
            tw.tween_interval(0.45)
            tw.tween_callback(_back_to_run)
            Game.bubble(self, ["Pothole!!", "Rickshaw mama!!", "CNG!! Sorry!!", "Ouch!"].pick_random(), Vector2(jam.position.x, jam.position.y - 380), Color("#e3f2ff"), 0.9, 200)
            if gap <= 0.0:
                _caught()


func _back_to_run() -> void:
    if state == "run":
        Game.set_pose(jam, "run")


func _caught() -> void:
    state = "over"
    Game.set_pose(jam, "hit")
    Game.set_pose(bou, "attack")
    Game.sfx("bonk")
    Game.float_text(self, "CAUGHT!", Vector2(S.x * 0.5, S.y * 0.35), Color("#ff3b3b"), 70)
    var meters := int(dist)
    var taka := coins * 3 + meters / 10
    var stars := 0
    if meters >= 1000:
        stars = 1
    if meters >= 2500:
        stars = 2
    Game.add_rewards(taka, stars, 0)
    var new_best := Game.set_best("run", meters)
    Game.report("run", meters)
    if meters >= 1000:
        Game.unlock("runner_1000")
    if meters >= 3000:
        Game.unlock("runner_3000")
    var lines := ["Distance: %d m" % meters, "Taka collected: %d" % coins, "Reward: +%d Taka  +%d stars" % [taka, stars]]
    lines.append("NEW BEST!" if new_best else "Best: %d m" % Game.get_best("run"))
    var tw := create_tween()
    tw.tween_interval(1.0)
    tw.tween_callback(Game.result_panel.bind(self, S, "BOU CAUGHT YOU!", lines, _begin, new_best))


func _place_chars() -> void:
    if jam == null:
        return
    var jy := _sy(PLAYER_D)
    var jx := _sx(PLAYER_D, lane_x - 1.0)
    var hop := 0.0
    if jump_t > 0.0:
        var t := 1.0 - jump_t / 0.7
        hop = sin(t * PI) * 150.0
    step_t += get_process_delta_time()
    if state == "run" and step_t > 0.16:
        step_t = 0.0
        var s: Sprite2D = jam.get_node("S")
        if jam.get_meta("pose") == "run":
            s.flip_h = not s.flip_h
    jam.position = Vector2(jx, jy - hop - absf(sin(dist * 1.3)) * 10.0)
    var by := S.y + 230.0 - (1.0 - gap) * 300.0
    var bx: float = lerpf(bou.position.x, jx - 40.0, 0.06)
    bou.position = Vector2(bx, by + absf(sin(dist * 1.5)) * 12.0)


# --------------------------------------------------------- drawing
func _draw() -> void:
    draw_texture_rect(bg_tex, bg_rect, false, ZONE_TINT[zone])
    # road
    _quad(D_FAR, -2.5, -1.75, 1.75, Color(0.36, 0.33, 0.34))
    # curbs
    var seg := 2.0
    var d := D_FAR
    while d > -2.5:
        var d2: float = max(-2.5, d - seg)
        var idx := int(floor((d + scroll) / seg))
        var col := Color(0.95, 0.95, 0.92) if idx % 2 == 0 else Color(0.12, 0.12, 0.14)
        _quad(d, d2, -1.95, -1.75, col)
        _quad(d, d2, 1.75, 1.95, col)
        if idx % 2 == 0:
            _quad(d, d2, -0.53, -0.47, Color(1, 1, 0.95, 0.9))
            _quad(d, d2, 0.47, 0.53, Color(1, 1, 0.95, 0.9))
        d = d2
    # items far to near
    var sorted := items.duplicate()
    sorted.sort_custom(_far_first)
    for it in sorted:
        if it["done"]:
            continue
        _draw_item(it)


func _far_first(a, b) -> bool:
    return float(a["d"]) > float(b["d"])


func _draw_item(it: Dictionary) -> void:
    var d: float = it["d"]
    if d > D_FAR or d < -2.4:
        return
    var f := _f(d)
    var p := Vector2(_sx(d, float(it["lane"]) - 1.0), _sy(d))
    var w := f * S.x * 0.3
    var kind: String = it["kind"]
    match kind:
        "pothole":
            draw_set_transform(p, 0.0, Vector2(1.0, 0.32))
            draw_circle(Vector2.ZERO, w * 0.5, Color(0.36, 0.24, 0.16))
            draw_circle(Vector2.ZERO, w * 0.42, Color(0.1, 0.07, 0.06))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        "puddle":
            draw_set_transform(p, 0.0, Vector2(1.0, 0.3))
            draw_circle(Vector2.ZERO, w * 0.55, Color(0.35, 0.55, 0.8, 0.85))
            draw_circle(Vector2(-w * 0.15, -w * 0.1), w * 0.2, Color(0.8, 0.9, 1.0, 0.7))
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        "rickshaw":
            var h := w * 1.1
            draw_rect(Rect2(p.x - w * 0.42, p.y - h * 0.55, w * 0.84, h * 0.3), Color(0.85, 0.15, 0.2))
            draw_circle(Vector2(p.x, p.y - h * 0.62), w * 0.42, Color(0.15, 0.35, 0.75))
            draw_circle(Vector2(p.x, p.y - h * 0.62), w * 0.3, Color(0.95, 0.75, 0.2))
            draw_circle(Vector2(p.x, p.y - h * 0.62), w * 0.16, Color(0.9, 0.2, 0.45))
            draw_rect(Rect2(p.x - w * 0.5, p.y - h * 0.28, w, h * 0.1), Color(0.2, 0.55, 0.3))
            draw_circle(Vector2(p.x - w * 0.36, p.y - h * 0.12), w * 0.14, Color(0.1, 0.1, 0.1))
            draw_circle(Vector2(p.x + w * 0.36, p.y - h * 0.12), w * 0.14, Color(0.1, 0.1, 0.1))
        "cng":
            var h2 := w * 1.05
            draw_rect(Rect2(p.x - w * 0.45, p.y - h2 * 0.75, w * 0.9, h2 * 0.65), Color(0.15, 0.6, 0.25))
            draw_rect(Rect2(p.x - w * 0.48, p.y - h2 * 0.85, w * 0.96, h2 * 0.16), Color(0.08, 0.08, 0.1))
            draw_rect(Rect2(p.x - w * 0.3, p.y - h2 * 0.62, w * 0.6, h2 * 0.22), Color(0.6, 0.8, 0.9))
            draw_rect(Rect2(p.x - w * 0.38, p.y - h2 * 0.3, w * 0.12, h2 * 0.08), Color(1, 0.4, 0.2))
            draw_rect(Rect2(p.x + w * 0.26, p.y - h2 * 0.3, w * 0.12, h2 * 0.08), Color(1, 0.4, 0.2))
            draw_circle(Vector2(p.x - w * 0.3, p.y - h2 * 0.08), w * 0.11, Color(0.1, 0.1, 0.1))
            draw_circle(Vector2(p.x + w * 0.3, p.y - h2 * 0.08), w * 0.11, Color(0.1, 0.1, 0.1))
        "stall":
            var h3 := w * 1.0
            draw_rect(Rect2(p.x - w * 0.42, p.y - h3 * 0.45, w * 0.84, h3 * 0.45), Color(0.55, 0.35, 0.2))
            draw_rect(Rect2(p.x - w * 0.42, p.y - h3 * 0.45, w * 0.84, h3 * 0.08), Color(0.35, 0.2, 0.1))
            draw_rect(Rect2(p.x - w * 0.03, p.y - h3 * 1.0, w * 0.06, h3 * 0.55), Color(0.3, 0.3, 0.3))
            var umb := PackedVector2Array([Vector2(p.x - w * 0.6, p.y - h3 * 0.85), Vector2(p.x, p.y - h3 * 1.15), Vector2(p.x + w * 0.6, p.y - h3 * 0.85)])
            draw_colored_polygon(umb, Color(0.85, 0.2, 0.2))
            draw_circle(Vector2(p.x - w * 0.15, p.y - h3 * 0.52), w * 0.08, Color(1, 1, 1))
            draw_circle(Vector2(p.x + w * 0.15, p.y - h3 * 0.52), w * 0.08, Color(1, 1, 1))
        _:
            var icon := "icon_coin"
            if kind == "cha":
                icon = "icon_cha"
            elif kind == "flower":
                icon = "icon_flowers"
            elif kind == "shield":
                icon = "icon_shield"
            var t := Game.tex(icon)
            var sz := w * (0.5 if kind == "coin" else 0.75)
            var bob := sin(Time.get_ticks_msec() * 0.008 + d) * sz * 0.08
            draw_texture_rect(t, Rect2(p.x - sz * 0.5, p.y - sz * 1.15 + bob, sz, sz), false)


# --------------------------------------------------------- input
func _gui_input(event) -> void:
    if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.pressed:
        press_pos = event.position
        pressing = true
        return
    if not pressing or state != "run":
        return
    pressing = false
    var dv: Vector2 = event.position - press_pos
    if absf(dv.x) > 40 and absf(dv.x) > absf(dv.y):
        _move(1 if dv.x > 0 else -1)
    elif dv.y < -40:
        _jump()
    elif press_pos.y > 96:
        if press_pos.x < S.x * 0.33:
            _move(-1)
        elif press_pos.x > S.x * 0.67:
            _move(1)
        else:
            _jump()


func _move(dir: int) -> void:
    var nl := clampi(lane + dir, 0, 2)
    if nl != lane:
        lane = nl
        Game.sfx("whoosh", 1.3)


func _jump() -> void:
    if jump_t <= 0.0:
        jump_t = 0.7
        Game.sfx("boing", 1.4)


func ci_poke() -> void:
    _begin()
    _spawn()
    _spawn()
    _move(1)
    _jump()
    for i in range(30):
        _update(0.1)
    queue_redraw()
    _caught()
