extends Control
# JAMAI EDITION: conversation survival. 10 questions, 5 ways to react, 4 meters,
# plus quick apartment events (find Bou's charger, hide the evidence).

const TOTAL_Q := 10
const ACTIONS := [
    ["EXCUSE", "#d9762a", "ui_star"],
    ["DEFEND", "#2878b8", "ui_trophy"],
    ["DISTRACT", "#c23866", "pw_flower"],
    ["APOLOGISE", "#2f9a5c", "pw_sorry"],
    ["PANIC!", "#6c3fa0", "jr_run"],
]
const SPOTS := [Vector2(0.12, 0.46), Vector2(0.24, 0.62), Vector2(0.71, 0.36), Vector2(0.93, 0.5), Vector2(0.86, 0.78), Vector2(0.06, 0.86), Vector2(0.5, 0.48)]

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D
var q_label: Label
var counter: Label
var timer_bar: ProgressBar
var meters := {}
var vals := {"love": 60.0, "rag": 30.0, "sus": 20.0, "panic": 10.0}
var btns := []
var questions := []
var current := []
var q_index := 0
var q_time := 9.0
var q_left := 9.0
var waiting := false
var finished := false
var last_action := -1
var same_count := 0
var event_layer: Control = null
var event_left := 0.0
var event_found := 0
var event_need := 1


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.12)
    vals["rag"] = clampf(float(Game.data["rag"]), 15.0, 55.0)
    vals["sus"] = clampf(float(Game.data["suspicion"]), 10.0, 50.0)
    var ch: float = minf(S.y * 0.6, 430.0)
    bou = Game.make_char("bou", "idle", ch)
    bou.position = Vector2(S.x * 0.13, S.y - 128)
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", ch * 0.97)
    jam.position = Vector2(S.x * 0.87, S.y - 128)
    Game.set_flip(jam, true)
    add_child(jam)
    Game.idle_bob(jam, 0.025, 0.6)
    # question card
    var cw := S.x * 0.5
    var qp := Game.panel(Rect2((S.x - cw) * 0.5, 82, cw, 150), Color(1, 0.96, 0.93, 0.97), 24)
    add_child(qp)
    counter = Game.label("", 17, Color(0.55, 0.2, 0.35), 0)
    counter.position = Vector2(18, 6)
    counter.size = Vector2(300, 26)
    qp.add_child(counter)
    q_label = Game.clabel(qp, "", Rect2(16, 28, cw - 32, 112), 27, Color(0.3, 0.05, 0.15), 0)
    timer_bar = Game.bar(self, Rect2((S.x - cw) * 0.5 + 20, 238, cw - 40, 12), Game.C_GOLD, 100)
    # meters
    var defs := [["love", "RELATIONSHIP", "#ff5c8a"], ["rag", "RAG", "#e74c3c"], ["sus", "SUSPICION", "#9b59b6"], ["panic", "PANIC", "#f39c12"]]
    var mw := cw / 2.0 - 10
    for i in range(defs.size()):
        var d: Array = defs[i]
        var x := (S.x - cw) * 0.5 + (i % 2) * (mw + 20)
        var y := 262 + int(i / 2) * 44
        Game.llabel(self, str(d[1]), Rect2(x, y, 150, 20), 15, Color.WHITE, 4)
        meters[d[0]] = Game.bar(self, Rect2(x, y + 20, mw, 16), Color(str(d[2])), float(vals[d[0]]))
    # action buttons
    var bw := (S.x - 40 - 4 * 10) / 5.0
    for i in range(ACTIONS.size()):
        var a: Array = ACTIONS[i]
        var b := Game.button("", Color(str(a[1])), Vector2(bw, 112), 17)
        b.position = Vector2(20 + i * (bw + 10), S.y - 122)
        b.add_child(Game.icon_rect(str(a[2]), Rect2(6, 6, 44, 44)))
        Game.llabel(b, str(a[0]), Rect2(54, 6, bw - 58, 44), 19, Color.WHITE, 5)
        var line := Game.label("", 15, Color(1, 0.95, 0.85), 4)
        line.name = "Line"
        line.position = Vector2(8, 50)
        line.size = Vector2(bw - 16, 56)
        line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        b.add_child(line)
        b.pressed.connect(_act.bind(i))
        add_child(b)
        btns.append(b)
    Game.top_bar(self, "JAMAI EDITION", S)
    questions = Game.QUESTIONS.duplicate()
    questions.shuffle()
    var tw := create_tween()
    tw.tween_interval(0.5)
    tw.tween_callback(_next_question)


func _set_buttons(on: bool) -> void:
    for b in btns:
        b.disabled = not on


func _next_question() -> void:
    if finished:
        return
    if q_index >= TOTAL_Q:
        _end(true)
        return
    if q_index == 3 or q_index == 7:
        _start_event(q_index == 3)
        return
    current = questions[q_index % questions.size()]
    q_index += 1
    counter.text = "QUESTION %d / %d" % [q_index, TOTAL_Q]
    q_label.text = "BOU: " + str(current[0])
    Game.pose_then(bou, "talk", 1.5)
    Game.set_pose(jam, "idle")
    var lines := [str(current[1]), str(current[2]), "Give flowers... or cha?", str(current[3]), "Run away from this conversation!"]
    for i in range(btns.size()):
        var b: Button = btns[i]
        var l: Label = b.get_node("Line")
        l.text = lines[i]
        b.scale = Vector2(0.85, 0.85)
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2.ONE, 0.2).set_delay(i * 0.04).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    _set_buttons(true)
    q_time = 8.0 if vals["sus"] < 60.0 else 5.5
    q_left = q_time
    waiting = true
    Game.sfx("pop")


func _process(delta: float) -> void:
    if finished:
        return
    if event_layer != null:
        event_left -= delta
        timer_bar.value = 100.0 * event_left / 6.0
        if event_left <= 0.0:
            _end_event(false)
        return
    if not waiting:
        return
    q_left -= delta
    timer_bar.value = 100.0 * q_left / q_time
    if q_left <= 0.0:
        waiting = false
        _resolve(-1)


func _act(i: int) -> void:
    if not waiting:
        return
    waiting = false
    _resolve(i)


func _resolve(kind: int) -> void:
    _set_buttons(false)
    if kind == last_action:
        same_count += 1
    else:
        same_count = 0
    last_action = kind
    var good := false
    var d := {"love": 0.0, "rag": 0.0, "sus": 0.0, "panic": 0.0}
    var jam_line := ""
    match kind:
        -1:
            d["rag"] = 18.0
            d["panic"] = 10.0
            jam_line = "...um... uh..."
        0:
            jam_line = str(current[1])
            if randf() < 0.55:
                good = true
                d["rag"] = -6.0
                d["sus"] = 10.0
            else:
                d["rag"] = 14.0
                d["sus"] = 16.0
        1:
            jam_line = str(current[2])
            d["sus"] = -14.0
            if vals["sus"] > 45.0:
                good = true
                d["rag"] = -4.0
            else:
                d["rag"] = 10.0
        2:
            var gift: String = "pw_flower" if randf() < 0.5 else "pw_cha"
            jam_line = "For you, jaan!" if gift == "pw_flower" else "Cha banalam, tomar jonno!"
            Game.throw_prop(self, gift, Game.char_center(jam), Game.char_center(bou), 0.45, 120, 0.2)
            if same_count >= 1:
                d["sus"] = 15.0
                d["rag"] = 6.0
            else:
                good = true
                d["rag"] = -15.0
                d["love"] = 8.0
        3:
            jam_line = str(current[3])
            if same_count >= 2:
                d["rag"] = 8.0
                d["sus"] = 6.0
            else:
                good = true
                d["rag"] = -12.0
                d["love"] = 5.0
                d["panic"] = -10.0
        4:
            jam_line = "BYEEE!"
            d["panic"] = 25.0
            d["rag"] = 8.0
            _panic_run()
    if kind != 4 and jam_line != "":
        Game.pose_then(jam, "talk", 1.0)
        Game.bubble(self, jam_line, Game.char_head(jam) + Vector2(-60, -60), Color("#e3f2ff"), 1.5, 280)
    if not good and kind != 4:
        d["love"] = float(d["love"]) - 6.0
    for k in d.keys():
        vals[k] = clampf(float(vals[k]) + float(d[k]), 0.0, 100.0)
    _update_meters()
    var react := ""
    if kind == -1:
        react = "Chup kore achho keno?!"
    elif kind == 2 and same_count >= 1:
        react = "Abar gift? Ki lukacho?!"
    elif kind == 3 and same_count >= 2:
        react = "Shudhu sorry bolle hobe na!"
    elif kind == 4:
        react = "Kothay palacho?! Dara!"
    else:
        react = str(Game.BOU_GOOD.pick_random()) if good else str(Game.BOU_BAD.pick_random())
    var tw := create_tween()
    tw.tween_interval(0.7)
    tw.tween_callback(_bou_react.bind(good, react))
    tw.tween_interval(1.5)
    tw.tween_callback(_after_answer)


func _bou_react(good: bool, react: String) -> void:
    q_label.text = "BOU: " + react
    if good:
        Game.sfx("heal")
        Game.pose_then(bou, "win", 1.0)
        Game.pose_then(jam, "win", 1.0)
        Game.burst(self, Game.char_head(bou), Color(1, 0.6, 0.8), 10, "ui_heart")
    else:
        Game.sfx("bonk")
        Game.pose_then(bou, "attack", 0.6)
        Game.throw_prop(self, str(["pw_juta", "pw_jharu", "pw_bshield"].pick_random()), Game.char_center(bou) + Vector2(60, -40), Game.char_center(jam), 0.28, 110)
        var t := create_tween()
        t.tween_interval(0.28)
        t.tween_callback(_jam_hit)


func _jam_hit() -> void:
    Game.pose_then(jam, "hit", 0.7)
    Game.vibrate(30)
    Game.shake(jam, 10, 0.25)
    Game.burst(self, Game.char_center(jam), Color(1, 1, 0.6), 8)


func _panic_run() -> void:
    Game.set_flip(jam, false)
    Game.set_pose(jam, "run")
    Game.sfx("whoosh")
    var home_x := S.x * 0.87
    var tw := create_tween()
    tw.tween_property(jam, "position:x", S.x + 250, 0.5)
    tw.tween_interval(0.6)
    tw.tween_callback(Game.set_flip.bind(jam, true))
    tw.tween_property(jam, "position:x", home_x, 0.5)
    tw.tween_callback(Game.set_pose.bind(jam, "hit"))


func _after_answer() -> void:
    if vals["rag"] >= 100.0 or vals["love"] <= 0.0 or vals["panic"] >= 100.0:
        _end(false)
    else:
        _next_question()


func _update_meters() -> void:
    for k in meters.keys():
        var pb: ProgressBar = meters[k]
        var tw := create_tween()
        tw.tween_property(pb, "value", float(vals[k]), 0.4)


# ---------------------------------------------------------------- quick events
func _start_event(charger: bool) -> void:
    _set_buttons(false)
    event_layer = Control.new()
    event_layer.size = S
    event_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(event_layer)
    event_left = 6.0
    event_found = 0
    var spots := SPOTS.duplicate()
    spots.shuffle()
    if charger:
        event_need = 1
        q_label.text = "BOU: Amar CHARGER kothay?! Find it in 6 seconds!"
        for i in range(4):
            _event_item(spots[i], i == 0, "ui_sound" if i == 0 else "ui_star")
    else:
        event_need = 3
        q_label.text = "BOU is coming! Hide the 3 pieces of mishti evidence!"
        for i in range(3):
            _event_item(spots[i], true, "pw_cha")
    counter.text = "QUICK EVENT!"
    Game.sfx("power")
    Game.pose_then(bou, "talk", 1.5)


func _event_item(uv: Vector2, real: bool, icon: String) -> void:
    var p := Game.bg_point("landscape_apartment", S, uv)
    p.y = clampf(p.y, 340, S.y - 220)
    var b := Game.icon_button(icon, Vector2(96, 96))
    b.position = p - Vector2(48, 48)
    b.pressed.connect(_event_tap.bind(b, real))
    event_layer.add_child(b)
    var tw := b.create_tween().set_loops()
    tw.tween_property(b, "rotation", 0.15, 0.3)
    tw.tween_property(b, "rotation", -0.15, 0.3)


func _event_tap(b: Button, real: bool) -> void:
    if event_layer == null:
        return
    if real:
        event_found += 1
        Game.sfx("coin")
        Game.burst(self, b.position + Vector2(48, 48), Color(1, 0.9, 0.5), 10)
        b.queue_free()
        if event_found >= event_need:
            _end_event(true)
    else:
        Game.sfx("miss")
        vals["panic"] = minf(100.0, float(vals["panic"]) + 6.0)
        Game.float_text(self, "Not there!", b.position + Vector2(48, 0), Color("#ffb36a"), 30)
        b.queue_free()
        _update_meters()


func _end_event(ok: bool) -> void:
    if event_layer == null:
        return
    event_layer.queue_free()
    event_layer = null
    q_index += 1
    if ok:
        vals["love"] = minf(100.0, float(vals["love"]) + 10.0)
        vals["rag"] = maxf(0.0, float(vals["rag"]) - 10.0)
        q_label.text = "BOU: Hmm... good. Very good."
        Game.pose_then(bou, "win", 1.0)
        Game.sfx("win")
    else:
        vals["rag"] = minf(100.0, float(vals["rag"]) + 15.0)
        vals["panic"] = minf(100.0, float(vals["panic"]) + 10.0)
        q_label.text = "BOU: TOO SLOW!"
        Game.pose_then(bou, "attack", 0.8)
        Game.sfx("lose")
    _update_meters()
    var tw := create_tween()
    tw.tween_interval(1.6)
    tw.tween_callback(_after_answer)


# ---------------------------------------------------------------- end
func _end(survived: bool) -> void:
    if finished:
        return
    finished = true
    waiting = false
    _set_buttons(false)
    Game.data["rag"] = int(vals["rag"])
    Game.data["suspicion"] = int(vals["sus"])
    Game.save()
    if survived:
        var stars := 3 if vals["rag"] < 35.0 else (2 if vals["rag"] < 65.0 else 1)
        var taka := 150 + int(float(vals["love"]) * 2.0)
        Game.add_rewards(taka, stars, 2)
        Game.unlock("survivor")
        Game.report("survive")
        Game.set_pose(bou, "win")
        Game.set_pose(jam, "win")
        Game.result_panel(self, S, "YOU SURVIVED!", ["Relationship %d   Rag %d" % [int(vals["love"]), int(vals["rag"])], "+%d Taka   +%d stars   +2 hearts" % [taka, stars], "Bou: \"Thik ache... cha banao.\""], _restart, true)
    else:
        Game.set_flip(jam, false)
        Game.set_pose(jam, "run")
        Game.set_pose(bou, "run")
        Game.sfx("whoosh")
        var tw := create_tween().set_parallel(true)
        tw.tween_property(jam, "position:x", S.x + 300, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        tw.tween_property(bou, "position:x", S.x + 200, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.3)
        tw.set_parallel(false)
        tw.tween_callback(_lost_panel)


func _lost_panel() -> void:
    Game.add_rewards(40, 0, 0)
    Game.result_panel(self, S, "CAUGHT!", ["You lasted %d questions" % maxi(0, q_index - 1), "+40 Taka for bravery", "Tip: mix DISTRACT, DEFEND and APOLOGISE"], _restart, false)


func _restart() -> void:
    Game.goto("jamai")


func ci_poke() -> void:
    if current.is_empty():
        current = questions[0]
    waiting = true
    _act(2)
    _resolve(3)
    _start_event(true)
    _end_event(true)
    _end(true)
