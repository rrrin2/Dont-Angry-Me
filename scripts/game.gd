extends Node
# Global game system (autoload "Game"): save data, rewards, audio, art, characters, UI kit.

signal currency_changed

const SAVE_PATH := "user://dam_save_v4.json"
const POSES := ["idle", "talk", "run", "jump", "slide", "attack", "block", "hit", "win"]

const OUTFITS := {
    "bou": [
        {"name": "Pink Salwar Kameez", "price": 0},
        {"name": "Jamdani Saree", "price": 450},
        {"name": "Home Kurti", "price": 300},
        {"name": "Eid Anarkali", "price": 900},
        {"name": "Dhaka Outing", "price": 600},
    ],
    "jamai": [
        {"name": "Shirt + Lungi", "price": 0},
        {"name": "Navy Punjabi", "price": 450},
        {"name": "Casual Look", "price": 300},
        {"name": "Office Look", "price": 600},
        {"name": "Eid Punjabi", "price": 900},
    ],
}

const ACHIEVEMENTS := {
    "first_bonk": ["First Bonk", "Land your first hit in Excuse Me, Jamai!"],
    "combo_20": ["Combo Queen", "Reach a 20 combo in Excuse Me, Jamai!"],
    "story_done": ["Story Complete", "Clear all 5 chapters of Excuse Me, Jamai!"],
    "survivor": ["Survivor", "Escape Bou for 500 m"],
    "runner_1000": ["Dhaka Sprinter", "Run 1000 m in Escape From Bou"],
    "runner_3000": ["Marathon Jamai", "Run 3000 m in Escape From Bou"],
    "flappy_reach": ["Love Flight", "Reach Bou in Flappy Jamai"],
    "hit_master": ["Whack Master", "Score 40 in Hit-a-Jamai"],
    "cha_master": ["Cha Champion", "Score 30 in Cha Catcher"],
    "kombat_win": ["Kombat Champion", "Win a Couple Kombat match"],
    "kombat_5": ["Undisputed", "Win 5 Couple Kombat matches"],
    "online_win": ["Room Boss", "Win a 2-phone room match"],
    "rich": ["Taka Raja", "Hold 5000 Taka at once"],
    "wardrobe": ["Fashion Couple", "Buy a new outfit"],
    "quiet": ["Peace Treaty", "Share a quiet moment in the apartment"],
}

const DAILY_TASKS := {
    "excuse40": "Score 40+ in Excuse Me, Jamai!",
    "run800": "Run 800 m in Escape From Bou",
    "kombat": "Win a Couple Kombat match",
    "survive": "Score 25+ in any Excuse Me, Jamai! chapter",
    "flappy": "Reach Bou in Flappy Jamai",
    "hit25": "Score 25+ in Hit-a-Jamai",
    "cha20": "Score 20+ in Cha Catcher",
}

# [question, excuse, defend, sorry, funny]
const QUESTIONS := [
    ["Wet towel on the bed AGAIN?", "The fan blew it there!", "It was drying, I swear", "Sorry, hanging it now", "The bed was thirsty"],
    ["Why didn't you pick up my call?", "Phone went silent by itself", "I was in a meeting!", "Sorry, I'll always pick up", "Dhaka network is shy"],
    ["Who finished the last mishti?", "It was the cat!", "I saved it from expiring", "Sorry, I'll buy two boxes", "The mishti called my name"],
    ["Where were you till 11 pm?", "Traffic jam at Farmgate", "Office work, check my email", "Sorry, home by 8 from now", "I was stuck in a CNG's dream"],
    ["You forgot our anniversary?!", "I was planning a surprise!", "It's tomorrow... right?", "Sorry, dinner is on me", "Every day is our anniversary"],
    ["Why is my charger in your bag?", "It jumped in by itself", "Mine broke, I borrowed it", "Sorry, returning it now", "It wanted to see Motijheel"],
    ["Cricket during the dawat?!", "Bangladesh was batting!", "Only checking the score", "Sorry, TV off right now", "The team needed my support"],
    ["Who left the gas stove on?", "Load-shedding magic", "I turned it off... almost", "Sorry, never again", "I was making invisible cha"],
    ["Why did you buy rotten fish?", "The shopkeeper hypnotised me", "It looked fresh in that light!", "Sorry, going back to bazaar", "It's an antique fish"],
    ["Where is the TV remote?", "The sofa ate it", "I put it somewhere SAFE", "Sorry, finding it now", "Remote is working from home"],
    ["Why are your socks in the kitchen?", "They were hungry", "Kitchen is warmer", "Sorry, laundry basket now", "They went on a trip"],
    ["Did you eat fuchka without me?", "Only one plate, I promise", "I was testing it for you", "Sorry, fuchka date tomorrow", "The fuchka chose me"],
    ["Why is the AC on 16 degrees?", "Room felt like June in Old Dhaka", "I'll pay the bill!", "Sorry, 24 from now on", "I'm training to be a penguin"],
    ["Forgot the bazaar list AGAIN?", "The list ran away", "I remembered 3 items!", "Sorry, going again now", "I memorised it in my heart"],
    ["Who used my face cream?", "The mirror did it", "My skin was crying", "Sorry, I'll buy you a new one", "I wanted to glow like you"],
    ["Why is my phone on 2 percent?", "It was playing Ludo alone", "I charged it... emotionally", "Sorry, power bank is yours", "Battery went on hartal"],
    ["You said 10 minutes. It's been 2 HOURS!", "Dhaka minutes are longer", "Google Maps lied to me!", "Sorry, I'll set an alarm", "Time is just a feeling"],
    ["Why did your friend call at midnight?", "Wrong number, obviously", "He needed cricket advice", "Sorry, phone off at night", "He misses my voice"],
]

const BOU_GOOD := ["Hmm... thik ache.", "Okay, ebar maaf.", "Hahaha, pagol!", "Accha, cha banao.", "Fine. Just this once."]
const BOU_BAD := ["Ki?! Abar mittha?", "Juta chinish?!", "Ajke tor khobor ache!", "Eta ki excuse holo?!", "Don't angry me!"]
const JAMAI_LINES := ["Ami nirdosh!", "Sorry sorry sorry!", "Cha khabe? Ami banai!", "It was the traffic!", "Ektu shuno na...", "Ami kichu korini!"]

const C_GOLD := Color("#ffd23f")
const C_PINK := Color("#ff4d6d")
const C_PANEL := Color(0.09, 0.04, 0.13, 0.9)

var data := {}
var main_node = null
var music_player: AudioStreamPlayer
var sfx_players := []
var sfx_idx := 0
var current_music := ""
var overlay: CanvasLayer
var toast_layer: Control
var hud_labels := []
var tex_cache := {}
var session_flags := {}


func _ready() -> void:
    randomize()
    process_mode = Node.PROCESS_MODE_ALWAYS
    load_save()
    music_player = AudioStreamPlayer.new()
    music_player.volume_db = -8.0
    add_child(music_player)
    music_player.finished.connect(_on_music_finished)
    for i in range(8):
        var p := AudioStreamPlayer.new()
        add_child(p)
        sfx_players.append(p)
    overlay = CanvasLayer.new()
    overlay.layer = 20
    add_child(overlay)
    toast_layer = Control.new()
    toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(toast_layer)
    check_daily()


# ================================================================ SAVE DATA
func default_data() -> Dictionary:
    return {
        "name": "Jamai No.1",
        "taka": 600, "stars": 0, "hearts": 5,
        "rag": 30, "suspicion": 20,
        "bou_outfit": 0, "jamai_outfit": 0,
        "owned_bou": [0], "owned_jamai": [0],
        "music": true, "sfx": true, "vibe": true,
        "best": {}, "story": 1, "ach": [],
        "daily_date": "", "daily_task": "excuse40", "daily_done": false,
        "chest_date": "", "plant_date": "",
        "kombat_wins": 0,
    }


func load_save() -> void:
    data = default_data()
    if FileAccess.file_exists(SAVE_PATH):
        var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
        if f:
            var parsed = JSON.parse_string(f.get_as_text())
            f.close()
            if parsed is Dictionary:
                for k in parsed.keys():
                    data[k] = parsed[k]
    for k in ["taka", "stars", "hearts", "rag", "suspicion", "bou_outfit", "jamai_outfit", "story", "kombat_wins"]:
        data[k] = int(data[k])
    data["bou_outfit"] = clampi(int(data["bou_outfit"]), 0, 4)
    data["jamai_outfit"] = clampi(int(data["jamai_outfit"]), 0, 4)
    data["owned_bou"] = _int_array(data["owned_bou"])
    data["owned_jamai"] = _int_array(data["owned_jamai"])
    if not (data["best"] is Dictionary):
        data["best"] = {}
    if not (data["ach"] is Array):
        data["ach"] = []


func _int_array(a) -> Array:
    var out := []
    if a is Array:
        for v in a:
            out.append(int(v))
    if not out.has(0):
        out.append(0)
    return out


func save() -> void:
    var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))
        f.close()


func reset_progress() -> void:
    data = default_data()
    save()
    check_daily()
    currency_changed.emit()
    _refresh_hud()


func get_best(key: String) -> int:
    return int(data["best"].get(key, 0))


func set_best(key: String, value: int) -> bool:
    if value > get_best(key):
        data["best"][key] = value
        save()
        return true
    return false


# ================================================================ REWARDS
func add_rewards(taka: int, stars: int = 0, hearts: int = 0) -> void:
    data["taka"] = maxi(0, int(data["taka"]) + taka)
    data["stars"] = maxi(0, int(data["stars"]) + stars)
    data["hearts"] = maxi(0, int(data["hearts"]) + hearts)
    if int(data["taka"]) >= 5000:
        unlock("rich")
    save()
    currency_changed.emit()
    _refresh_hud()


func spend(taka: int) -> bool:
    if int(data["taka"]) < taka:
        return false
    data["taka"] = int(data["taka"]) - taka
    save()
    currency_changed.emit()
    _refresh_hud()
    return true


func change_mood(rag_delta: int, sus_delta: int) -> void:
    data["rag"] = clampi(int(data["rag"]) + rag_delta, 0, 100)
    data["suspicion"] = clampi(int(data["suspicion"]) + sus_delta, 0, 100)
    save()


func unlock(id: String) -> void:
    if not ACHIEVEMENTS.has(id):
        return
    if data["ach"].has(id):
        return
    data["ach"].append(id)
    save()
    toast("ACHIEVEMENT: " + str(ACHIEVEMENTS[id][0]), C_GOLD)
    sfx("win")


func check_daily() -> void:
    var today := Time.get_date_string_from_system()
    if str(data["daily_date"]) != today:
        data["daily_date"] = today
        var keys := DAILY_TASKS.keys()
        data["daily_task"] = keys[absi(today.hash()) % keys.size()]
        data["daily_done"] = false
        save()


func chest_ready() -> bool:
    return str(data["chest_date"]) != Time.get_date_string_from_system()


func open_chest() -> Array:
    data["chest_date"] = Time.get_date_string_from_system()
    var taka := randi_range(150, 300)
    var stars := randi_range(1, 3)
    var hearts := randi_range(1, 2)
    add_rewards(taka, stars, hearts)
    return [taka, stars, hearts]


func report(event: String, value: int = 1) -> void:
    check_daily()
    if bool(data["daily_done"]):
        return
    var task := str(data["daily_task"])
    var done := false
    match task:
        "excuse40":
            done = event == "excuse" and value >= 40
        "run800":
            done = event == "run" and value >= 800
        "kombat":
            done = event == "kombat_win"
        "survive":
            done = event == "excuse" and value >= 25
        "flappy":
            done = event == "flappy_reach"
        "hit25":
            done = event == "hit" and value >= 25
        "cha20":
            done = event == "cha" and value >= 20
    if done:
        data["daily_done"] = true
        add_rewards(250, 2, 1)
        toast("DAILY CHAOS COMPLETE!  +250 Taka", Color("#7dff8a"))


# ================================================================ NAVIGATION
func goto(screen: String) -> void:
    if main_node:
        main_node.goto(screen)


func _on_back_pressed(from: Node) -> void:
    var n: Node = from
    while n != null and not n.has_method("on_back"):
        n = n.get_parent()
    if n != null and bool(n.call("on_back")):
        return
    goto("home")


# ================================================================ AUDIO
func music(name: String) -> void:
    if current_music == name and music_player.playing:
        return
    current_music = name
    music_player.stop()
    if not bool(data["music"]) or name == "":
        return
    var path := "res://assets/audio/music_%s.wav" % name
    if ResourceLoader.exists(path):
        music_player.stream = load(path)
        music_player.play()


func _on_music_finished() -> void:
    if bool(data["music"]) and current_music != "":
        music_player.play()


func refresh_music() -> void:
    var m := current_music
    current_music = ""
    if bool(data["music"]):
        music(m)
    else:
        music_player.stop()
        current_music = m


func sfx(name: String, pitch: float = 1.0) -> void:
    if not bool(data["sfx"]):
        return
    var path := "res://assets/audio/sfx_%s.wav" % name
    if not ResourceLoader.exists(path):
        return
    var p: AudioStreamPlayer = sfx_players[sfx_idx]
    sfx_idx = (sfx_idx + 1) % sfx_players.size()
    p.stream = load(path)
    p.pitch_scale = pitch * randf_range(0.95, 1.05)
    p.play()


func vibrate(ms: int = 30) -> void:
    if bool(data["vibe"]):
        Input.vibrate_handheld(ms)


# ================================================================ ART
func tex(name: String) -> Texture2D:
    if tex_cache.has(name):
        return tex_cache[name]
    var t: Texture2D = null
    for ext in [".png", ".jpg"]:
        var p: String = "res://assets/" + name + str(ext)
        if ResourceLoader.exists(p):
            t = load(p)
            break
    tex_cache[name] = t
    return t


func cover_rect(tex_size: Vector2, area: Vector2, focus: Vector2 = Vector2(0.5, 0.5)) -> Rect2:
    var sc: float = maxf(area.x / tex_size.x, area.y / tex_size.y)
    var sz := tex_size * sc
    return Rect2((area - sz) * focus, sz)


func bg_point(bg_name: String, area: Vector2, uv: Vector2, focus: Vector2 = Vector2(0.5, 0.5)) -> Vector2:
    var t := tex(bg_name)
    var ts := Vector2(1600, 1067)
    if t:
        ts = t.get_size()
    var r := cover_rect(ts, area, focus)
    return r.position + uv * r.size


func add_bg(parent: Node, name: String, area: Vector2, dim: float = 0.0, focus: Vector2 = Vector2(0.5, 0.5)) -> TextureRect:
    var r := TextureRect.new()
    r.texture = tex(name)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_SCALE
    var ts := Vector2(1600, 1067)
    if r.texture:
        ts = r.texture.get_size()
    var rect := cover_rect(ts, area, focus)
    r.position = rect.position
    r.size = rect.size
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(r)
    if dim > 0.0:
        var c := ColorRect.new()
        c.color = Color(0.05, 0.02, 0.08, dim)
        c.size = area
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        parent.add_child(c)
    return r


func outfit_index(who: String) -> int:
    return int(data[who + "_outfit"])


func outfit_name(who: String, i: int) -> String:
    var list: Array = OUTFITS[who]
    return str(list[clampi(i, 0, list.size() - 1)]["name"])


func char_tex(who: String, outfit: int, pose: String) -> Texture2D:
    var t := tex("%s_o%d_%s" % [who, outfit + 1, pose])
    if t == null:
        t = tex("%s_o%d_idle" % [who, outfit + 1])
    if t == null:
        t = tex("%s_o1_idle" % who)
    return t


# Character = Node2D holder (feet at its position) with a Sprite2D child "S".
# All art faces RIGHT. Use set_flip(holder, true) to face left.
func make_char(who: String, pose: String, height: float, outfit: int = -1) -> Node2D:
    var holder := Node2D.new()
    holder.set_meta("who", who)
    holder.set_meta("h", height)
    holder.set_meta("outfit", outfit_index(who) if outfit < 0 else outfit)
    holder.set_meta("tok", 0)
    var s := Sprite2D.new()
    s.name = "S"
    holder.add_child(s)
    set_pose(holder, pose)
    return holder


func set_pose(holder: Node2D, pose: String) -> void:
    if not is_instance_valid(holder):
        return
    var s: Sprite2D = holder.get_node("S")
    var who: String = holder.get_meta("who")
    var o: int = holder.get_meta("outfit")
    var t := char_tex(who, o, pose)
    var base := char_tex(who, o, "idle")
    if t == null or base == null:
        return
    s.texture = t
    var sc: float = float(holder.get_meta("h")) / float(base.get_height())
    s.scale = Vector2(sc, sc)
    s.offset = Vector2(0, -t.get_height() * 0.5)
    holder.set_meta("pose", pose)


func set_outfit(holder: Node2D, outfit: int) -> void:
    if not is_instance_valid(holder):
        return
    holder.set_meta("outfit", outfit)
    var pose: String = str(holder.get_meta("pose", "idle"))
    set_pose(holder, pose)


func pose_then(holder: Node2D, pose: String, dur: float, back: String = "idle") -> void:
    if not is_instance_valid(holder):
        return
    set_pose(holder, pose)
    var token: int = int(holder.get_meta("tok", 0)) + 1
    holder.set_meta("tok", token)
    var tw := holder.create_tween()
    tw.tween_interval(dur)
    tw.tween_callback(_pose_back.bind(holder, token, back))


func _pose_back(holder: Node2D, token: int, back: String) -> void:
    if is_instance_valid(holder) and int(holder.get_meta("tok", 0)) == token:
        set_pose(holder, back)


func set_flip(holder: Node2D, flip: bool) -> void:
    var s: Sprite2D = holder.get_node("S")
    s.flip_h = flip


func char_center(holder: Node2D) -> Vector2:
    return holder.position + Vector2(0, -float(holder.get_meta("h")) * 0.5 * holder.scale.y)


func char_head(holder: Node2D) -> Vector2:
    return holder.position + Vector2(0, -float(holder.get_meta("h")) * 0.95 * holder.scale.y)


func idle_bob(holder: Node2D, amount: float = 0.02, speed: float = 0.9) -> void:
    var tw := holder.create_tween().set_loops()
    tw.tween_property(holder, "scale", Vector2(1.0 + amount * 0.4, 1.0 - amount), speed).set_trans(Tween.TRANS_SINE)
    tw.tween_property(holder, "scale", Vector2(1.0, 1.0), speed).set_trans(Tween.TRANS_SINE)


# ================================================================ UI KIT
func label(text: String, fsize: int = 26, color: Color = Color.WHITE, outline: int = 8) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", fsize)
    l.add_theme_color_override("font_color", color)
    if outline > 0:
        l.add_theme_constant_override("outline_size", outline)
        l.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.09))
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l


func clabel(parent: Node, text: String, rect: Rect2, fsize: int = 26, color: Color = Color.WHITE, outline: int = 8) -> Label:
    var l := label(text, fsize, color, outline)
    l.position = rect.position
    l.size = rect.size
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(l)
    return l


func llabel(parent: Node, text: String, rect: Rect2, fsize: int = 22, color: Color = Color.WHITE, outline: int = 6) -> Label:
    var l := clabel(parent, text, rect, fsize, color, outline)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    return l


func style(color: Color, radius: int = 20, border: int = 0, border_color: Color = Color.WHITE) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = color
    sb.set_corner_radius_all(radius)
    if border > 0:
        sb.set_border_width_all(border)
        sb.border_color = border_color
    sb.anti_aliasing = true
    return sb


func button(text: String, color: Color, sz: Vector2, fsize: int = 24) -> Button:
    var b := Button.new()
    b.text = text
    b.size = sz
    b.custom_minimum_size = sz
    b.pivot_offset = sz * 0.5
    var normal := style(color, 20, 2, color.lightened(0.35))
    normal.border_width_bottom = 6
    normal.border_color = color.darkened(0.45)
    normal.shadow_color = Color(0, 0, 0, 0.35)
    normal.shadow_size = 6
    normal.shadow_offset = Vector2(0, 3)
    var hover: StyleBoxFlat = normal.duplicate()
    hover.bg_color = color.lightened(0.08)
    var pressed := style(color.darkened(0.12), 20)
    pressed.border_width_top = 4
    pressed.border_color = color.darkened(0.45)
    var dis := style(Color(0.32, 0.3, 0.36, 0.92), 20)
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("disabled", dis)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_font_size_override("font_size", fsize)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
    b.add_theme_color_override("font_disabled_color", Color(0.78, 0.78, 0.8))
    b.add_theme_constant_override("outline_size", 6)
    b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
    b.button_down.connect(_on_btn_down.bind(b))
    b.button_up.connect(_on_btn_up.bind(b))
    return b


func icon_button(icon: String, sz: Vector2, caption: String = "") -> Button:
    var b := Button.new()
    b.size = sz
    b.custom_minimum_size = sz
    b.pivot_offset = sz * 0.5
    for st in ["normal", "hover", "pressed", "disabled", "focus"]:
        b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
    var ih := sz.y
    if caption != "":
        ih = sz.y - 22.0
    b.add_child(icon_rect(icon, Rect2(0, 0, sz.x, ih)))
    if caption != "":
        clabel(b, caption, Rect2(-14, ih - 2, sz.x + 28, 24), 15, Color.WHITE, 5)
    b.button_down.connect(_on_btn_down.bind(b))
    b.button_up.connect(_on_btn_up.bind(b))
    return b


func _on_btn_down(b: Control) -> void:
    sfx("click")
    if is_instance_valid(b):
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2(0.93, 0.93), 0.06)


func _on_btn_up(b: Control) -> void:
    if is_instance_valid(b):
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func icon_rect(name: String, rect: Rect2) -> TextureRect:
    var r := TextureRect.new()
    r.texture = tex(name)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    r.position = rect.position
    r.size = rect.size
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return r


# Menu card: art on the left, title + subtitle on the right.
func tile(title: String, sub: String, icon: String, color: Color, sz: Vector2) -> Button:
    var b := button("", color, sz, 22)
    var isz: float = minf(sz.y - 18.0, sz.x * 0.38)
    b.add_child(icon_rect(icon, Rect2(8, (sz.y - isz) * 0.5, isz, isz)))
    var t := label(title, 25, Color.WHITE, 8)
    t.position = Vector2(isz + 16, 6)
    t.size = Vector2(sz.x - isz - 24, sz.y * 0.52)
    t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    b.add_child(t)
    var s := label(sub, 16, Color(1, 0.94, 0.84), 4)
    s.position = Vector2(isz + 16, sz.y * 0.56)
    s.size = Vector2(sz.x - isz - 24, sz.y * 0.42)
    s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    s.vertical_alignment = VERTICAL_ALIGNMENT_TOP
    b.add_child(s)
    return b


func panel(rect: Rect2, color: Color = C_PANEL, radius: int = 24) -> Panel:
    var p := Panel.new()
    p.position = rect.position
    p.size = rect.size
    var sb := style(color, radius, 3, Color(1, 0.8, 0.35, 0.75))
    sb.shadow_color = Color(0, 0, 0, 0.35)
    sb.shadow_size = 10
    p.add_theme_stylebox_override("panel", sb)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return p


func bar(parent: Node, rect: Rect2, fill: Color, value: float = 0.0) -> ProgressBar:
    var pb := ProgressBar.new()
    pb.position = rect.position
    pb.size = rect.size
    pb.min_value = 0
    pb.max_value = 100
    pb.value = value
    pb.show_percentage = false
    var r := int(rect.size.y * 0.5)
    pb.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.55), r, 2, Color(1, 1, 1, 0.55)))
    pb.add_theme_stylebox_override("fill", style(fill, r))
    pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(pb)
    return pb


# Top bar: back button, title, live currency chips (height 70).
func top_bar(parent: Control, title: String, area: Vector2, back: bool = true) -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.07, 0.03, 0.11, 0.78)
    bg.size = Vector2(area.x, 70)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bg)
    var x := 20.0
    if back:
        var b := icon_button("ui_back", Vector2(58, 58))
        b.position = Vector2(14, 6)
        b.pressed.connect(_on_back_pressed.bind(parent))
        parent.add_child(b)
        x = 86.0
    if title != "":
        var t := label(title, 30, C_GOLD, 8)
        t.position = Vector2(x, 6)
        t.size = Vector2(area.x - x - 420, 58)
        t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        t.clip_text = true
        parent.add_child(t)
    currency_chips(parent, Vector2(area.x - 400, 10))


func currency_chips(parent: Control, pos: Vector2) -> void:
    var items := [["ui_coin", "taka"], ["ui_star", "stars"], ["ui_heart", "hearts"]]
    var cx := pos.x
    for it in items:
        var chip := Panel.new()
        chip.position = Vector2(cx, pos.y + 4)
        chip.size = Vector2(122, 44)
        chip.add_theme_stylebox_override("panel", style(Color(0, 0, 0, 0.5), 22, 2, Color(1, 0.85, 0.4, 0.6)))
        chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        parent.add_child(chip)
        chip.add_child(icon_rect(str(it[0]), Rect2(-6, -6, 54, 54)))
        var l := label(str(int(data[it[1]])), 21, Color.WHITE, 6)
        l.position = Vector2(48, 0)
        l.size = Vector2(70, 44)
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        l.set_meta("key", it[1])
        chip.add_child(l)
        hud_labels.append(l)
        cx += 132.0


func _refresh_hud() -> void:
    var keep := []
    for l in hud_labels:
        if is_instance_valid(l):
            l.text = str(int(data[l.get_meta("key")]))
            keep.append(l)
    hud_labels = keep


func toast(text: String, color: Color = Color.WHITE) -> void:
    var area := toast_layer.get_viewport_rect().size
    var w: float = minf(720.0, area.x - 80.0)
    var p := panel(Rect2((area.x - w) * 0.5, 84, w, 58), Color(0.1, 0.04, 0.14, 0.95), 22)
    toast_layer.add_child(p)
    clabel(p, text, Rect2(10, 0, w - 20, 58), 22, color, 6)
    p.modulate.a = 0.0
    var tw := p.create_tween()
    tw.tween_property(p, "modulate:a", 1.0, 0.2)
    tw.tween_interval(2.0)
    tw.tween_property(p, "modulate:a", 0.0, 0.4)
    tw.tween_callback(p.queue_free)


func float_text(parent: Node, text: String, pos: Vector2, color: Color = Color.WHITE, fsize: int = 38) -> void:
    var l := label(text, fsize, color, 10)
    l.size = Vector2(460, 70)
    l.position = pos - Vector2(230, 35)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.pivot_offset = Vector2(230, 35)
    l.scale = Vector2(0.4, 0.4)
    parent.add_child(l)
    var tw := l.create_tween()
    tw.tween_property(l, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(l, "scale", Vector2.ONE, 0.1)
    tw.parallel().tween_property(l, "position:y", l.position.y - 80, 0.8)
    tw.tween_property(l, "modulate:a", 0.0, 0.3)
    tw.tween_callback(l.queue_free)


func bubble(parent: Node, text: String, pos: Vector2, color: Color = Color.WHITE, dur: float = 1.8, width: float = 300.0) -> Control:
    var area := parent.get_viewport().get_visible_rect().size
    var p := PanelContainer.new()
    var sb := style(color, 22, 3, Color(0.25, 0.1, 0.2))
    sb.content_margin_left = 16
    sb.content_margin_right = 16
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    sb.shadow_color = Color(0, 0, 0, 0.3)
    sb.shadow_size = 6
    p.add_theme_stylebox_override("panel", sb)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var l := label(text, 22, Color(0.16, 0.05, 0.12), 0)
    l.custom_minimum_size = Vector2(width, 0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    p.add_child(l)
    var x := clampf(pos.x - width * 0.5 - 16, 8, area.x - width - 40)
    var y := clampf(pos.y, 74, area.y - 90)
    p.position = Vector2(x, y)
    p.pivot_offset = Vector2(width * 0.5, 30)
    p.scale = Vector2(0.3, 0.3)
    parent.add_child(p)
    var tw := p.create_tween()
    tw.tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if dur > 0:
        tw.tween_interval(dur)
        tw.tween_property(p, "modulate:a", 0.0, 0.3)
        tw.tween_callback(p.queue_free)
    return p


func burst(parent: Node, pos: Vector2, color: Color = Color.WHITE, amount: int = 14, icon: String = "ui_star") -> void:
    var p := CPUParticles2D.new()
    p.position = pos
    p.amount = amount
    p.lifetime = 0.8
    p.one_shot = true
    p.explosiveness = 0.95
    p.direction = Vector2(0, -1)
    p.spread = 180.0
    p.gravity = Vector2(0, 700)
    p.initial_velocity_min = 220.0
    p.initial_velocity_max = 480.0
    p.angular_velocity_min = -360.0
    p.angular_velocity_max = 360.0
    p.color = color
    if icon != "":
        p.texture = tex(icon)
        p.scale_amount_min = 0.1
        p.scale_amount_max = 0.2
    else:
        p.scale_amount_min = 6.0
        p.scale_amount_max = 12.0
    parent.add_child(p)
    p.emitting = true
    var tw := p.create_tween()
    tw.tween_interval(1.3)
    tw.tween_callback(p.queue_free)


func shake(node, strength: float = 14.0, dur: float = 0.3) -> void:
    if not is_instance_valid(node):
        return
    var base: Vector2 = node.position
    if node.has_meta("shake_base"):
        base = node.get_meta("shake_base")
    else:
        node.set_meta("shake_base", base)
    var tw = node.create_tween()
    var steps := 6
    for i in range(steps):
        var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * (1.0 - float(i) / steps)
        tw.tween_property(node, "position", base + off, dur / steps)
    tw.tween_property(node, "position", base, 0.04)


func throw_prop(parent: Node, icon: String, from: Vector2, to: Vector2, dur: float = 0.25, size: float = 110.0, spin: float = 1.5) -> void:
    var s := Sprite2D.new()
    s.texture = tex(icon)
    if s.texture == null:
        return
    var sc := size / float(maxi(s.texture.get_width(), s.texture.get_height()))
    s.scale = Vector2(sc, sc)
    s.position = from
    parent.add_child(s)
    var tw := s.create_tween()
    tw.set_parallel(true)
    tw.tween_property(s, "position", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.tween_property(s, "rotation", TAU * spin, dur)
    tw.set_parallel(false)
    tw.tween_property(s, "modulate:a", 0.0, 0.1)
    tw.tween_callback(s.queue_free)


# Full-screen modal with a centred panel. Returns the dim layer (free it to close).
func modal(parent: Control, area: Vector2, height: float, title: String, width: float = 760.0) -> Control:
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.62)
    dim.size = area
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    parent.add_child(dim)
    var w: float = minf(width, area.x - 60.0)
    var h: float = minf(height, area.y - 30.0)
    var p := panel(Rect2((area.x - w) * 0.5, (area.y - h) * 0.5, w, h))
    p.name = "Panel"
    dim.add_child(p)
    clabel(p, title, Rect2(70, 8, w - 140, 58), 34, C_GOLD)
    var close := icon_button("ui_back", Vector2(54, 54))
    close.position = Vector2(w - 66, 8)
    close.pressed.connect(dim.queue_free)
    p.add_child(close)
    p.pivot_offset = p.size * 0.5
    p.scale = Vector2(0.75, 0.75)
    var tw := p.create_tween()
    tw.tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    return dim


func result_panel(parent: Control, area: Vector2, title: String, lines: Array, retry: Callable, win: bool = true) -> Control:
    sfx("win" if win else "lose")
    var h := 240.0 + lines.size() * 42.0
    var dim := modal(parent, area, h, title, 700.0)
    var p: Panel = dim.get_node("Panel")
    var w := p.size.x
    var y := 72.0
    for ln in lines:
        clabel(p, str(ln), Rect2(20, y, w - 40, 40), 24, Color.WHITE, 6)
        y += 42.0
    var bw := (w - 60.0) / 2.0
    if retry.is_valid():
        var r := button("PLAY AGAIN", Color("#27ae60"), Vector2(bw, 74), 26)
        r.position = Vector2(20, p.size.y - 96)
        r.pressed.connect(dim.queue_free)
        r.pressed.connect(retry)
        p.add_child(r)
    var hm := button("HOME", Color("#8e44ad"), Vector2(bw, 74), 26)
    hm.position = Vector2(40 + bw, p.size.y - 96)
    hm.pressed.connect(goto.bind("home"))
    p.add_child(hm)
    if win:
        burst(dim, Vector2(area.x * 0.5, p.position.y + 30), Color(1, 1, 1), 24)
    return dim


func open_daily(parent: Control, area: Vector2) -> void:
    check_daily()
    var dim := modal(parent, area, 470, "DAILY CHAOS", 720.0)
    var p: Panel = dim.get_node("Panel")
    var w := p.size.x
    p.add_child(icon_rect("ui_chest", Rect2(24, 80, 200, 200)))
    var task := str(data["daily_task"])
    llabel(p, "Today's challenge:", Rect2(240, 80, w - 260, 36), 22, C_GOLD)
    llabel(p, str(DAILY_TASKS.get(task, "")), Rect2(240, 118, w - 260, 80), 27)
    llabel(p, "DONE!  +250 Taka" if bool(data["daily_done"]) else "Reward: 250 Taka + 2 stars", Rect2(240, 200, w - 260, 40), 22, Color("#7dff8a"))
    var cb := button("OPEN DAILY CHEST" if chest_ready() else "CHEST OPENED - BACK TOMORROW", Color("#e67e22"), Vector2(w - 80, 84), 24)
    cb.position = Vector2(40, 300)
    cb.disabled = not chest_ready()
    cb.pressed.connect(_on_open_chest.bind(cb, dim))
    p.add_child(cb)
    clabel(p, "Achievements: %d / %d" % [data["ach"].size(), ACHIEVEMENTS.size()], Rect2(20, 400, w - 40, 40), 21, Color(0.9, 0.9, 0.95))


func _on_open_chest(cb: Button, dim: Control) -> void:
    if not chest_ready():
        return
    var r := open_chest()
    cb.disabled = true
    cb.text = "+%d Taka    +%d stars    +%d hearts" % [r[0], r[1], r[2]]
    sfx("coin")
    burst(dim, cb.global_position + cb.size * 0.5, Color(1, 0.9, 0.4), 22, "ui_coin")


func open_achievements(parent: Control, area: Vector2) -> void:
    var dim := modal(parent, area, area.y - 40, "ACHIEVEMENTS", 1060.0)
    var p: Panel = dim.get_node("Panel")
    var w := p.size.x
    var keys := ACHIEVEMENTS.keys()
    var col_w := (w - 60) / 2.0
    for i in range(keys.size()):
        var id: String = keys[i]
        var got: bool = data["ach"].has(id)
        var col := C_GOLD if got else Color(0.62, 0.62, 0.68)
        var x := 20.0 + (i % 2) * (col_w + 20)
        var y := 68.0 + int(i / 2) * 72.0
        p.add_child(icon_rect("ui_trophy" if got else "ui_star", Rect2(x, y + 6, 50, 50)))
        var a: Array = ACHIEVEMENTS[id]
        llabel(p, str(a[0]), Rect2(x + 58, y, col_w - 60, 30), 21, col, 5)
        llabel(p, str(a[1]), Rect2(x + 58, y + 30, col_w - 60, 32), 16, Color(0.9, 0.9, 0.92) if got else Color(0.6, 0.6, 0.65), 3)


func mood_text() -> String:
    var r := int(data["rag"])
    if r < 25:
        return "Bou is in LOVE"
    if r < 45:
        return "Bou is happy"
    if r < 70:
        return "Bou is suspicious..."
    return "Bou is FURIOUS!"
