extends Control
# OUR APARTMENT: interactive Dhaka home. Tap things, share quiet moments, daily chest.

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D
var busy := false
const SPOTS := [
    ["fan", Vector2(0.53, 0.06), 110.0],
    ["clock", Vector2(0.88, 0.16), 70.0],
    ["window", Vector2(0.53, 0.27), 110.0],
    ["table", Vector2(0.79, 0.37), 100.0],
    ["tv", Vector2(0.97, 0.43), 90.0],
    ["sofa", Vector2(0.15, 0.5), 110.0],
    ["plant", Vector2(0.27, 0.35), 70.0],
    ["cup", Vector2(0.1, 0.72), 70.0],
]


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.0)
    bou = Game.make_char("bou", "idle", 330)
    bou.position = Game.cover_point("bg_apartment", S, Vector2(0.38, 0.8))
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", 320)
    jam.position = Game.cover_point("bg_apartment", S, Vector2(0.64, 0.82))
    add_child(jam)
    Game.idle_bob(jam, 0.03, 0.7)
    Game.top_bar(self, "OUR APARTMENT", S)
    Game.clabel(self, "Tap around the house!", Rect2(0, 100, S.x, 40), 24, Color.WHITE, 8)
    var bw := (S.x - 50) / 4.0
    var btns := [["QUIET MOMENT", "#d63a6a", _quiet], ["WARDROBE", "#6b3fa0", Game.goto.bind("profile")], ["DAILY CHEST", "#e67e22", _daily], ["AWARDS", "#25a065", _awards]]
    for i in range(btns.size()):
        var d: Array = btns[i]
        var b := Game.button(str(d[0]), Color(str(d[1])), Vector2(bw, 92), 18)
        b.position = Vector2(10 + i * (bw + 10), S.y - 104)
        b.pressed.connect(d[2])
        add_child(b)


func _daily() -> void:
    Game.open_daily(self, S)


func _awards() -> void:
    Game.open_achievements(self, S)


func _gui_input(event) -> void:
    if not (event is InputEventMouseButton) or not event.pressed:
        return
    var p: Vector2 = event.position
    if p.y < 96 or p.y > S.y - 110:
        return
    if p.distance_to(Game.char_center(bou)) < 100:
        Game.sfx("boing", 1.2)
        Game.bubble(self, ["Ki dekhcho?", "Bazar ke korbe?", "Tumi na... pagol!", "Cha khabe?"].pick_random(), Game.char_center(bou) + Vector2(0, -260), Color("#ffe3ec"), 1.5, 220)
        return
    if p.distance_to(Game.char_center(jam)) < 100:
        Game.sfx("boing", 0.8)
        Game.bubble(self, Game.JAMAI_LINES.pick_random(), Game.char_center(jam) + Vector2(0, -260), Color("#e3f2ff"), 1.5, 220)
        return
    for s in SPOTS:
        var c := Game.cover_point("bg_apartment", S, s[1])
        if p.distance_to(c) < float(s[2]):
            _spot(str(s[0]), c)
            return


func _spot(id: String, c: Vector2) -> void:
    var once_key := "apt_" + id
    var first: bool = not Game.session_flags.has(once_key)
    Game.session_flags[once_key] = true
    match id:
        "fan":
            Game.sfx("whoosh")
            Game.bubble(self, "Fan at full speed! Dhaka heat: defeated.", c + Vector2(0, 60), Color.WHITE, 1.6, 280)
        "clock":
            var t := Time.get_time_dict_from_system()
            var hr := int(t["hour"])
            var msg := "It's %02d:%02d. " % [hr, int(t["minute"])]
            msg += "Jamai is LATE!" if hr >= 21 else "Bazar time!"
            Game.bubble(self, msg, c + Vector2(-120, 50), Color.WHITE, 1.8, 260)
        "window":
            var w := ["Rain is coming! Save the laundry!", "Traffic jam all the way to Gulshan.", "The neighbour's cat is watching.", "Beautiful Dhaka sunset."]
            Game.bubble(self, w.pick_random(), c + Vector2(0, 80), Color.WHITE, 1.8, 280)
        "table":
            Game.sfx("heal")
            Game.bubble(self, "Bhuna khichuri for dinner!", c + Vector2(-80, 60), Color.WHITE, 1.6, 260)
            if first:
                Game.add_rewards(0, 0, 1)
                Game.float_text(self, "+1 heart", c, Color("#ff9ecb"), 34)
        "tv":
            Game.bubble(self, "Natok time. Shhh... no cricket now!", c + Vector2(-200, 60), Color.WHITE, 1.8, 280)
        "sofa":
            _quiet()
        "plant":
            if Game.data["plant_date"] != Time.get_date_string_from_system():
                Game.data["plant_date"] = Time.get_date_string_from_system()
                Game.add_rewards(20, 0, 0)
                Game.sfx("coin")
                Game.float_text(self, "Watered the money plant! +20 Tk", c, Color("#7dff8a"), 30)
            else:
                Game.bubble(self, "Already watered today.", c + Vector2(0, 60), Color.WHITE, 1.4, 240)
        "cup":
            Game.sfx("heal")
            Game.bubble(self, "Fresh doodh cha!", c + Vector2(80, -100), Color.WHITE, 1.4, 220)
    Game.burst(self, c, Color(1, 1, 0.8), 6, "")


func _quiet() -> void:
    if busy:
        return
    busy = true
    var mid := Game.cover_point("bg_apartment", S, Vector2(0.5, 0.8))
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position", mid + Vector2(-70, 0), 0.8).set_trans(Tween.TRANS_SINE)
    tw.tween_property(jam, "position", mid + Vector2(70, 10), 0.8).set_trans(Tween.TRANS_SINE)
    tw.set_parallel(false)
    tw.tween_callback(_quiet_moment)
    tw.tween_interval(3.2)
    tw.tween_callback(_quiet_end)


func _quiet_moment() -> void:
    Game.set_pose(bou, "idle")
    Game.sfx("heal")
    var lines := [
        ["Tumi na thakle ke amar cha banabe?", "Ami to achhi, shob shomoy."],
        ["Sorry for the wet towel...", "Thik ache. Kintu last time!"],
        ["Cholo, rickshaw e ghuri?", "Cholo! Tumi bhara dibe."],
        ["Don't angry me.", "Ami raag kori na... ektu kori."],
    ]
    var pair: Array = lines.pick_random()
    Game.bubble(self, str(pair[0]), Game.char_center(jam) + Vector2(0, -280), Color("#e3f2ff"), 1.4, 260)
    var tw := create_tween()
    tw.tween_interval(1.5)
    tw.tween_callback(Game.bubble.bind(self, str(pair[1]), Game.char_center(bou) + Vector2(0, -280), Color("#ffe3ec"), 1.5, 260))
    for k in range(4):
        var t2 := create_tween()
        t2.tween_interval(k * 0.5)
        t2.tween_callback(Game.burst.bind(self, (Game.char_center(bou) + Game.char_center(jam)) * 0.5 + Vector2(0, -120), Color(1, 0.6, 0.8), 6, "icon_heart"))
    Game.change_mood(-10, -5)
    Game.unlock("quiet")
    if not Game.session_flags.has("quiet_reward"):
        Game.session_flags["quiet_reward"] = true
        Game.add_rewards(0, 0, 2)


func _quiet_end() -> void:
    busy = false
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position", Game.cover_point("bg_apartment", S, Vector2(0.38, 0.8)), 0.8)
    tw.tween_property(jam, "position", Game.cover_point("bg_apartment", S, Vector2(0.64, 0.82)), 0.8)


func ci_poke() -> void:
    for s in SPOTS:
        _spot(str(s[0]), Vector2(300, 400))
    _quiet_moment()
    _daily()
    _awards()
