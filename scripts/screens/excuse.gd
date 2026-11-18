extends Control
# EXCUSE ME, JAMAI!: Bou asks, Jamai gives a lame excuse and dodges around the apartment.
# Pick a weapon and tap Jamai. Tap when the ring turns GREEN for PERFECT hits.
# 5 story chapters with score targets.

const CHAPTERS := [
    ["Wet Towel Crisis", "The wet towel is on the bed. Again.", 25],
    ["Forgotten Anniversary", "He forgot. Of course he forgot.", 35],
    ["Cricket at the Dawat", "Guests are here. He is watching cricket.", 45],
    ["The Lost Remote", "Natok is starting. The remote is missing.", 55],
    ["The Last Mishti", "Someone ate the last roshogolla...", 65],
]
const WEAPONS := [
    ["juta", "JUTA", "pw_juta", "Fast and reliable", 0.16],
    ["jharu", "JHARU", "pw_jharu", "Breaks his pillow shield", 0.26],
    ["balish", "BALISH", "pw_bshield", "Combo builds x2", 0.2],
    ["bat", "MOSHA BAT", "pw_bat", "ZAP! 3x points, slow reload", 0.12],
]
const SPOTS := [Vector2(0.44, 0.86), Vector2(0.6, 0.9), Vector2(0.76, 0.86), Vector2(0.52, 0.7), Vector2(0.86, 0.74)]
const HIDE_SPOTS := [Vector2(0.2, 0.62), Vector2(0.78, 0.5), Vector2(0.93, 0.62)]
const ROUND_TIME := 45.0
const REACTIONS := ["Ouch! Sorry!", "Not the jharu!", "I'll buy mishti!", "Ami nirdosh!", "Bachao!", "Okay okay okay!", "Cha banai?"]

var S := Vector2.ZERO
var state := "select"
var chapter := 0
var bou: Node2D
var jam: Node2D
var ring: Line2D
var ring_t := 0.0
var score := 0
var combo := 0
var best_combo := 0
var time_left := ROUND_TIME
var rag := 0.0
var ragmax_t := 0.0
var weapon := 0
var bat_cd := 0.0
var shield_t := 0.0
var hiding := false
var move_t := 1.5
var q_hits := 0
var hud_score: Label
var hud_time: Label
var hud_combo: Label
var q_label: Label
var rag_bar: ProgressBar
var red: ColorRect
var weapon_btns := []
var layer: Control


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    _select()


func _clear() -> void:
    for c in get_children():
        c.queue_free()
    weapon_btns.clear()


func _select() -> void:
    _clear()
    state = "select"
    Game.add_bg(self, "landscape_apartment", S, 0.5)
    var b := Game.make_char("bou", "attack", 420)
    b.position = Vector2(S.x * 0.17, S.y - 20)
    add_child(b)
    Game.clabel(self, "Choose a chapter", Rect2(S.x * 0.34, 82, S.x * 0.62, 50), 32, Game.C_GOLD)
    var unlocked := int(Game.data["story"])
    var w := S.x * 0.62
    for i in range(CHAPTERS.size()):
        var c: Array = CHAPTERS[i]
        var open := i < unlocked
        var best := Game.get_best("excuse_ch%d" % i)
        var txt := "%d.  %s     Target %d   Best %d" % [i + 1, str(c[0]), int(c[2]), best]
        if not open:
            txt = "%d.  LOCKED - clear chapter %d first" % [i + 1, i]
        var bt := Game.button(txt, Color("#c23866") if open else Color("#55505f"), Vector2(w, 92), 23)
        bt.position = Vector2(S.x * 0.34, 140 + i * 106)
        bt.disabled = not open
        bt.pressed.connect(_start.bind(i))
        add_child(bt)
    Game.top_bar(self, "EXCUSE ME, JAMAI!", S)


func _start(ch: int) -> void:
    _clear()
    chapter = ch
    state = "intro"
    score = 0
    combo = 0
    best_combo = 0
    time_left = ROUND_TIME
    rag = 0.0
    ragmax_t = 0.0
    bat_cd = 0.0
    shield_t = 0.0
    hiding = false
    q_hits = 0
    Game.add_bg(self, "landscape_apartment", S, 0.05)
    layer = Control.new()
    layer.size = S
    layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(layer)
    bou = Game.make_char("bou", "idle", 380)
    bou.position = Vector2(S.x * 0.1, S.y - 118)
    layer.add_child(bou)
    jam = Game.make_char("jamai", "idle", 300)
    jam.position = _spot(SPOTS[1])
    Game.set_flip(jam, true)
    layer.add_child(jam)
    ring = Line2D.new()
    ring.width = 8.0
    layer.add_child(ring)
    red = ColorRect.new()
    red.color = Color(1, 0, 0, 0.0)
    red.size = S
    red.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(red)
    var qp := Game.panel(Rect2(S.x * 0.25, 80, S.x * 0.5, 96), Color(1, 0.96, 0.93, 0.96), 22)
    add_child(qp)
    q_label = Game.clabel(qp, "", Rect2(14, 4, qp.size.x - 28, 88), 22, Color(0.3, 0.05, 0.15), 0)
    hud_score = Game.label("0", 44, Color.WHITE, 10)
    hud_score.position = Vector2(20, 78)
    add_child(hud_score)
    hud_combo = Game.label("", 26, Game.C_GOLD, 8)
    hud_combo.position = Vector2(20, 132)
    add_child(hud_combo)
    hud_time = Game.label("45", 44, Color.WHITE, 10)
    hud_time.position = Vector2(S.x - 100, 78)
    add_child(hud_time)
    Game.llabel(self, "RAG", Rect2(S.x - 330, 140, 60, 26), 18, Color("#ff6b6b"), 5)
    rag_bar = Game.bar(self, Rect2(S.x - 270, 144, 250, 20), Color("#e74c3c"))
    var bw := (S.x * 0.72 - 30) / 4.0
    for i in range(WEAPONS.size()):
        var wd: Array = WEAPONS[i]
        var bt := Game.button("", Color("#4a2a6a"), Vector2(bw, 100), 18)
        bt.position = Vector2(S.x * 0.26 + i * (bw + 10), S.y - 110)
        bt.add_child(Game.icon_rect(str(wd[2]), Rect2(6, 8, 76, 76)))
        var l := Game.llabel(bt, str(wd[1]), Rect2(86, 6, bw - 90, 40), 20, Color.WHITE, 5)
        l.name = "L"
        Game.llabel(bt, str(wd[3]), Rect2(86, 44, bw - 92, 50), 13, Color(1, 0.92, 0.8), 3)
        bt.pressed.connect(_pick_weapon.bind(i))
        add_child(bt)
        weapon_btns.append(bt)
    _pick_weapon(0)
    Game.top_bar(self, "CHAPTER %d: %s" % [chapter + 1, str(CHAPTERS[chapter][0])], S)
    var c: Array = CHAPTERS[chapter]
    var intro := Game.panel(Rect2(S.x * 0.5 - 340, S.y * 0.5 - 140, 680, 280))
    add_child(intro)
    Game.clabel(intro, "CHAPTER %d" % (chapter + 1), Rect2(0, 12, 680, 44), 28, Game.C_GOLD)
    Game.clabel(intro, str(c[0]), Rect2(10, 56, 660, 60), 40, Color.WHITE)
    Game.clabel(intro, str(c[1]), Rect2(20, 118, 640, 56), 23, Color(1, 0.9, 0.9))
    Game.clabel(intro, "Score %d in 45 seconds!" % int(c[2]), Rect2(10, 190, 660, 56), 28, Color("#7dff8a"))
    var tw := create_tween()
    tw.tween_interval(2.4)
    tw.tween_property(intro, "modulate:a", 0.0, 0.3)
    tw.tween_callback(intro.queue_free)
    tw.tween_callback(_go)


func _spot(uv: Vector2) -> Vector2:
    var p := Game.bg_point("landscape_apartment", S, uv)
    return Vector2(p.x, clampf(p.y, S.y * 0.6, S.y - 120))


func _go() -> void:
    if state != "intro":
        return
    state = "play"
    _question()


func _question() -> void:
    q_hits = 0
    var q: Array = Game.QUESTIONS.pick_random()
    q_label.text = "BOU: " + str(q[0])
    Game.pose_then(bou, "talk", 1.2)
    var reply: String = str(q[[1, 4].pick_random()])
    Game.bubble(layer, reply, Game.char_head(jam) + Vector2(0, -70), Color("#e3f2ff"), 1.8, 260)


func _pick_weapon(i: int) -> void:
    weapon = i
    for k in range(weapon_btns.size()):
        var b: Button = weapon_btns[k]
        b.modulate = Color(1, 1, 1) if k == i else Color(0.6, 0.6, 0.7)


func _process(delta: float) -> void:
    if state != "play":
        return
    time_left -= delta
    hud_time.text = str(int(ceil(maxf(time_left, 0.0))))
    if time_left <= 0.0:
        _finish()
        return
    ring_t += delta / 1.1
    if ring_t >= 1.0:
        ring_t = 0.0
    bat_cd = maxf(0.0, bat_cd - delta)
    if weapon_btns.size() > 3:
        var lb: Label = weapon_btns[3].get_node("L")
        lb.text = "MOSHA BAT" if bat_cd <= 0.0 else "%.1fs" % bat_cd
    if ragmax_t > 0.0:
        ragmax_t -= delta
        red.color.a = 0.1 + 0.07 * sin(Time.get_ticks_msec() * 0.02)
        if ragmax_t <= 0.0:
            red.color.a = 0.0
            bou.scale = Vector2.ONE
    if shield_t > 0.0:
        shield_t -= delta
        if shield_t <= 0.0:
            Game.set_pose(jam, "idle")
    move_t -= delta
    if move_t <= 0.0:
        _jamai_move()
    _draw_ring()


func _draw_ring() -> void:
    if hiding:
        ring.points = PackedVector2Array()
        return
    var c := Game.char_center(jam)
    var r := lerpf(160.0, 55.0, ring_t)
    var perfect := ring_t > 0.72 and ring_t < 0.97
    ring.default_color = Color("#3dff7a") if perfect else Game.C_GOLD
    if shield_t > 0.0:
        ring.default_color = Color("#7fb3ff")
    var pts := PackedVector2Array()
    for i in range(41):
        var a := TAU * i / 40.0
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    ring.points = pts


func _jamai_move() -> void:
    move_t = randf_range(0.9, 1.7) - chapter * 0.1
    var go_hide := randf() < 0.18 + chapter * 0.02
    var target: Vector2
    if go_hide:
        target = _spot(HIDE_SPOTS.pick_random())
    else:
        target = _spot(SPOTS.pick_random())
    hiding = go_hide
    Game.set_flip(jam, target.x < jam.position.x)
    Game.set_pose(jam, "run")
    var tw := jam.create_tween().set_parallel(true)
    tw.tween_property(jam, "position", target, 0.3).set_trans(Tween.TRANS_QUAD)
    tw.tween_property(jam, "modulate:a", 0.35 if go_hide else 1.0, 0.3)
    tw.set_parallel(false)
    tw.tween_callback(_arrive)


func _arrive() -> void:
    Game.set_flip(jam, true)
    if hiding:
        Game.set_pose(jam, "slide")
        return
    if randf() < 0.2 + chapter * 0.04:
        shield_t = 1.6
        Game.set_pose(jam, "block")
        Game.bubble(layer, "Balish shield!", Game.char_head(jam) + Vector2(0, -60), Color("#e3f2ff"), 0.9, 200)
    else:
        Game.set_pose(jam, "idle")
        if randf() < 0.3:
            Game.bubble(layer, str(Game.JAMAI_LINES.pick_random()), Game.char_head(jam) + Vector2(0, -60), Color("#e3f2ff"), 1.0, 220)


func _gui_input(event) -> void:
    if state != "play":
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var p: Vector2 = event.position
        if p.y > S.y - 118 or p.y < 180:
            return
        if p.distance_to(Game.char_center(jam)) < 140:
            if hiding:
                combo = 0
                hud_combo.text = ""
                Game.sfx("miss")
                Game.float_text(layer, "He's hiding!", Game.char_head(jam), Color(0.8, 0.85, 1), 32)
                move_t = 0.15
            else:
                _hit()
        else:
            combo = 0
            hud_combo.text = ""
            Game.sfx("miss")
            Game.float_text(layer, "MISS", p, Color(0.8, 0.8, 0.9), 30)


func _hit() -> void:
    var wd: Array = WEAPONS[weapon]
    var w: String = wd[0]
    if w == "bat" and bat_cd > 0.0:
        Game.float_text(layer, "RELOADING", Game.char_head(bou), Color(0.8, 0.9, 1), 28)
        return
    var target := Game.char_center(jam)
    var travel: float = wd[4]
    Game.pose_then(bou, "attack", 0.35)
    Game.throw_prop(layer, str(wd[2]), Game.char_center(bou) + Vector2(70, -50), target, travel, 120)
    if shield_t > 0.0 and w != "jharu":
        combo = 0
        hud_combo.text = ""
        Game.sfx("boing")
        Game.float_text(layer, "BLOCKED!", target + Vector2(0, -120), Color("#7fb3ff"), 40)
        return
    if shield_t > 0.0:
        shield_t = 0.0
        Game.float_text(layer, "SHIELD BROKEN!", target + Vector2(0, -170), Game.C_GOLD, 34)
    var perfect := ring_t > 0.72 and ring_t < 0.97
    var pts := 1
    if w == "jharu":
        pts = 2
    if w == "bat":
        pts = 3
        bat_cd = 3.0
    if perfect:
        pts *= 2
    combo += 2 if w == "balish" else 1
    best_combo = maxi(best_combo, combo)
    pts = int(pts * (1.0 + combo / 10.0))
    if ragmax_t > 0.0:
        pts *= 2
    score += pts
    q_hits += 1
    hud_score.text = str(score)
    hud_combo.text = "COMBO x%d" % combo if combo > 1 else ""
    rag = minf(100.0, rag + (12.0 if perfect else 6.0))
    rag_bar.value = rag
    if rag >= 100.0 and ragmax_t <= 0.0:
        ragmax_t = 6.0
        rag = 0.0
        rag_bar.value = 0
        bou.scale = Vector2(1.12, 1.12)
        Game.sfx("power")
        Game.float_text(layer, "RAG MAX! DOUBLE POINTS!", Vector2(S.x * 0.5, S.y * 0.35), Color("#ff3b3b"), 56)
    var tw := create_tween()
    tw.tween_interval(travel)
    tw.tween_callback(_impact.bind(perfect, pts, w))
    Game.unlock("first_bonk")
    if combo >= 20:
        Game.unlock("combo_20")


func _impact(perfect: bool, pts: int, w: String) -> void:
    if not is_instance_valid(jam):
        return
    Game.pose_then(jam, "hit", 0.4)
    Game.sfx("zap" if w == "bat" else "bonk")
    Game.vibrate(35 if perfect else 20)
    var c := Game.char_center(jam)
    Game.burst(layer, c, Color(1, 1, 0.6), 12 if perfect else 7)
    if perfect:
        Game.float_text(layer, "PERFECT! +%d" % pts, c + Vector2(0, -150), Color("#3dff7a"), 46)
        Game.shake(layer, 10, 0.25)
    else:
        Game.float_text(layer, "%s +%d" % [str(["BONK!", "THAP!", "DHUM!", "PAK!"].pick_random()), pts], c + Vector2(0, -150), Color.WHITE, 40)
    if randf() < 0.35:
        Game.bubble(layer, str(REACTIONS.pick_random()), Game.char_head(jam) + Vector2(0, -60), Color("#e3f2ff"), 0.9, 220)
    move_t = minf(move_t, 0.5)
    if q_hits >= 4:
        _question()


func _finish() -> void:
    state = "done"
    ring.points = PackedVector2Array()
    red.color.a = 0.0
    var target: int = CHAPTERS[chapter][2]
    var won := score >= target
    var lines := ["Score: %d   (target %d)" % [score, target], "Best combo: x%d" % best_combo]
    if won:
        var taka := score * 2
        var stars := 2 if score >= target * 1.5 else 1
        Game.add_rewards(taka, stars, 1)
        lines.append("+%d Taka   +%d stars   +1 heart" % [taka, stars])
        if chapter + 1 >= int(Game.data["story"]) and chapter + 1 < CHAPTERS.size():
            Game.data["story"] = chapter + 2
            Game.save()
            lines.append("Chapter %d unlocked!" % (chapter + 2))
        if chapter == CHAPTERS.size() - 1:
            Game.unlock("story_done")
        Game.change_mood(-10, 0)
        Game.set_pose(jam, "hit")
        Game.set_pose(bou, "win")
    else:
        Game.add_rewards(score, 0, 0)
        lines.append("+%d Taka. Jamai escaped this time!" % score)
        Game.set_pose(jam, "win")
    Game.set_best("excuse_ch%d" % chapter, score)
    Game.report("excuse", score)
    Game.result_panel(self, S, "CHAPTER CLEAR!" if won else "TRY AGAIN!", lines, _start.bind(chapter), won)


func on_back() -> bool:
    if state != "select":
        _select()
        return true
    return false


func ci_poke() -> void:
    _start(0)
    state = "play"
    _question()
    _hit()
    _jamai_move()
    _pick_weapon(1)
    _hit()
    _pick_weapon(3)
    _hit()
    _impact(true, 4, "bat")
    _finish()
