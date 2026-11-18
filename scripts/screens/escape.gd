extends Control
# ESCAPE FROM BOU: side-scrolling Dhaka runner.
# Swipe UP / tap JUMP to jump. Swipe DOWN / tap SLIDE to slide.
# 3 mistakes and Bou catches you. Clean running pushes her back.

const GROUND_UV := 0.845
const GRAVITY := 3000.0
const JUMP_V := 1180.0
const SLIDE_TIME := 0.75
const CLEAN_TIME := 8.0
const LOW := ["pothole", "puddle", "barrier", "dog", "teacart", "rickshaw"]
const SIZES := {"pothole": Vector2(150, 34), "puddle": Vector2(160, 30), "barrier": Vector2(140, 92), "dog": Vector2(130, 96), "teacart": Vector2(150, 150), "rickshaw": Vector2(150, 150)}
const ZONES := ["Gulshan", "Banani", "Farmgate", "Motijheel", "Old Dhaka", "Mirpur", "Sadarghat"]

var S := Vector2.ZERO
var bg_tex: Texture2D
var bg_w := 1280.0
var bg_h := 853.0
var G := 580.0
var JX := 520.0
var state := "ready"
var scroll := 0.0
var speed := 430.0
var y_off := 0.0
var vy := 0.0
var on_ground := true
var slide_t := 0.0
var mistakes := 0
var clean_t := 0.0
var invuln := 0.0
var boost := 0.0
var coins := 0
var items := []
var traffic := []
var spawn_gap := 700.0
var traffic_t := 3.0
var throw_t := 9.0
var zone := 0
var run_t := 0.0
var jam: Node2D
var bou: Node2D
var bou_frame := 0
var hud_dist: Label
var hud_coin: Label
var hearts := []
var power_label: Label
var press_pos := Vector2.ZERO
var pressing := false


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    bg_tex = Game.tex("landscape_runner_side")
    var ts := Vector2(1600, 1067)
    if bg_tex:
        ts = bg_tex.get_size()
    var sc: float = maxf(S.x / ts.x, S.y / ts.y)
    bg_w = ts.x * sc
    bg_h = ts.y * sc
    G = S.y - bg_h * (1.0 - GROUND_UV)
    JX = S.x * 0.42
    Game.music("run")
    bou = Game.make_char("bou", "run", 250)
    add_child(bou)
    jam = Game.make_char("jamai", "run", 230)
    add_child(jam)
    Game.top_bar(self, "ESCAPE FROM BOU", S)
    hud_dist = Game.label("0 m", 38, Color.WHITE, 10)
    hud_dist.position = Vector2(20, 78)
    add_child(hud_dist)
    add_child(Game.icon_rect("ui_coin", Rect2(20, 128, 44, 44)))
    hud_coin = Game.label("0", 30, Game.C_GOLD, 8)
    hud_coin.position = Vector2(70, 130)
    add_child(hud_coin)
    for i in range(3):
        var h := Game.icon_rect("ui_heart", Rect2(S.x - 70 - i * 58, 80, 52, 52))
        add_child(h)
        hearts.append(h)
    Game.llabel(self, "LIVES", Rect2(S.x - 280, 86, 90, 40), 18, Color.WHITE, 5)
    power_label = Game.label("", 26, Color("#7fdbff"), 8)
    power_label.position = Vector2(20, 176)
    add_child(power_label)
    var sb := Game.button("SLIDE", Color(0.42, 0.25, 0.62, 0.85), Vector2(170, 96), 28)
    sb.position = Vector2(18, S.y - 112)
    sb.button_down.connect(_slide)
    add_child(sb)
    var jb := Game.button("JUMP", Color(0.85, 0.45, 0.15, 0.85), Vector2(170, 96), 28)
    jb.position = Vector2(S.x - 188, S.y - 112)
    jb.button_down.connect(_jump)
    add_child(jb)
    _place()
    _show_ready()


func _show_ready() -> void:
    state = "ready"
    var p := Game.panel(Rect2(S.x * 0.5 - 330, S.y * 0.5 - 170, 660, 340))
    p.name = "ReadyPanel"
    p.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(p)
    Game.clabel(p, "RUN, JAMAI, RUN!", Rect2(0, 14, 660, 56), 40, Game.C_GOLD)
    Game.clabel(p, "JUMP over potholes, dogs, carts and rickshaws.\nSLIDE under Bou's flying juta and laundry lines.\n3 mistakes = CAUGHT.  Clean running pushes Bou back.\nCha = speed shield.  Flowers = Bou stops to smell them.", Rect2(24, 74, 612, 170), 21)
    var b := Game.button("START RUNNING", Color("#27ae60"), Vector2(320, 74), 28)
    b.position = Vector2(170, 250)
    b.pressed.connect(_begin)
    p.add_child(b)


func _begin() -> void:
    var p = get_node_or_null("ReadyPanel")
    if p:
        p.queue_free()
    state = "run"
    scroll = 0.0
    speed = 430.0
    y_off = 0.0
    vy = 0.0
    on_ground = true
    slide_t = 0.0
    mistakes = 0
    clean_t = 0.0
    invuln = 0.0
    boost = 0.0
    coins = 0
    items.clear()
    spawn_gap = 600.0
    throw_t = 9.0
    zone = 0
    hud_coin.text = "0"
    _update_hearts()
    Game.set_pose(jam, "run")
    Game.toast("Zone: " + ZONES[0], Game.C_GOLD)


# ------------------------------------------------------------------ controls
func _jump() -> void:
    if state != "run" or not on_ground:
        return
    vy = -JUMP_V
    on_ground = false
    slide_t = 0.0
    Game.set_pose(jam, "jump")
    Game.sfx("boing", 1.3)


func _slide() -> void:
    if state != "run":
        return
    if not on_ground:
        vy = maxf(vy, 900.0)
    slide_t = SLIDE_TIME
    Game.set_pose(jam, "slide")
    Game.sfx("whoosh", 1.2)


func _gui_input(event) -> void:
    if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
        return
    if event.pressed:
        press_pos = event.position
        pressing = true
        return
    if not pressing:
        return
    pressing = false
    var dv: Vector2 = event.position - press_pos
    if dv.y < -40 and absf(dv.y) > absf(dv.x):
        _jump()
    elif dv.y > 40 and absf(dv.y) > absf(dv.x):
        _slide()
    elif press_pos.y > 80:
        if press_pos.x > S.x * 0.5:
            _jump()
        else:
            _slide()


# ------------------------------------------------------------------ update
func _process(delta: float) -> void:
    if state == "run":
        _update(delta)
    _place()
    queue_redraw()


func _update(delta: float) -> void:
    var spd := speed * (1.35 if boost > 0.0 else 1.0)
    speed = minf(980.0, speed + delta * 9.0)
    scroll += spd * delta
    hud_dist.text = "%d m" % int(scroll / 40.0)
    run_t += delta
    if boost > 0.0:
        boost -= delta
        power_label.text = "CHA POWER! %.1fs" % boost
    else:
        power_label.text = ""
    invuln = maxf(0.0, invuln - delta)
    jam.modulate.a = 0.45 if invuln > 0.0 and int(invuln * 12) % 2 == 0 else 1.0
    # jump physics
    if not on_ground:
        vy += GRAVITY * delta
        y_off += vy * delta
        if y_off >= 0.0:
            y_off = 0.0
            vy = 0.0
            on_ground = true
            Game.set_pose(jam, "slide" if slide_t > 0.0 else "run")
    if slide_t > 0.0:
        slide_t -= delta
        if slide_t <= 0.0 and on_ground:
            Game.set_pose(jam, "run")
    # clean running pushes Bou back
    clean_t += delta
    if clean_t >= CLEAN_TIME and mistakes > 0:
        clean_t = 0.0
        mistakes -= 1
        _update_hearts()
        Game.float_text(self, "CLEAN RUN! Bou falls back", Vector2(S.x * 0.5, S.y * 0.32), Color("#7dff8a"), 34)
        Game.sfx("heal")
    var z := int(scroll / 40.0 / 500.0) % ZONES.size()
    if z != zone:
        zone = z
        Game.toast("Zone: " + ZONES[zone], Game.C_GOLD)
    # spawning
    spawn_gap -= spd * delta
    if spawn_gap <= 0.0:
        _spawn()
        spawn_gap = randf_range(520.0, 900.0) * clampf(speed / 600.0, 0.9, 1.4)
    throw_t -= delta
    if throw_t <= 0.0:
        throw_t = randf_range(7.0, 12.0)
        _bou_throw()
    traffic_t -= delta
    if traffic_t <= 0.0:
        traffic_t = randf_range(3.0, 7.0)
        var kinds := ["ob_bus", "ob_cng", "ob_cng", "ob_rickshaw"]
        traffic.append({"icon": kinds.pick_random(), "x": S.x + 300.0, "v": randf_range(-120.0, 160.0)})
    var keep_t := []
    for t in traffic:
        t["x"] = float(t["x"]) - (spd * 0.55 + float(t["v"])) * delta
        if float(t["x"]) > -400.0:
            keep_t.append(t)
    traffic = keep_t
    # items move + collide
    var keep := []
    for it in items:
        if it["kind"] == "juta":
            it["x"] = float(it["x"]) + 760.0 * delta
            it["rot"] = float(it["rot"]) + delta * 14.0
        else:
            it["x"] = float(it["x"]) - spd * delta
        if not it["done"]:
            _collide(it)
        if float(it["x"]) > -250.0 and float(it["x"]) < S.x + 400.0 and not it["done"]:
            keep.append(it)
    items = keep


func _spawn() -> void:
    var r := randf()
    var x := S.x + 160.0
    if r < 0.22:
        var high := randf() < 0.5
        for k in range(5):
            var yy := G - 60.0
            if high:
                yy = G - 140.0 - sin(PI * k / 4.0) * 140.0
            items.append({"kind": "coin", "x": x + k * 70.0, "y": yy, "done": false})
    elif r < 0.27:
        items.append({"kind": "cha", "x": x, "y": G - 230.0, "done": false})
    elif r < 0.31:
        items.append({"kind": "flower", "x": x, "y": G - 230.0, "done": false})
    elif r < 0.43:
        items.append({"kind": "laundry", "x": x, "y": G - 250.0, "done": false})
    else:
        var kind: String = LOW.pick_random()
        items.append({"kind": kind, "x": x, "y": G, "done": false})
        if randf() < 0.35:
            items.append({"kind": "coin", "x": x, "y": G - 280.0, "done": false})


func _bou_throw() -> void:
    Game.pose_then(bou, "attack", 0.5, "run")
    Game.bubble(self, "JUTA ASHCHE! SLIDE!", Vector2(bou.position.x + 120, G - 420), Color("#ffe3ec"), 1.0, 260)
    Game.sfx("whoosh")
    items.append({"kind": "juta", "x": bou.position.x + 60.0, "y": G - 170.0, "done": false, "rot": 0.0})


func _jam_box() -> Rect2:
    if slide_t > 0.0 and on_ground:
        return Rect2(JX - 70, G - 80, 140, 80)
    return Rect2(JX - 40, G + y_off - 210, 80, 205)


func _item_box(it: Dictionary) -> Rect2:
    var kind: String = it["kind"]
    var x: float = it["x"]
    match kind:
        "coin":
            return Rect2(x - 26, float(it["y"]) - 26, 52, 52)
        "cha", "flower":
            return Rect2(x - 40, float(it["y"]) - 40, 80, 80)
        "laundry":
            return Rect2(x - 80, G - 330, 160, 205)
        "juta":
            return Rect2(x - 34, float(it["y"]) - 24, 68, 48)
    var sz: Vector2 = SIZES[kind]
    var h := sz.y
    if kind == "pothole" or kind == "puddle":
        h = 30.0
    return Rect2(x - sz.x * 0.38, G - h, sz.x * 0.76, h)


func _collide(it: Dictionary) -> void:
    if not _jam_box().intersects(_item_box(it)):
        return
    var kind: String = it["kind"]
    match kind:
        "coin":
            it["done"] = true
            coins += 1
            hud_coin.text = str(coins)
            Game.sfx("coin", 1.2)
        "cha":
            it["done"] = true
            boost = 3.5
            invuln = 3.5
            Game.sfx("power")
            Game.float_text(self, "CHA POWER!", Game.char_head(jam), Color("#ffb347"), 40)
        "flower":
            it["done"] = true
            Game.sfx("heal")
            if mistakes > 0:
                mistakes -= 1
                _update_hearts()
            Game.float_text(self, "FLOWERS! Bou stops to smell them", Game.char_head(jam), Color("#ff9ecb"), 30)
            Game.bubble(self, "Awww... phool!", Vector2(bou.position.x + 60, G - 400), Color("#ffe3ec"), 1.2, 200)
        _:
            if invuln > 0.0:
                if boost > 0.0:
                    it["done"] = true
                    Game.float_text(self, "SMASH!", Game.char_head(jam), Color.WHITE, 36)
                return
            it["done"] = true
            _mistake(kind)


func _mistake(kind: String) -> void:
    mistakes += 1
    clean_t = 0.0
    invuln = 1.2
    _update_hearts()
    Game.sfx("hit")
    Game.vibrate(60)
    Game.shake(self, 12, 0.3)
    Game.pose_then(jam, "hit", 0.4, "run")
    var lines := {"pothole": "Pothole!!", "puddle": "Chhi! Pani!", "barrier": "Who put this here?!", "dog": "Bhai kukur, sorry!", "teacart": "Mama, sorry!", "rickshaw": "Rickshaw mama!!", "laundry": "Lungi in my face!", "juta": "OUCH! Juta!"}
    Game.bubble(self, str(lines.get(kind, "Ouch!")), Game.char_head(jam) + Vector2(0, -60), Color("#e3f2ff"), 0.9, 220)
    if mistakes >= 3:
        _caught()


func _update_hearts() -> void:
    for i in range(hearts.size()):
        var h: TextureRect = hearts[i]
        h.modulate = Color(1, 1, 1, 1) if i < 3 - mistakes else Color(0.25, 0.25, 0.3, 0.6)


func _caught() -> void:
    state = "over"
    Game.set_pose(jam, "hit")
    Game.set_pose(bou, "win")
    var tw := create_tween()
    tw.tween_property(bou, "position:x", JX - 110.0, 0.35)
    Game.sfx("bonk")
    Game.float_text(self, "CAUGHT!", Vector2(S.x * 0.5, S.y * 0.32), Color("#ff3b3b"), 70)
    var meters := int(scroll / 40.0)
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
    var lines := ["Distance: %d m" % meters, "Taka collected: %d" % coins, "Reward: +%d Taka   +%d stars" % [taka, stars]]
    lines.append("NEW BEST!" if new_best else "Best: %d m" % Game.get_best("run"))
    tw.tween_interval(1.0)
    tw.tween_callback(Game.result_panel.bind(self, S, "BOU CAUGHT YOU!", lines, _begin, new_best))


func _place() -> void:
    if jam == null:
        return
    var bob := 0.0
    if state == "run" and on_ground and slide_t <= 0.0:
        bob = -absf(sin(run_t * 14.0)) * 10.0
    jam.position = Vector2(JX, G + y_off + bob)
    jam.rotation = clampf(vy / 6000.0, -0.15, 0.15) if not on_ground else 0.0
    if state == "run":
        var target := lerpf(S.x * 0.04, JX - 170.0, float(mistakes) / 3.0)
        bou.position.x = lerpf(bou.position.x, target, 0.05)
        bou.position.y = G - absf(sin(run_t * 13.0)) * 12.0
    elif state == "ready":
        bou.position = Vector2(S.x * 0.04, G)


# ------------------------------------------------------------------ drawing
func _draw() -> void:
    if bg_tex:
        var top := S.y - bg_h
        var base := floori(scroll / bg_w)
        for i in range(3):
            var k := base + i
            var x := k * bg_w - scroll
            if absi(k) % 2 == 1:
                draw_set_transform(Vector2(x + bg_w, top), 0.0, Vector2(-1, 1))
                draw_texture_rect(bg_tex, Rect2(0, 0, bg_w, bg_h), false)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            else:
                draw_texture_rect(bg_tex, Rect2(x, top, bg_w, bg_h), false)
    # road traffic behind the footpath
    var road_y := S.y - bg_h * (1.0 - 0.705)
    for t in traffic:
        var tx: Texture2D = Game.tex(str(t["icon"]))
        if tx:
            var h := 150.0 if t["icon"] == "ob_bus" else 120.0
            var w := h * tx.get_width() / float(tx.get_height())
            draw_texture_rect(tx, Rect2(float(t["x"]) - w * 0.5, road_y - h, w, h), false, Color(0.92, 0.9, 0.9))
    for it in items:
        if not it["done"]:
            _draw_item(it)


func _draw_item(it: Dictionary) -> void:
    var kind: String = it["kind"]
    var x: float = it["x"]
    match kind:
        "coin":
            var t := Game.tex("ui_coin")
            var s := 54.0 * (0.8 + 0.2 * absf(sin(run_t * 6.0 + x * 0.01)))
            draw_texture_rect(t, Rect2(x - s * 0.5, float(it["y"]) - 27, s, 54), false)
        "cha", "flower":
            var t2 := Game.tex("pw_cha" if kind == "cha" else "pw_flower")
            var bobv := sin(run_t * 5.0) * 8.0
            draw_texture_rect(t2, Rect2(x - 45, float(it["y"]) - 45 + bobv, 90, 90), false)
        "laundry":
            draw_line(Vector2(x - 120, G - 360), Vector2(x - 120, G), Color(0.35, 0.25, 0.2), 8.0)
            draw_line(Vector2(x + 120, G - 360), Vector2(x + 120, G), Color(0.35, 0.25, 0.2), 8.0)
            draw_line(Vector2(x - 120, G - 330), Vector2(x + 120, G - 330), Color(0.95, 0.95, 0.95), 4.0)
            var cols := [Color("#e74c3c"), Color("#2e86de"), Color("#27ae60")]
            for k in range(3):
                var cx := x - 80 + k * 80
                var pts := PackedVector2Array([Vector2(cx - 34, G - 330), Vector2(cx + 34, G - 330), Vector2(cx + 30, G - 135), Vector2(cx - 30, G - 135)])
                draw_colored_polygon(pts, cols[k])
                for s2 in range(4):
                    draw_line(Vector2(cx - 30, G - 300 + s2 * 44), Vector2(cx + 30, G - 300 + s2 * 44), Color(1, 1, 1, 0.35), 3.0)
        "juta":
            var tj := Game.tex("pw_juta")
            draw_set_transform(Vector2(x, float(it["y"])), float(it["rot"]), Vector2.ONE)
            draw_texture_rect(tj, Rect2(-50, -50, 100, 100), false)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
        _:
            var tx := Game.tex("ob_" + kind)
            if tx == null:
                return
            var sz: Vector2 = SIZES[kind]
            var w := sz.x
            var h := w * tx.get_height() / float(tx.get_width())
            var flat := kind == "pothole" or kind == "puddle"
            if flat:
                h = sz.y * 1.4
            var oy := 0.0
            if kind == "dog":
                oy = -absf(sin(run_t * 12.0)) * 6.0
            var top_y := G - h + (h * 0.35 if flat else 0.0) + oy
            if kind == "dog":
                draw_set_transform(Vector2(x, 0), 0.0, Vector2(-1, 1))
                draw_texture_rect(tx, Rect2(-w * 0.5, top_y, w, h), false)
                draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
            else:
                draw_texture_rect(tx, Rect2(x - w * 0.5, top_y, w, h), false)


func on_back() -> bool:
    return false


func ci_poke() -> void:
    _begin()
    _spawn()
    _bou_throw()
    _jump()
    for i in range(40):
        _update(0.05)
    _slide()
    for i in range(20):
        _update(0.05)
    queue_redraw()
    _mistake("dog")
    _mistake("pothole")
    _mistake("juta")
