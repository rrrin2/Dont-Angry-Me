extends Control
# COUPLE CHAOS: co-op challenges on ONE phone. Left side = Bou, right side = Jamai.

const CHALLENGES := [
    ["laundry", "ROOFTOP LAUNDRY RESCUE", "Rain is coming! Catch 25 clothes together. Avoid crow droppings!", "bg_rooftop"],
    ["blackout", "LOAD-SHEDDING HUNT", "Lights out! Use two torches to find 6 things before the generator dies.", "bg_apartment"],
    ["guests", "GUESTS ARE COMING!", "Doorbell in 30 seconds! Tidy up 16 messy things together.", "bg_apartment"],
]
const CLOTH_COLORS := [Color("#e74c3c"), Color("#3498db"), Color("#f1c40f"), Color("#9b59b6"), Color("#1abc9c"), Color("#e67e22")]

var S := Vector2.ZERO
var mode := ""
var state := "menu"
var bg_tex: Texture2D
var bg_rect := Rect2()
var menu_layer: Control
var bou: Node2D
var jam: Node2D
var bou_x := 0.0
var jam_x := 0.0
var touches := {}
var touch_seen := false
var objs := []
var spawn_t := 0.0
var caught := 0
var missed := 0
var poops := 0
var time_left := 45.0
var goal := 25
var hud: Label
var hud2: Label
var dark: ColorRect
var light_a := Vector2.ZERO
var light_b := Vector2.ZERO
var font: Font


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    font = ThemeDB.fallback_font
    Game.music("home")
    _menu()


func _menu() -> void:
    state = "menu"
    mode = ""
    for c in get_children():
        c.queue_free()
    bg_tex = Game.tex("bg_rooftop")
    bg_rect = Game.cover_rect(bg_tex.get_size(), S)
    menu_layer = Control.new()
    menu_layer.size = S
    menu_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(menu_layer)
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.02, 0.08, 0.5)
    dim.size = S
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_layer.add_child(dim)
    var b := Game.make_char("bou", "idle", 250)
    b.position = Vector2(S.x * 0.3, 380)
    menu_layer.add_child(b)
    var j := Game.make_char("jamai", "idle", 240)
    j.position = Vector2(S.x * 0.7, 380)
    menu_layer.add_child(j)
    Game.clabel(menu_layer, "Play together on one phone: Bou on the LEFT, Jamai on the RIGHT. Or play both sides yourself!", Rect2(30, 390, S.x - 60, 90), 22)
    for i in range(CHALLENGES.size()):
        var c: Array = CHALLENGES[i]
        var done: bool = Game.data["coop_clear"].has(c[0])
        var t := Game.tile(str(c[1]) + ("  (CLEARED)" if done else ""), str(c[2]), ["icon_heart", "icon_star", "icon_sorry"][i], Color(["#25a065", "#2c3e8f", "#c0602a"][i]), Vector2(S.x - 40, 170))
        t.position = Vector2(20, 500 + i * 186)
        t.pressed.connect(_start.bind(i))
        menu_layer.add_child(t)
    Game.top_bar(self, "COUPLE CHAOS", S)
    queue_redraw()


func _start(i: int) -> void:
    var c: Array = CHALLENGES[i]
    mode = c[0]
    for ch in get_children():
        ch.queue_free()
    bg_tex = Game.tex(c[3])
    bg_rect = Game.cover_rect(bg_tex.get_size(), S)
    objs.clear()
    touches.clear()
    caught = 0
    missed = 0
    poops = 0
    spawn_t = 0.5
    bou_x = S.x * 0.25
    jam_x = S.x * 0.75
    light_a = Vector2(S.x * 0.28, S.y * 0.5)
    light_b = Vector2(S.x * 0.72, S.y * 0.5)
    if mode == "laundry":
        time_left = 45.0
        goal = 25
        bou = Game.make_char("bou", "idle", 250)
        jam = Game.make_char("jamai", "idle", 240)
        add_child(bou)
        add_child(jam)
    elif mode == "blackout":
        time_left = 45.0
        goal = 6
        var icons := ["icon_cha", "icon_coin", "icon_star", "icon_flowers", "icon_pillow", "icon_slipper"]
        for k in range(6):
            var pos := Vector2(randf_range(70, S.x - 70), randf_range(S.y * 0.2, S.y * 0.88))
            objs.append({"icon": icons[k], "pos": pos, "done": false})
        dark = ColorRect.new()
        dark.size = S
        dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
        var mat := ShaderMaterial.new()
        mat.shader = load("res://shaders/torch.gdshader")
        mat.set_shader_parameter("aspect", S.x / S.y)
        dark.material = mat
        add_child(dark)
    else:
        time_left = 30.0
        goal = 16
        var icons2 := ["icon_slipper", "icon_pillow", "icon_jharu", "icon_cha", "icon_flowers", "icon_bat"]
        for k in range(16):
            var pos2 := Vector2(randf_range(60, S.x - 60), randf_range(S.y * 0.32, S.y * 0.9))
            objs.append({"icon": icons2[k % icons2.size()], "pos": pos2, "done": false, "rot": randf_range(-0.6, 0.6)})
        bou = Game.make_char("bou", "idle", 200)
        bou.position = Vector2(S.x * 0.12, S.y * 0.32)
        jam = Game.make_char("jamai", "idle", 190)
        jam.position = Vector2(S.x * 0.88, S.y * 0.32)
        add_child(bou)
        add_child(jam)
    Game.top_bar(self, str(c[1]), S)
    hud = Game.label("", 30, Color("#ffd23f"), 8)
    hud.position = Vector2(20, 100)
    add_child(hud)
    hud2 = Game.label("", 30, Color.WHITE, 8)
    hud2.position = Vector2(S.x - 130, 100)
    add_child(hud2)
    var line := Color(1, 1, 1, 0.25)
    var div := ColorRect.new()
    div.color = line
    div.position = Vector2(S.x * 0.5 - 2, 150)
    div.size = Vector2(4, S.y - 150)
    div.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if mode == "laundry":
        add_child(div)
    state = "play"
    Game.toast(str(c[2]), Color.WHITE)
    _update_hud()


func _update_hud() -> void:
    if hud == null:
        return
    if mode == "laundry":
        hud.text = "Saved %d/%d   Missed %d/8" % [caught, goal, missed]
    elif mode == "blackout":
        hud.text = "Found %d/%d" % [caught, goal]
    else:
        hud.text = "Tidied %d/%d" % [caught, goal]
    hud2.text = "%ds" % int(ceil(maxf(time_left, 0.0)))


func _process(delta: float) -> void:
    if state == "play":
        time_left -= delta
        if mode == "laundry":
            _laundry(delta)
        elif mode == "blackout":
            var m: ShaderMaterial = dark.material
            m.set_shader_parameter("l1", light_a / S)
            m.set_shader_parameter("l2", light_b / S)
        if time_left <= 0.0:
            _end(caught >= goal)
        _update_hud()
    queue_redraw()


func _laundry(delta: float) -> void:
    spawn_t -= delta
    if spawn_t <= 0.0:
        spawn_t = randf_range(0.45, 0.85)
        var kind := "cloth"
        if randf() < 0.18:
            kind = "poop"
        objs.append({"kind": kind, "pos": Vector2(randf_range(50, S.x - 50), 150), "vy": randf_range(160, 260), "sway": randf_range(0, TAU), "col": CLOTH_COLORS.pick_random()})
    var basket_y := S.y - 330.0
    var keep := []
    for o in objs:
        o["sway"] = float(o["sway"]) + delta * 3.0
        var p: Vector2 = o["pos"]
        p.y += float(o["vy"]) * delta
        p.x += sin(float(o["sway"])) * 60.0 * delta
        o["pos"] = p
        var got := false
        if p.y > basket_y - 20 and p.y < basket_y + 40:
            for cx in [bou_x, jam_x]:
                if absf(p.x - cx) < 85:
                    got = true
        if got:
            if o["kind"] == "cloth":
                caught += 1
                Game.sfx("coin", 1.2)
                Game.burst(self, p, o["col"], 6, "")
                if caught >= goal:
                    _end(true)
            else:
                poops += 1
                Game.sfx("bonk")
                Game.vibrate(40)
                Game.float_text(self, "EEW! Crow!", p, Color(0.9, 0.9, 0.9), 34)
                if poops >= 3:
                    _end(false)
            continue
        if p.y > S.y + 20:
            if o["kind"] == "cloth":
                missed += 1
                Game.sfx("miss")
                if missed >= 8:
                    _end(false)
            continue
        keep.append(o)
    objs = keep
    if bou:
        bou.position = Vector2(bou_x, S.y - 70)
    if jam:
        jam.position = Vector2(jam_x, S.y - 70)


func _draw() -> void:
    if bg_tex:
        draw_texture_rect(bg_tex, bg_rect, false)
    if mode == "laundry":
        draw_line(Vector2(0, 150), Vector2(S.x, 150), Color(1, 1, 1, 0.8), 3.0)
        for o in objs:
            var p: Vector2 = o["pos"]
            if o["kind"] == "cloth":
                _draw_shirt(p, o["col"], sin(float(o["sway"])) * 0.3)
            else:
                draw_circle(p, 16, Color(0.95, 0.95, 0.9))
                draw_circle(p + Vector2(4, -4), 7, Color(0.75, 0.75, 0.7))
        var by := S.y - 330.0
        for cx in [bou_x, jam_x]:
            var pts := PackedVector2Array([Vector2(cx - 85, by), Vector2(cx + 85, by), Vector2(cx + 65, by + 55), Vector2(cx - 65, by + 55)])
            draw_colored_polygon(pts, Color(0.6, 0.4, 0.2))
            draw_line(Vector2(cx - 85, by), Vector2(cx + 85, by), Color(0.4, 0.25, 0.1), 6.0)
    elif mode == "blackout" or mode == "guests":
        for o in objs:
            if o["done"]:
                continue
            var t := Game.tex(o["icon"])
            var p2: Vector2 = o["pos"]
            var sz := 92.0 if mode == "blackout" else 104.0
            draw_set_transform(p2, float(o.get("rot", 0.0)), Vector2.ONE)
            draw_texture_rect(t, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
            draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_shirt(p: Vector2, col: Color, rot: float) -> void:
    draw_set_transform(p, rot, Vector2.ONE)
    var body := PackedVector2Array([Vector2(-22, -26), Vector2(-40, -14), Vector2(-32, 0), Vector2(-22, -6), Vector2(-22, 30), Vector2(22, 30), Vector2(22, -6), Vector2(32, 0), Vector2(40, -14), Vector2(22, -26), Vector2(8, -26), Vector2(0, -18), Vector2(-8, -26)])
    draw_colored_polygon(body, col)
    draw_polyline(body, col.darkened(0.4), 2.0, true)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _input(event) -> void:
    if state != "play":
        return
    var ev = make_input_local(event)
    if ev is InputEventScreenTouch:
        touch_seen = true
        if ev.pressed:
            touches[ev.index] = ev.position
            _touch_at(ev.position, true, ev.index)
        else:
            touches.erase(ev.index)
    elif ev is InputEventScreenDrag:
        touch_seen = true
        touches[ev.index] = ev.position
        _touch_at(ev.position, false, ev.index)
    elif ev is InputEventMouseButton and not touch_seen:
        if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
            _touch_at(ev.position, true, 0)
    elif ev is InputEventMouseMotion and not touch_seen:
        if ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
            _touch_at(ev.position, false, 0)


func _touch_at(p: Vector2, tap: bool, idx: int) -> void:
    if p.y < 96:
        return
    if mode == "laundry":
        if p.x < S.x * 0.5:
            bou_x = clampf(p.x, 70, S.x * 0.5 - 40)
        else:
            jam_x = clampf(p.x, S.x * 0.5 + 40, S.x - 70)
    elif mode == "blackout":
        if p.x < S.x * 0.5 or idx == 1:
            light_a = p
        else:
            light_b = p
        if tap:
            _try_collect(p, true)
    elif mode == "guests" and tap:
        _try_collect(p, false)


func _try_collect(p: Vector2, need_light: bool) -> void:
    for o in objs:
        if o["done"]:
            continue
        var op: Vector2 = o["pos"]
        if op.distance_to(p) < 70:
            if need_light and op.distance_to(light_a) > 120 and op.distance_to(light_b) > 120:
                continue
            o["done"] = true
            caught += 1
            Game.sfx("coin")
            Game.burst(self, op, Color(1, 0.9, 0.5), 8)
            Game.float_text(self, "FOUND!" if mode == "blackout" else "TIDY!", op + Vector2(0, -60), Color("#7dff8a"), 32)
            if caught >= goal:
                _end(true)
            return


func _end(win: bool) -> void:
    if state != "play":
        return
    state = "done"
    var lines := []
    if win:
        Game.add_rewards(120, 1, 3)
        if not Game.data["coop_clear"].has(mode):
            Game.data["coop_clear"].append(mode)
            Game.save()
        if Game.data["coop_clear"].size() >= 3:
            Game.unlock("coop_all")
        Game.report("coop")
        Game.change_mood(-12, -5)
        lines = ["Teamwork makes the dream work!", "+120 Taka   +1 star   +3 hearts"]
    else:
        Game.add_rewards(30, 0, 1)
        lines = ["So close! Try again together.", "+30 Taka   +1 heart"]
    var idx := 0
    for i in range(CHALLENGES.size()):
        if CHALLENGES[i][0] == mode:
            idx = i
    Game.result_panel(self, S, "TEAM WIN!" if win else "OH NO!", lines, _start.bind(idx), win)


func on_back() -> bool:
    if state != "menu":
        _menu()
        return true
    return false


func ci_poke() -> void:
    _start(0)
    for i in range(20):
        _laundry(0.1)
    _touch_at(Vector2(100, 600), true, 0)
    _start(1)
    _process(0.1)
    _touch_at(Vector2(300, 600), true, 0)
    _try_collect(Vector2(300, 600), false)
    _start(2)
    _try_collect(objs[0]["pos"], false)
    _end(true)
