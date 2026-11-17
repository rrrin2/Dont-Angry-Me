extends Control
# BOU EDITION: story chapters. Tap Jamai when the ring is small for PERFECT hits.

const CHAPTERS := [
    ["Wet Towel Crisis", "The wet towel is on the bed. Again.", 25],
    ["Forgotten Anniversary", "He forgot. Of course he forgot.", 35],
    ["Cricket at the Dawat", "Guests are here. He is watching cricket.", 45],
    ["The Lost Remote", "Natok is starting. Remote is missing.", 55],
    ["The Last Mishti", "Someone ate the last roshogolla...", 65],
]
const WEAPONS := [
    ["slipper", "JUTA", "icon_slipper", "Fast and reliable"],
    ["pillow", "BALISH", "icon_pillow", "Builds combo x2"],
    ["jharu", "JHARU", "icon_jharu", "Breaks his pillow shield"],
    ["bat", "MOSHA BAT", "icon_bat", "Zap! 3x points, slow reload"],
]
const ROUND_TIME := 45.0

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
var move_t := 1.5
var spots := []
var spot_i := 1
var hud_score: Label
var hud_time: Label
var hud_combo: Label
var rag_bar: ProgressBar
var red: ColorRect
var weapon_btns := []
var play_layer: Control
var select_layer: Control


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.15)
    _build_select()
    Game.top_bar(self, "BOU EDITION", S)


func _build_select() -> void:
    select_layer = Control.new()
    select_layer.size = S
    select_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(select_layer)
    var dim := ColorRect.new()
    dim.color = Color(0.05, 0.02, 0.08, 0.55)
    dim.size = S
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    select_layer.add_child(dim)
    var b := Game.make_char("bou", "idle", 330)
    b.position = Vector2(S.x * 0.5, 450)
    select_layer.add_child(b)
    Game.idle_bob(b)
    Game.clabel(select_layer, "Choose a chapter", Rect2(0, 456, S.x, 50), 32, Color("#ffd23f"))
    var unlocked := int(Game.data["story"])
    for i in range(CHAPTERS.size()):
        var c: Array = CHAPTERS[i]
        var open := i < unlocked
        var txt := "%d. %s\nTarget: %d points" % [i + 1, c[0], c[2]]
        if not open:
            txt = "%d. LOCKED\nClear chapter %d first" % [i + 1, i]
        var bt := Game.button(txt, Color("#d63a6a") if open else Color("#555060"), Vector2(S.x - 80, 104), 24)
        bt.position = Vector2(40, 516 + i * 116)
        bt.disabled = not open
        bt.pressed.connect(_start.bind(i))
        select_layer.add_child(bt)


func _start(ch: int) -> void:
    chapter = ch
    if select_layer:
        select_layer.queue_free()
        select_layer = null
    if play_layer:
        play_layer.queue_free()
    state = "intro"
    score = 0
    combo = 0
    best_combo = 0
    time_left = ROUND_TIME
    rag = 0.0
    ragmax_t = 0.0
    bat_cd = 0.0
    shield_t = 0.0
    weapon_btns.clear()
    play_layer = Control.new()
    play_layer.size = S
    play_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(play_layer)
    move_child(play_layer, 2)
    var floor_y := S.y * 0.70
    spots = [Vector2(S.x * 0.48, floor_y), Vector2(S.x * 0.66, floor_y + 20), Vector2(S.x * 0.84, floor_y - 10)]
    spot_i = 1
    bou = Game.make_char("bou", "idle", 380)
    bou.position = Vector2(S.x * 0.17, S.y - 150)
    play_layer.add_child(bou)
    jam = Game.make_char("jamai", "idle", 360)
    jam.position = spots[spot_i]
    play_layer.add_child(jam)
    ring = Line2D.new()
    ring.width = 9.0
    ring.default_color = Color("#ffd23f")
    play_layer.add_child(ring)
    red = ColorRect.new()
    red.color = Color(1, 0, 0, 0.0)
    red.size = S
    red.mouse_filter = Control.MOUSE_FILTER_IGNORE
    play_layer.add_child(red)
    hud_score = Game.label("0", 44, Color.WHITE, 10)
    hud_score.position = Vector2(20, 100)
    play_layer.add_child(hud_score)
    hud_combo = Game.label("", 30, Color("#ffd23f"), 8)
    hud_combo.position = Vector2(20, 156)
    play_layer.add_child(hud_combo)
    hud_time = Game.label("45", 44, Color.WHITE, 10)
    hud_time.position = Vector2(S.x - 110, 100)
    play_layer.add_child(hud_time)
    Game.clabel(play_layer, "RAG", Rect2(S.x * 0.3, 104, 80, 30), 20, Color("#ff6b6b"), 5)
    rag_bar = Game.bar(play_layer, Rect2(S.x * 0.3 + 80, 108, S.x * 0.3, 24), Color("#e74c3c"))
    var bw := (S.x - 50) / 4.0
    for i in range(WEAPONS.size()):
        var w: Array = WEAPONS[i]
        var bt := Game.button("", Color("#4a2a6a"), Vector2(bw, 96), 18)
        bt.position = Vector2(10 + i * (bw + 10), S.y - 108)
        bt.add_child(Game.icon_rect(w[2], Rect2(bw * 0.5 - 30, 4, 60, 60)))
        var l := Game.clabel(bt, w[1], Rect2(0, 62, bw, 30), 17, Color.WHITE, 5)
        l.name = "L"
        bt.pressed.connect(_pick_weapon.bind(i))
        play_layer.add_child(bt)
        weapon_btns.append(bt)
    _pick_weapon(0)
    var c: Array = CHAPTERS[chapter]
    var intro := Game.panel(Rect2(40, S.y * 0.28, S.x - 80, 300))
    play_layer.add_child(intro)
    Game.clabel(intro, "CHAPTER %d" % (chapter + 1), Rect2(0, 16, S.x - 80, 50), 30, Color("#ffd23f"))
    Game.clabel(intro, str(c[0]), Rect2(10, 66, S.x - 100, 60), 38, Color.WHITE)
    Game.clabel(intro, str(c[1]), Rect2(20, 130, S.x - 120, 70), 24, Color(1, 0.9, 0.9))
    Game.clabel(intro, "Score %d in 45 seconds!" % c[2], Rect2(10, 206, S.x - 100, 50), 26, Color("#7dff8a"))
    var tw := create_tween()
    tw.tween_interval(2.6)
    tw.tween_property(intro, "modulate:a", 0.0, 0.3)
    tw.tween_callback(intro.queue_free)
    tw.tween_callback(_go)


func _go() -> void:
    state = "play"
    Game.bubble(play_layer, "Ajke tor khobor ache!", Vector2(S.x * 0.25, S.y * 0.36), Color("#ffe3ec"), 1.5, 260)


func _pick_weapon(i: int) -> void:
    weapon = i
    for k in range(weapon_btns.size()):
        var b: Button = weapon_btns[k]
        b.modulate = Color(1, 1, 1) if k == i else Color(0.6, 0.6, 0.7)
        b.scale = Vector2(1.06, 1.06) if k == i else Vector2.ONE


func _process(delta: float) -> void:
    if state != "play":
        return
    time_left -= delta
    hud_time.text = str(int(ceil(max(time_left, 0.0))))
    if time_left <= 0.0:
        _finish()
        return
    ring_t += delta / 1.15
    if ring_t >= 1.0:
        ring_t = 0.0
    bat_cd = max(0.0, bat_cd - delta)
    if weapon_btns.size() > 3:
        var lb: Label = weapon_btns[3].get_node("L")
        lb.text = "MOSHA BAT" if bat_cd <= 0.0 else "%.1fs" % bat_cd
    if ragmax_t > 0.0:
        ragmax_t -= delta
        red.color.a = 0.12 + 0.08 * sin(Time.get_ticks_msec() * 0.02)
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
    var c := Game.char_center(jam)
    var r := lerpf(170.0, 52.0, ring_t)
    var perfect := ring_t > 0.72 and ring_t < 0.97
    ring.default_color = Color("#3dff7a") if perfect else Color("#ffd23f")
    if shield_t > 0.0:
        ring.default_color = Color("#7fb3ff")
    var pts := PackedVector2Array()
    for i in range(41):
        var a := TAU * i / 40.0
        pts.append(c + Vector2(cos(a), sin(a)) * r)
    ring.points = pts


func _jamai_move() -> void:
    move_t = randf_range(0.9, 1.8) - chapter * 0.08
    var choices := []
    for i in range(spots.size()):
        if i != spot_i:
            choices.append(i)
    spot_i = choices.pick_random()
    var tw := jam.create_tween()
    tw.tween_property(jam, "position", spots[spot_i], 0.28).set_trans(Tween.TRANS_QUAD)
    if randf() < 0.22 + chapter * 0.03:
        shield_t = 1.6
        Game.set_pose(jam, "attack")
        Game.bubble(play_layer, "Balish shield!", Game.char_center(jam) + Vector2(0, -230), Color("#e3f2ff"), 1.0, 200)
    elif randf() < 0.35:
        Game.bubble(play_layer, Game.JAMAI_LINES.pick_random(), Game.char_center(jam) + Vector2(0, -230), Color("#e3f2ff"), 1.2, 220)


func _gui_input(event) -> void:
    if state != "play":
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var p: Vector2 = event.position
        if p.y > S.y - 116 or p.y < 96:
            return
        if p.distance_to(Game.char_center(jam)) < 150:
            _hit()
        else:
            combo = 0
            hud_combo.text = ""
            Game.sfx("miss")
            Game.float_text(play_layer, "MISS", p, Color(0.8, 0.8, 0.9), 32)


func _hit() -> void:
    var w: String = WEAPONS[weapon][0]
    if w == "bat" and bat_cd > 0.0:
        Game.float_text(play_layer, "RELOADING", Game.char_center(bou) + Vector2(0, -120), Color(0.8, 0.9, 1), 28)
        return
    var target := Game.char_center(jam)
    Game.set_pose(bou, "attack")
    var tw := create_tween()
    tw.tween_interval(0.3)
    tw.tween_callback(Game.set_pose.bind(bou, "idle"))
    Game.throw_prop(play_layer, WEAPONS[weapon][2], Game.char_center(bou) + Vector2(60, -60), target, 0.18, 120)
    if shield_t > 0.0 and w != "jharu":
        combo = 0
        hud_combo.text = ""
        Game.sfx("boing")
        Game.float_text(play_layer, "BLOCKED!", target + Vector2(0, -120), Color("#7fb3ff"), 40)
        return
    if shield_t > 0.0:
        shield_t = 0.0
        Game.float_text(play_layer, "SHIELD BROKEN!", target + Vector2(0, -170), Color("#ffd23f"), 34)
    var perfect := ring_t > 0.72 and ring_t < 0.97
    var pts := 1
    if w == "bat":
        pts = 3
        bat_cd = 3.0
    if perfect:
        pts *= 2
    combo += 2 if w == "pillow" else 1
    best_combo = max(best_combo, combo)
    pts = int(pts * (1.0 + combo / 10.0))
    if ragmax_t > 0.0:
        pts *= 2
    score += pts
    hud_score.text = str(score)
    hud_combo.text = "COMBO x%d" % combo if combo > 1 else ""
    rag = min(100.0, rag + (12.0 if perfect else 6.0))
    rag_bar.value = rag
    if rag >= 100.0 and ragmax_t <= 0.0:
        ragmax_t = 6.0
        rag = 0.0
        rag_bar.value = 0
        bou.scale = Vector2(1.15, 1.15)
        Game.sfx("power")
        Game.float_text(play_layer, "RAG MAX!", Vector2(S.x * 0.5, S.y * 0.3), Color("#ff3b3b"), 64)
    var delay_tw := create_tween()
    delay_tw.tween_interval(0.17)
    delay_tw.tween_callback(_impact.bind(perfect, pts, w))
    Game.unlock("first_bonk")
    if combo >= 20:
        Game.unlock("combo_20")


func _impact(perfect: bool, pts: int, w: String) -> void:
    if not is_instance_valid(jam):
        return
    Game.set_pose(jam, "hit")
    Game.sfx("zap" if w == "bat" else "bonk")
    Game.vibrate(35 if perfect else 20)
    var c := Game.char_center(jam)
    Game.burst(play_layer, c, Color(1, 1, 0.6), 12 if perfect else 7)
    var words := ["BONK!", "THAP!", "DHUM!", "PAK!"]
    if perfect:
        Game.float_text(play_layer, "PERFECT! +%d" % pts, c + Vector2(0, -150), Color("#3dff7a"), 46)
        Game.shake(play_layer, 12, 0.25)
    else:
        Game.float_text(play_layer, "%s +%d" % [words.pick_random(), pts], c + Vector2(0, -150), Color.WHITE, 40)
    var kb := jam.create_tween()
    kb.tween_property(jam, "rotation", 0.12, 0.08)
    kb.tween_property(jam, "rotation", 0.0, 0.2)
    var back := create_tween()
    back.tween_interval(0.35)
    back.tween_callback(_jam_idle)
    if randf() < 0.18:
        Game.bubble(play_layer, Game.BOU_BAD.pick_random(), Game.char_center(bou) + Vector2(0, -260), Color("#ffe3ec"), 1.2, 230)


func _jam_idle() -> void:
    if is_instance_valid(jam) and shield_t <= 0.0:
        Game.set_pose(jam, "idle")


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
            lines.append("Chapter %d unlocked!" % (chapter + 2))
            Game.save()
        if chapter == CHAPTERS.size() - 1:
            Game.unlock("story_done")
        Game.change_mood(-10, 0)
        Game.set_pose(jam, "hit")
    else:
        Game.add_rewards(score, 0, 0)
        lines.append("+%d Taka. Jamai escaped this time!" % score)
        Game.set_pose(jam, "attack")
    Game.set_best("bou_score", score)
    Game.report("bou_score", score)
    Game.result_panel(self, S, "CHAPTER CLEAR!" if won else "TRY AGAIN!", lines, _start.bind(chapter), won)


func on_back() -> bool:
    return false


func ci_poke() -> void:
    _start(0)
    state = "play"
    _hit()
    _jamai_move()
    _pick_weapon(3)
    _hit()
