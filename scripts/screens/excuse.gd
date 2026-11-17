extends Control
# EXCUSE ME, JAMAI!: Bou asks, Jamai gives a lame excuse and runs around / hides.
# Tap him while he's in the open for random slapstick. Don't tap him while hiding!

const ROUND_TIME := 60.0
const PROPS := ["icon_slipper", "icon_pillow", "icon_jharu", "icon_bat"]
const REACTIONS := ["Ouch! Sorry!", "Not the jharu!", "I'll buy mishti!", "Ami nirdosh!", "Bachao!", "Okay okay okay!", "Cha banai?"]
const HIT_WORDS := ["BONK!", "THAP!", "DHUM!", "PAK!", "WHACK!"]

var S := Vector2.ZERO
var state := "ready"
var jam: Node2D
var bou: Node2D
var face: TextureRect
var q_label: Label
var hud_time: Label
var hud_streak: Label
var hud_hits: Label
var spots := []
var hide_spots := []
var hiding := false
var move_t := 1.0
var time_left := ROUND_TIME
var streak := 0
var best_streak := 0
var hits := 0
var q_hits := 0
var questions := []
var q_i := 0
var taka := 0


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.1)
    for uv in [Vector2(0.42, 0.74), Vector2(0.62, 0.78), Vector2(0.5, 0.86), Vector2(0.3, 0.84)]:
        spots.append(Game.cover_point("bg_apartment", S, uv))
    for uv in [Vector2(0.17, 0.62), Vector2(0.78, 0.52), Vector2(0.92, 0.7)]:
        hide_spots.append(Game.cover_point("bg_apartment", S, uv))
    jam = Game.make_char("jamai", "idle", 330)
    jam.position = spots[0]
    add_child(jam)
    bou = Game.make_char("bou", "idle", 300)
    bou.position = Vector2(-20, S.y + 40)
    add_child(bou)
    var qp := Game.panel(Rect2(16, 100, S.x - 32, 150), Color(1, 0.96, 0.93, 0.96), 26)
    add_child(qp)
    face = Game.icon_rect("face_bou_suspicious", Rect2(8, 8, 134, 134))
    qp.add_child(face)
    q_label = Game.label("", 27, Color(0.3, 0.05, 0.15), 0)
    q_label.position = Vector2(150, 8)
    q_label.size = Vector2(S.x - 32 - 160, 134)
    q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    q_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    qp.add_child(q_label)
    hud_time = Game.label("60", 40, Color.WHITE, 10)
    hud_time.position = Vector2(S.x - 100, 260)
    add_child(hud_time)
    hud_streak = Game.label("STREAK 0", 30, Color("#ffd23f"), 8)
    hud_streak.position = Vector2(20, 262)
    add_child(hud_streak)
    hud_hits = Game.label("", 24, Color.WHITE, 6)
    hud_hits.position = Vector2(20, 304)
    add_child(hud_hits)
    Game.top_bar(self, "EXCUSE ME, JAMAI!", S)
    questions = Game.QUESTIONS.duplicate()
    questions.shuffle()
    var p := Game.panel(Rect2(40, S.y * 0.36, S.x - 80, 330))
    p.name = "ReadyPanel"
    p.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(p)
    Game.clabel(p, "HOW TO PLAY", Rect2(0, 16, S.x - 80, 50), 36, Color("#ffd23f"))
    Game.clabel(p, "Bou asks. Jamai makes a lame excuse and runs around.\nTap him for slapstick!\nDon't tap him while he hides behind the furniture.", Rect2(20, 70, S.x - 120, 160), 23)
    var b := Game.button("START", Color("#27ae60"), Vector2(280, 76), 30)
    b.position = Vector2((S.x - 80) * 0.5 - 140, 236)
    b.pressed.connect(_begin)
    p.add_child(b)


func _begin() -> void:
    var p = get_node_or_null("ReadyPanel")
    if p:
        p.queue_free()
    state = "play"
    time_left = ROUND_TIME
    streak = 0
    best_streak = 0
    hits = 0
    taka = 0
    _next_question()


func _next_question() -> void:
    q_hits = 0
    var q: Array = questions[q_i % questions.size()]
    q_i += 1
    q_label.text = "BOU: " + str(q[0])
    face.texture = Game.tex(["face_bou_suspicious", "face_bou_angry", "face_bou_shocked"].pick_random())
    var reply: String = str(q[[1, 4].pick_random()])
    Game.bubble(self, reply, Game.char_center(jam) + Vector2(0, -250), Color("#e3f2ff"), 1.8, 260)
    Game.sfx("pop")


func _process(delta: float) -> void:
    if state != "play":
        return
    time_left -= delta
    hud_time.text = str(int(ceil(maxf(time_left, 0.0))))
    if time_left <= 0.0:
        _finish()
        return
    move_t -= delta
    if move_t <= 0.0:
        _move_jamai()


func _move_jamai() -> void:
    var speedup := clampf(1.0 - (ROUND_TIME - time_left) / 120.0, 0.55, 1.0)
    move_t = randf_range(0.9, 1.9) * speedup
    var go_hide := randf() < 0.3
    var target: Vector2 = hide_spots.pick_random() if go_hide else spots.pick_random()
    hiding = go_hide
    var tw := jam.create_tween().set_parallel(true)
    tw.tween_property(jam, "position", target, 0.3).set_trans(Tween.TRANS_QUAD)
    tw.tween_property(jam, "modulate:a", 0.35 if go_hide else 1.0, 0.3)
    tw.tween_property(jam, "scale", Vector2(0.85, 0.85) if go_hide else Vector2.ONE, 0.3)
    Game.set_flip(jam, target.x > jam.position.x)
    if not go_hide and randf() < 0.3:
        Game.set_pose(jam, "attack")
        Game.bubble(self, ["Can't catch me!", "Hehe!", "Balish power!"].pick_random(), target + Vector2(0, -330), Color("#e3f2ff"), 0.9, 200)
    else:
        Game.set_pose(jam, "idle")


func _gui_input(event) -> void:
    if state != "play":
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var p: Vector2 = event.position
        if p.y < 330:
            return
        var c := Game.char_center(jam)
        if p.distance_to(c) < 140.0:
            if hiding:
                streak = 0
                Game.sfx("miss")
                Game.float_text(self, "He's hiding!", c + Vector2(0, -160), Color(0.8, 0.85, 1), 34)
                Game.bubble(self, "Hehe, hide and seek!", c + Vector2(0, -330), Color("#e3f2ff"), 0.9, 220)
                move_t = 0.2
            else:
                _hit(c)
        else:
            streak = 0
            Game.sfx("miss")
            Game.float_text(self, "MISS", p, Color(0.8, 0.8, 0.9), 30)
        hud_streak.text = "STREAK %d" % streak


func _hit(c: Vector2) -> void:
    streak += 1
    hits += 1
    q_hits += 1
    best_streak = maxi(best_streak, streak)
    var gain := 2 + streak / 5
    taka += gain
    var prop: String = PROPS.pick_random()
    Game.set_pose(bou, "attack")
    var tw0 := create_tween()
    tw0.tween_property(bou, "position", Vector2(S.x * 0.12, S.y - 20), 0.08)
    tw0.tween_interval(0.25)
    tw0.tween_property(bou, "position", Vector2(-20, S.y + 40), 0.2)
    Game.throw_prop(self, prop, Vector2(S.x * 0.15, S.y - 200), c, 0.18, 120)
    var tw := create_tween()
    tw.tween_interval(0.18)
    tw.tween_callback(_impact.bind(prop, gain))
    if streak >= 15:
        Game.unlock("excuse_15")


func _impact(prop: String, gain: int) -> void:
    var c := Game.char_center(jam)
    Game.set_pose(jam, "hit")
    Game.sfx("zap" if prop == "icon_bat" else "bonk")
    Game.vibrate(25)
    Game.burst(self, c, Color(1, 1, 0.6), 9)
    Game.float_text(self, "%s +%d" % [HIT_WORDS.pick_random(), gain], c + Vector2(0, -170), Color.WHITE, 38)
    if randf() < 0.4:
        Game.bubble(self, REACTIONS.pick_random(), c + Vector2(0, -340), Color("#e3f2ff"), 0.9, 220)
    hud_hits.text = "Hits %d   +%d Tk" % [hits, taka]
    var tw := create_tween()
    tw.tween_interval(0.35)
    tw.tween_callback(Game.set_pose.bind(jam, "idle"))
    move_t = minf(move_t, 0.4)
    if q_hits >= 4:
        _next_question()


func _finish() -> void:
    state = "done"
    Game.add_rewards(taka, 1 if best_streak >= 10 else 0, 1)
    Game.set_best("excuse", best_streak)
    Game.report("excuse_streak", best_streak)
    Game.change_mood(-6, 4)
    Game.result_panel(self, S, "TIME'S UP!", ["Hits: %d" % hits, "Best streak: %d" % best_streak, "+%d Taka   +1 heart" % taka], _begin, true)


func ci_poke() -> void:
    _begin()
    _move_jamai()
    hiding = false
    _hit(Game.char_center(jam))
    _impact("icon_bat", 3)
    _finish()
