extends Control
# JAMAI EDITION: answer Bou's questions. Keep her RAG below 100 for 10 questions.

const TOTAL_Q := 10
const KINDS := ["EXCUSE", "DEFEND", "SORRY", "FUNNY"]
const KIND_COLORS := ["#e67e22", "#2980b9", "#27ae60", "#8e44ad"]

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D
var face: TextureRect
var q_label: Label
var counter: Label
var rag_bar: ProgressBar
var sus_bar: ProgressBar
var timer_bar: ProgressBar
var answer_btns := []
var order := []
var q_index := 0
var current_q := []
var rag := 30.0
var sus := 20.0
var q_time := 9.0
var q_left := 9.0
var waiting := false
var sorry_streak := 0
var finished := false
var questions := []


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.25)
    rag = float(Game.data["rag"])
    sus = float(Game.data["suspicion"])
    rag = clampf(rag, 15.0, 60.0)
    bou = Game.make_char("bou", "idle", 330)
    bou.position = Vector2(S.x * 0.22, S.y * 0.56)
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", 320)
    jam.position = Vector2(S.x * 0.78, S.y * 0.56)
    add_child(jam)
    Game.idle_bob(jam, 0.03, 0.6)
    var qp := Game.panel(Rect2(16, 100, S.x - 32, 190), Color(1, 0.96, 0.93, 0.96), 26)
    add_child(qp)
    face = Game.icon_rect("face_bou_suspicious", Rect2(10, 10, 170, 170))
    qp.add_child(face)
    q_label = Game.label("", 30, Color(0.3, 0.05, 0.15), 0)
    q_label.position = Vector2(190, 10)
    q_label.size = Vector2(S.x - 32 - 200, 170)
    q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    q_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    qp.add_child(q_label)
    timer_bar = Game.bar(self, Rect2(16, 298, S.x - 32, 16), Color("#ffd23f"), 100)
    Game.clabel(self, "BOU'S RAG", Rect2(16, 322, 150, 34), 20, Color("#ff6b6b"), 5)
    rag_bar = Game.bar(self, Rect2(170, 328, S.x - 186, 24), Color("#e74c3c"), rag)
    Game.clabel(self, "SUSPICION", Rect2(16, 360, 150, 34), 20, Color("#c39bd3"), 5)
    sus_bar = Game.bar(self, Rect2(170, 366, S.x - 186, 24), Color("#9b59b6"), sus)
    counter = Game.clabel(self, "", Rect2(0, S.y * 0.56 + 8, S.x, 40), 26, Color.WHITE, 8)
    var bh := 92.0
    var y0 := S.y - 4 * (bh + 10) - 8
    for i in range(4):
        var b := Game.button("", Color("#3d2a5c"), Vector2(S.x - 32, bh), 25)
        b.position = Vector2(16, y0 + i * (bh + 10))
        var tag := Game.label("", 15, Color.WHITE, 4)
        tag.name = "Tag"
        tag.position = Vector2(14, 4)
        b.add_child(tag)
        b.pressed.connect(_answer.bind(i))
        add_child(b)
        answer_btns.append(b)
    Game.top_bar(self, "JAMAI EDITION", S)
    questions = Game.QUESTIONS.duplicate()
    questions.shuffle()
    var tw := create_tween()
    tw.tween_interval(0.5)
    tw.tween_callback(_next_question)


func _next_question() -> void:
    if finished:
        return
    if q_index >= TOTAL_Q:
        _end(true)
        return
    current_q = questions[q_index % questions.size()]
    q_index += 1
    counter.text = "Question %d / %d" % [q_index, TOTAL_Q]
    q_label.text = "BOU: " + str(current_q[0])
    face.texture = Game.tex("face_bou_suspicious" if rag < 60 else "face_bou_angry")
    order = [0, 1, 2, 3]
    order.shuffle()
    for i in range(4):
        var k: int = order[i]
        var b: Button = answer_btns[i]
        b.text = "      " + str(current_q[k + 1])
        b.disabled = false
        var tag: Label = b.get_node("Tag")
        tag.text = KINDS[k]
        tag.add_theme_color_override("font_color", Color(KIND_COLORS[k]))
        b.scale = Vector2(0.85, 0.85)
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2.ONE, 0.2).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    q_time = 9.0 if sus < 70 else 6.5
    q_left = q_time
    waiting = true
    Game.sfx("pop")
    Game.set_pose(jam, "idle")
    Game.set_pose(bou, "idle")


func _process(delta: float) -> void:
    if not waiting or finished:
        return
    q_left -= delta
    timer_bar.value = 100.0 * q_left / q_time
    if q_left <= 0.0:
        waiting = false
        _resolve(-1)


func _answer(i: int) -> void:
    if not waiting:
        return
    waiting = false
    _resolve(order[i])


func _resolve(kind: int) -> void:
    for b in answer_btns:
        b.disabled = true
    var d_rag := 0.0
    var d_sus := 0.0
    var good := false
    var face_name := "face_bou_angry"
    if kind == -1:
        d_rag = 20
        Game.bubble(self, "Chup kore achho keno?!", Vector2(S.x * 0.3, S.y * 0.30), Color("#ffe3ec"), 1.6, 300)
    else:
        Game.bubble(self, str(current_q[kind + 1]), Game.char_center(jam) + Vector2(0, -220), Color("#e3f2ff"), 1.6, 280)
        match kind:
            0:
                if randf() < 0.55:
                    d_rag = -6
                    d_sus = 12
                    good = true
                    face_name = "face_bou_suspicious"
                else:
                    d_rag = 14
                    d_sus = 18
            1:
                d_rag = 10
                d_sus = -10
                if randf() < 0.3:
                    d_rag = -10
                    good = true
                    face_name = "face_bou_laugh"
            2:
                if sorry_streak >= 2:
                    d_rag = 8
                    Game.bubble(self, "Shudhu sorry bolle hobe na!", Vector2(S.x * 0.3, S.y * 0.34), Color("#ffe3ec"), 1.6, 300)
                else:
                    d_rag = -14
                    good = true
                    face_name = "face_bou_love"
            3:
                if randf() < 0.5:
                    d_rag = -18
                    good = true
                    face_name = "face_bou_laugh"
                else:
                    d_rag = 18
                    d_sus = 6
                    face_name = "face_bou_shocked"
    sorry_streak = sorry_streak + 1 if kind == 2 else 0
    rag = clampf(rag + d_rag, 0, 100)
    sus = clampf(sus + d_sus, 0, 100)
    face.texture = Game.tex(face_name)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(rag_bar, "value", rag, 0.4)
    tw.tween_property(sus_bar, "value", sus, 0.4)
    var react: String = Game.BOU_GOOD.pick_random() if good else Game.BOU_BAD.pick_random()
    q_label.text = "BOU: " + react
    if good:
        Game.sfx("heal")
        Game.burst(self, Game.char_center(bou) + Vector2(0, -120), Color(1, 0.6, 0.8), 10, "icon_heart")
        Game.set_pose(jam, "idle")
    else:
        Game.sfx("bonk")
        Game.set_pose(bou, "attack")
        Game.throw_prop(self, ["icon_slipper", "icon_pillow", "icon_jharu"].pick_random(), Game.char_center(bou), Game.char_center(jam), 0.25, 110)
        var hit_tw := create_tween()
        hit_tw.tween_interval(0.25)
        hit_tw.tween_callback(_jam_hit)
    var next := create_tween()
    next.tween_interval(1.9)
    if rag >= 100.0:
        next.tween_callback(_end.bind(false))
    else:
        next.tween_callback(_next_question)


func _jam_hit() -> void:
    Game.set_pose(jam, "hit")
    Game.vibrate(25)
    Game.burst(self, Game.char_center(jam), Color(1, 1, 0.6), 8)
    Game.shake(jam, 10, 0.25)


func _end(survived: bool) -> void:
    if finished:
        return
    finished = true
    waiting = false
    Game.data["rag"] = int(rag)
    Game.data["suspicion"] = int(sus)
    Game.save()
    if survived:
        var stars := 3 if rag < 40 else (2 if rag < 70 else 1)
        var taka := 150 + int((100.0 - rag) * 2.0)
        Game.add_rewards(taka, stars, 2)
        Game.unlock("survivor")
        Game.report("survive")
        Game.set_pose(jam, "idle")
        Game.set_pose(bou, "idle")
        Game.burst(self, Vector2(S.x * 0.5, S.y * 0.4), Color(1, 0.7, 0.85), 20, "icon_heart")
        Game.result_panel(self, S, "YOU SURVIVED!", ["Final RAG: %d" % int(rag), "+%d Taka   +%d stars   +2 hearts" % [taka, stars], "Bou: \"Thik ache... cha banao.\""], _restart, true)
    else:
        _chase()


func _chase() -> void:
    Game.set_pose(jam, "run")
    Game.set_flip(jam, false)
    Game.set_pose(bou, "run")
    Game.sfx("whoosh")
    Game.float_text(self, "RAG 100!!", Vector2(S.x * 0.5, S.y * 0.32), Color("#ff3b3b"), 64)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(jam, "position:x", S.x + 300, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.tween_property(bou, "position:x", S.x + 150, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.3)
    tw.set_parallel(false)
    tw.tween_callback(_lost_panel)


func _lost_panel() -> void:
    Game.add_rewards(40, 0, 0)
    Game.result_panel(self, S, "CAUGHT!", ["You lasted %d questions" % max(0, q_index - 1), "+40 Taka for bravery", "Tip: mix SORRY with FUNNY answers"], _restart, false)


func _restart() -> void:
    Game.goto("jamai")


func ci_poke() -> void:
    _answer(0)
    _resolve(2)
    _resolve(3)
    _end(false)
