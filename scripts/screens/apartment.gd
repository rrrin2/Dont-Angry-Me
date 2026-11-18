extends Control
# OUR APARTMENT: tap around the house, funny quiet-moment conversations, rewards.

# Each conversation: list of [speaker, line, pose]
const CHATS := [
    [["bou", "Ami ki mota hoye gechi?", "talk"], ["jamai", "...Next question please.", "idle"], ["bou", "WRONG ANSWER.", "attack"], ["jamai", "I mean... you look PERFECT!", "win"]],
    [["jamai", "Tumi ki amar upor ekhono raag?", "talk"], ["bou", "Na.", "idle"], ["jamai", "Sure?", "talk"], ["bou", "Ekhon holam.", "attack"]],
    [["jamai", "Cholo, rickshaw-e ghurte jai!", "talk"], ["bou", "Bhara ke dibe?", "talk"], ["jamai", "...Hete jai?", "idle"], ["bou", "Romantic. Very romantic.", "idle"]],
    [["bou", "Wet towel ta abar bed-e keno?", "talk"], ["jamai", "Gravity.", "talk"], ["bou", "Newton-ke phone dao. Ekhon.", "attack"]],
    [["bou", "Amar charger kothay?", "talk"], ["jamai", "Ekta SAFE jaygay rekhechi.", "talk"], ["bou", "Safe jayga ta kothay?", "talk"], ["jamai", "...Seta to safe, tai mone nai.", "hit"]],
    [["bou", "Bazar theke dhonia ante bolechilam.", "talk"], ["jamai", "Ami ILISH enechi!", "win"], ["bou", "Dhonia koi?!", "attack"], ["jamai", "Ilish khub khushi, dhonia lage na!", "talk"]],
    [["jamai", "Dinner-e ki khabe, jaan?", "talk"], ["bou", "Ja tumi chao.", "idle"], ["jamai", "Biryani?", "talk"], ["bou", "Na.", "idle"], ["jamai", "...Dangerous game eta.", "hit"]],
    [["bou", "Amake bhalobasho?", "talk"], ["jamai", "Wi-Fi-er cheyeo beshi!", "win"], ["bou", "Phone-er battery-r cheye?", "talk"], ["jamai", "...Thinking...", "idle"], ["bou", "THINKING?!", "attack"]],
    [["bou", "Fuchka khete jabo.", "talk"], ["jamai", "Doctor mana koreche.", "talk"], ["bou", "Doctor-keo niye jabo.", "win"]],
    [["jamai", "Ami ekta kotha boli? Raag korbe na?", "talk"], ["bou", "Bolo.", "idle"], ["jamai", "Tomar mishti ta... ami kheyechi.", "hit"], ["bou", "Juta ta kothay rakhlam...", "attack"]],
    [["bou", "Ami jodi ek shoptaho kotha na boli?", "talk"], ["jamai", "Peace and quiet!", "win"], ["bou", "KI BOLLE?!", "attack"], ["jamai", "I said... I'll MISS you!", "talk"]],
    [["bou", "Amar ranna kemon?", "talk"], ["jamai", "Five star restaurant!", "win"], ["bou", "Konta? Naam bolo.", "talk"], ["jamai", "...Tomar haater ranna-r restaurant.", "idle"], ["bou", "Hmm. Pass.", "win"]],
    [["jamai", "Ajke tomake khub shundor lagche.", "talk"], ["bou", "Ki chai?", "idle"], ["jamai", "Kichu na! Shudhu... remote ta.", "talk"]],
    [["bou", "Amar ma ashche ei weekend.", "talk"], ["jamai", "Ki moja! Ami khub khushi!", "win"], ["bou", "Tomar mukh dekhe to mone hoy na.", "talk"], ["jamai", "Eta khushi-r mukh. Ektu tired.", "hit"]],
    [["jamai", "Cha banabo?", "talk"], ["bou", "Hmm.", "idle"], ["jamai", "Chini kotota?", "talk"], ["bou", "Biye-r eto bochor por eta jano na?", "attack"]],
]
const SPOTS := [
    ["fan", Vector2(0.5, 0.03), 120.0],
    ["window", Vector2(0.52, 0.27), 120.0],
    ["table", Vector2(0.75, 0.42), 100.0],
    ["tv", Vector2(0.97, 0.33), 80.0],
    ["sofa", Vector2(0.14, 0.5), 110.0],
    ["plant", Vector2(0.34, 0.4), 70.0],
    ["lamp", Vector2(0.23, 0.31), 60.0],
    ["cup", Vector2(0.08, 0.82), 70.0],
]

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D
var busy := false
var chat_order := []
var chat_i := 0


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.0)
    bou = Game.make_char("bou", "idle", 370)
    bou.position = _home("bou")
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", 360)
    jam.position = _home("jamai")
    Game.set_flip(jam, true)
    add_child(jam)
    Game.idle_bob(jam, 0.025, 0.7)
    Game.top_bar(self, "OUR APARTMENT", S)
    var dock := Game.panel(Rect2(S.x - 250, 84, 234, 470), Color(0.08, 0.03, 0.12, 0.82), 22)
    add_child(dock)
    var acts := [["ui_heart", "QUIET MOMENT", _quiet], ["ui_wardrobe", "WARDROBE", Game.goto.bind("wardrobe")], ["ui_chest", "DAILY CHEST", _daily], ["ui_trophy", "AWARDS", _awards]]
    for i in range(acts.size()):
        var a: Array = acts[i]
        var b := Game.button("", Color("#5b3590") if i > 0 else Color("#c23866"), Vector2(210, 100), 18)
        b.position = Vector2(S.x - 238, 96 + i * 112)
        b.add_child(Game.icon_rect(str(a[0]), Rect2(6, 10, 80, 80)))
        Game.llabel(b, str(a[1]), Rect2(90, 0, 114, 100), 19, Color.WHITE, 5)
        b.pressed.connect(a[2])
        add_child(b)
    Game.clabel(self, "Tap things around the house. Tap QUIET MOMENT for a couple scene!", Rect2(20, S.y - 46, S.x - 290, 40), 19, Color.WHITE, 6)
    chat_order = range(CHATS.size())
    chat_order.shuffle()


func _home(who: String) -> Vector2:
    var p := Game.bg_point("landscape_apartment", S, Vector2(0.4 if who == "bou" else 0.6, 0.86))
    return Vector2(p.x, minf(p.y, S.y - 30))


func _daily() -> void:
    Game.open_daily(self, S)


func _awards() -> void:
    Game.open_achievements(self, S)


func _gui_input(event) -> void:
    if not (event is InputEventMouseButton) or not event.pressed or busy:
        return
    var p: Vector2 = event.position
    if p.y < 76 or p.x > S.x - 260:
        return
    if p.distance_to(Game.char_center(bou)) < 100:
        Game.sfx("boing", 1.2)
        Game.pose_then(bou, "talk", 1.2)
        Game.bubble(self, str(["Ki dekhcho?", "Bazar ke korbe?", "Tumi na... pagol!", "Cha khabe?", "Ajke dinner bahire!"].pick_random()), Game.char_head(bou) + Vector2(0, -60), Color("#ffe3ec"), 1.5, 230)
        return
    if p.distance_to(Game.char_center(jam)) < 100:
        Game.sfx("boing", 0.8)
        Game.pose_then(jam, "talk", 1.2)
        Game.bubble(self, str(Game.JAMAI_LINES.pick_random()), Game.char_head(jam) + Vector2(0, -60), Color("#e3f2ff"), 1.5, 230)
        return
    for s in SPOTS:
        var c := Game.bg_point("landscape_apartment", S, s[1])
        if p.distance_to(c) < float(s[2]):
            _spot(str(s[0]), c)
            return


func _spot(id: String, c: Vector2) -> void:
    var first: bool = not Game.session_flags.has("apt_" + id)
    Game.session_flags["apt_" + id] = true
    var msg := ""
    match id:
        "fan":
            Game.sfx("whoosh")
            msg = "Fan at full speed! Dhaka heat: defeated."
        "window":
            msg = str(["Rain is coming! Save the laundry!", "Traffic jam all the way to Gulshan.", "The neighbour's cat is watching you.", "Beautiful Dhaka sunset."].pick_random())
        "table":
            Game.sfx("heal")
            msg = "Bhuna khichuri and ilish for dinner!"
            if first:
                Game.add_rewards(0, 0, 1)
                Game.float_text(self, "+1 heart", c, Color("#ff9ecb"), 32)
        "tv":
            msg = "Natok time. Shhh... no cricket now!"
        "sofa":
            _quiet()
            return
        "plant":
            if str(Game.data["plant_date"]) != Time.get_date_string_from_system():
                Game.data["plant_date"] = Time.get_date_string_from_system()
                Game.add_rewards(25, 0, 0)
                Game.sfx("coin")
                msg = "Watered the money plant! +25 Taka"
            else:
                msg = "Already watered today."
        "lamp":
            msg = "Load-shedding again? No... just the switch."
        "cup":
            Game.sfx("heal")
            msg = "Fresh doodh cha. Still hot!"
    Game.bubble(self, msg, c + Vector2(0, 40), Color.WHITE, 1.8, 300)
    Game.burst(self, c, Color(1, 1, 0.8), 6, "")


func _quiet() -> void:
    if busy:
        return
    busy = true
    var chat: Array = CHATS[int(chat_order[chat_i % chat_order.size()])]
    chat_i += 1
    var mid := (_home("bou") + _home("jamai")) * 0.5
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position", mid + Vector2(-95, 0), 0.6).set_trans(Tween.TRANS_SINE)
    tw.tween_property(jam, "position", mid + Vector2(95, 0), 0.6).set_trans(Tween.TRANS_SINE)
    tw.set_parallel(false)
    var t := 0.7
    for line in chat:
        tw.tween_callback(_say.bind(str(line[0]), str(line[1]), str(line[2])))
        var dur := 1.2 + str(line[1]).length() * 0.035
        tw.tween_interval(dur)
        t += dur
    tw.tween_callback(_quiet_end)


func _say(who: String, text: String, pose: String) -> void:
    var c: Node2D = bou if who == "bou" else jam
    Game.pose_then(c, pose, 1.4)
    Game.sfx("pop", 1.2 if who == "bou" else 0.85)
    var col := Color("#ffe3ec") if who == "bou" else Color("#e3f2ff")
    Game.bubble(self, text, Game.char_head(c) + Vector2(0, -70), col, 1.3 + text.length() * 0.03, 280)
    if pose == "attack":
        Game.throw_prop(self, "pw_bshield", Game.char_center(bou), Game.char_center(jam), 0.35, 90)


func _quiet_end() -> void:
    Game.burst(self, (Game.char_head(bou) + Game.char_head(jam)) * 0.5, Color(1, 0.6, 0.8), 14, "ui_heart")
    Game.sfx("heal")
    Game.change_mood(-6, -4)
    Game.unlock("quiet")
    if not Game.session_flags.has("quiet_reward"):
        Game.session_flags["quiet_reward"] = true
        Game.add_rewards(30, 0, 2)
        Game.toast("Quiet moment: +30 Taka  +2 hearts", Color("#ff9ecb"))
    var tw := create_tween().set_parallel(true)
    tw.tween_property(bou, "position", _home("bou"), 0.7)
    tw.tween_property(jam, "position", _home("jamai"), 0.7)
    tw.set_parallel(false)
    tw.tween_callback(_free)


func _free() -> void:
    busy = false


func ci_poke() -> void:
    for s in SPOTS:
        _spot(str(s[0]), Vector2(300, 300))
    busy = false
    _quiet()
    _say("bou", "Test line", "attack")
    _daily()
    _awards()
