extends Node
# Global game system (autoload "Game"): save data, rewards, audio, art, UI helpers.

signal currency_changed

const SAVE_PATH := "user://dam_save.json"

const BOU_OUTFITS := [
    {"name": "Classic Pink", "shift": 0.0, "price": 0},
    {"name": "Royal Purple", "shift": -0.13, "price": 300},
    {"name": "Lal Benarosi", "shift": 0.08, "price": 500},
    {"name": "Mango Yellow", "shift": 0.2, "price": 800},
    {"name": "Teal Jamdani", "shift": 0.55, "price": 1200},
]
const JAMAI_OUTFITS := [
    {"name": "Sky Blue", "shift": 0.0, "price": 0},
    {"name": "Fresh Green", "shift": -0.25, "price": 300},
    {"name": "Purple Punjabi", "shift": 0.15, "price": 500},
    {"name": "Rose Pink", "shift": 0.38, "price": 800},
    {"name": "Khaki Classic", "shift": 0.5, "price": 1200},
]

const ACHIEVEMENTS := {
    "first_bonk": ["First Bonk", "Land your first hit in Bou Edition"],
    "combo_20": ["Combo Queen", "Reach a 20 combo in Bou Edition"],
    "story_done": ["Story Complete", "Clear all 5 Bou Edition chapters"],
    "survivor": ["Survivor", "Survive a Jamai Edition interrogation"],
    "runner_1000": ["Dhaka Sprinter", "Run 1000 m in Escape From Bou"],
    "runner_3000": ["Marathon Jamai", "Run 3000 m in Escape From Bou"],
    "excuse_15": ["Excuse Artist", "Get a 15 streak in Excuse Me, Jamai!"],
    "coop_all": ["Team Dhaka", "Clear all 3 Couple Chaos challenges"],
    "arcade_master": ["Arcade Master", "Set a best score in all 4 arcade games"],
    "kombat_win": ["Kombat Champion", "Win a Couple Kombat match"],
    "kombat_5": ["Undisputed", "Win 5 Couple Kombat matches"],
    "rich": ["Taka Raja", "Hold 5000 Taka at once"],
    "wardrobe": ["Fashion Couple", "Buy a new outfit"],
    "quiet": ["Peace Treaty", "Share a quiet moment in the apartment"],
}

const DAILY_TASKS := {
    "bou40": "Score 40+ in Bou Edition",
    "run800": "Run 800 m in Escape From Bou",
    "kombat": "Win a Couple Kombat match",
    "survive": "Survive Jamai Edition",
    "excuse10": "Reach a 10 streak in Excuse Me, Jamai!",
    "coop": "Clear any Couple Chaos challenge",
    "arcade": "Score 20+ in any Arcade game",
}

# Shared question bank: [question, excuse, defend, sorry, funny]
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
]

const BOU_GOOD := ["Hmm... thik ache.", "Okay, ebar maaf.", "Hahaha, pagol!", "Accha, cha banao.", "Fine. Just this once."]
const BOU_BAD := ["Ki?! Abar mittha?", "Juta chinish?!", "Ajke tor khobor ache!", "Eta ki excuse holo?!", "Don't angry me!"]
const JAMAI_LINES := ["Ami nirdosh!", "Sorry sorry sorry!", "Cha khabe? Ami banai!", "It was the traffic!", "Ektu shuno na...", "Ami kichu korini!"]

var data := {}
var main_node = null
var music_player: AudioStreamPlayer
var sfx_players := []
var sfx_idx := 0
var current_music := ""
var overlay: CanvasLayer
var toast_layer: Control
var outfit_shader: Shader
var hud_labels := []
var tex_cache := {}
var session_flags := {}


func _ready() -> void:
    randomize()
    process_mode = Node.PROCESS_MODE_ALWAYS
    load_save()
    outfit_shader = load("res://shaders/outfit.gdshader")
    music_player = AudioStreamPlayer.new()
    music_player.volume_db = -7.0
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


# ---------------------------------------------------------------- save data
func default_data() -> Dictionary:
    return {
        "name": "Jamai No.1",
        "taka": 500, "stars": 0, "hearts": 5,
        "rag": 30, "suspicion": 20,
        "bou_outfit": 0, "jamai_outfit": 0,
        "owned_bou": [0], "owned_jamai": [0],
        "music": true, "sfx": true, "vibe": true,
        "best": {}, "story": 1, "ach": [],
        "daily_date": "", "daily_task": "bou40", "daily_done": false,
        "chest_date": "", "plant_date": "",
        "kombat_wins": 0, "coop_clear": [],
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
    data["owned_bou"] = _int_array(data["owned_bou"])
    data["owned_jamai"] = _int_array(data["owned_jamai"])
    if not (data["best"] is Dictionary):
        data["best"] = {}
    if not (data["ach"] is Array):
        data["ach"] = []
    if not (data["coop_clear"] is Array):
        data["coop_clear"] = []


func _int_array(a) -> Array:
    var out := []
    if a is Array:
        for v in a:
            out.append(int(v))
    if out.is_empty():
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


func get_best(key: String) -> int:
    return int(data["best"].get(key, 0))


func set_best(key: String, value: int) -> bool:
    if value > get_best(key):
        data["best"][key] = value
        save()
        return true
    return false


# ---------------------------------------------------------------- rewards
func add_rewards(taka: int, stars: int = 0, hearts: int = 0) -> void:
    data["taka"] = max(0, int(data["taka"]) + taka)
    data["stars"] = max(0, int(data["stars"]) + stars)
    data["hearts"] = max(0, int(data["hearts"]) + hearts)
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
    toast("ACHIEVEMENT: " + ACHIEVEMENTS[id][0], Color("#ffd23f"))
    sfx("win")


func check_daily() -> void:
    var today := Time.get_date_string_from_system()
    if str(data["daily_date"]) != today:
        data["daily_date"] = today
        var keys := DAILY_TASKS.keys()
        data["daily_task"] = keys[abs(today.hash()) % keys.size()]
        data["daily_done"] = false
        save()


func chest_ready() -> bool:
    return str(data["chest_date"]) != Time.get_date_string_from_system()


func open_chest() -> Array:
    data["chest_date"] = Time.get_date_string_from_system()
    var taka := randi_range(120, 260)
    var stars := randi_range(1, 3)
    var hearts := randi_range(1, 2)
    add_rewards(taka, stars, hearts)
    return [taka, stars, hearts]


# Modes report results here, for daily challenges.
func report(event: String, value: int = 1) -> void:
    check_daily()
    if bool(data["daily_done"]):
        return
    var task := str(data["daily_task"])
    var done := false
    match task:
        "bou40":
            done = event == "bou_score" and value >= 40
        "run800":
            done = event == "run" and value >= 800
        "kombat":
            done = event == "kombat_win"
        "survive":
            done = event == "survive"
        "excuse10":
            done = event == "excuse_streak" and value >= 10
        "coop":
            done = event == "coop"
        "arcade":
            done = event == "arcade" and value >= 20
    if done:
        data["daily_done"] = true
        add_rewards(250, 2, 1)
        toast("DAILY CHAOS COMPLETE! +250 Tk", Color("#7dff8a"))


# ---------------------------------------------------------------- navigation
func goto(screen: String) -> void:
    if main_node:
        main_node.goto(screen)


# ---------------------------------------------------------------- audio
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


# ---------------------------------------------------------------- art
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


func cover_rect(tex_size: Vector2, area: Vector2) -> Rect2:
    var sc: float = max(area.x / tex_size.x, area.y / tex_size.y)
    var sz := tex_size * sc
    return Rect2((area - sz) * 0.5, sz)


func cover_point(bg_name: String, area: Vector2, uv: Vector2) -> Vector2:
    var t := tex(bg_name)
    var ts := Vector2(1024, 1536)
    if t:
        ts = t.get_size()
    var r := cover_rect(ts, area)
    return r.position + uv * r.size


func add_bg(parent: Node, name: String, area: Vector2, dim: float = 0.0) -> TextureRect:
    var r := TextureRect.new()
    r.texture = tex(name)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    r.position = Vector2.ZERO
    r.size = area
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(r)
    if dim > 0.0:
        var c := ColorRect.new()
        c.color = Color(0.05, 0.02, 0.08, dim)
        c.size = area
        c.mouse_filter = Control.MOUSE_FILTER_IGNORE
        parent.add_child(c)
    return r


# Character = Node2D holder (feet at its position) with a Sprite2D child "S".
func make_char(who: String, pose: String, height: float) -> Node2D:
    var holder := Node2D.new()
    holder.set_meta("who", who)
    holder.set_meta("h", height)
    var s := Sprite2D.new()
    s.name = "S"
    holder.add_child(s)
    apply_outfit(holder)
    set_pose(holder, pose)
    return holder


func set_pose(holder: Node2D, pose: String) -> void:
    if not is_instance_valid(holder):
        return
    var s: Sprite2D = holder.get_node("S")
    var who: String = holder.get_meta("who")
    var t := tex(who + "_" + pose)
    var base := tex(who + "_idle")
    if t == null or base == null:
        return
    s.texture = t
    var sc: float = float(holder.get_meta("h")) / float(base.get_height())
    s.scale = Vector2(sc, sc)
    s.offset = Vector2(0, -t.get_height() * 0.5)
    holder.set_meta("pose", pose)


func set_flip(holder: Node2D, flip: bool) -> void:
    var s: Sprite2D = holder.get_node("S")
    s.flip_h = flip


func apply_outfit(holder: Node2D, override_index: int = -1) -> void:
    var s: Sprite2D = holder.get_node("S")
    var who: String = holder.get_meta("who")
    var shift := 0.0
    var center := 0.92
    var width := 0.075
    var min_sat := 0.42
    if who == "bou":
        var i := int(data["bou_outfit"]) if override_index < 0 else override_index
        shift = float(BOU_OUTFITS[i]["shift"])
    else:
        var j := int(data["jamai_outfit"]) if override_index < 0 else override_index
        shift = float(JAMAI_OUTFITS[j]["shift"])
        center = 0.58
        width = 0.11
        min_sat = 0.16
    if absf(shift) < 0.001:
        s.material = null
        return
    var m := ShaderMaterial.new()
    m.shader = outfit_shader
    m.set_shader_parameter("hue_shift", shift)
    m.set_shader_parameter("hue_center", center)
    m.set_shader_parameter("hue_width", width)
    m.set_shader_parameter("min_sat", min_sat)
    s.material = m


func char_center(holder: Node2D) -> Vector2:
    return holder.position + Vector2(0, -float(holder.get_meta("h")) * 0.5 * holder.scale.y)


# Small looping "breathing" animation.
func idle_bob(holder: Node2D, amount: float = 0.025, speed: float = 0.9) -> void:
    var tw := holder.create_tween().set_loops()
    tw.tween_property(holder, "scale", Vector2(1.0 + amount * 0.4, 1.0 - amount), speed).set_trans(Tween.TRANS_SINE)
    tw.tween_property(holder, "scale", Vector2(1.0, 1.0), speed).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- UI helpers
func label(text: String, fsize: int = 28, color: Color = Color.WHITE, outline: int = 8) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", fsize)
    l.add_theme_color_override("font_color", color)
    if outline > 0:
        l.add_theme_constant_override("outline_size", outline)
        l.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.09))
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l


func clabel(parent: Node, text: String, rect: Rect2, fsize: int = 28, color: Color = Color.WHITE, outline: int = 8) -> Label:
    var l := label(text, fsize, color, outline)
    l.position = rect.position
    l.size = rect.size
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(l)
    return l


func style(color: Color, radius: int = 22, border: int = 0, border_color: Color = Color.WHITE) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = color
    sb.set_corner_radius_all(radius)
    if border > 0:
        sb.set_border_width_all(border)
        sb.border_color = border_color
    return sb


func button(text: String, color: Color, sz: Vector2, fsize: int = 28) -> Button:
    var b := Button.new()
    b.text = text
    b.size = sz
    b.custom_minimum_size = sz
    b.pivot_offset = sz * 0.5
    var normal := style(color, 24)
    normal.border_width_bottom = 7
    normal.border_color = color.darkened(0.4)
    normal.shadow_color = Color(0, 0, 0, 0.35)
    normal.shadow_size = 5
    var hover := style(color.lightened(0.1), 24)
    hover.border_width_bottom = 7
    hover.border_color = color.darkened(0.4)
    var pressed := style(color.darkened(0.12), 24)
    pressed.border_width_top = 5
    pressed.border_color = color.darkened(0.4)
    var dis := style(Color(0.35, 0.33, 0.38, 0.9), 24)
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("disabled", dis)
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_font_size_override("font_size", fsize)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
    b.add_theme_color_override("font_disabled_color", Color(0.8, 0.8, 0.8))
    b.add_theme_constant_override("outline_size", 6)
    b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
    b.button_down.connect(_on_btn_down.bind(b))
    b.button_up.connect(_on_btn_up.bind(b))
    return b


func _on_btn_down(b: Button) -> void:
    sfx("click")
    if is_instance_valid(b):
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06)


func _on_btn_up(b: Button) -> void:
    if is_instance_valid(b):
        var tw := b.create_tween()
        tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func icon_rect(name: String, rect: Rect2) -> TextureRect:
    var r := TextureRect.new()
    r.texture = tex(name)
    r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    r.position = rect.position
    r.size = rect.size
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return r


# Big menu tile: icon + title + subtitle.
func tile(title: String, sub: String, icon: String, color: Color, sz: Vector2) -> Button:
    var b := button("", color, sz, 24)
    var isz := sz.y - 36.0
    b.add_child(icon_rect(icon, Rect2(10, 18, isz, isz)))
    var t := label(title, 26, Color.WHITE, 7)
    t.position = Vector2(isz + 18, 10)
    t.size = Vector2(sz.x - isz - 26, sz.y * 0.6)
    t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    b.add_child(t)
    var s := label(sub, 17, Color(1, 0.95, 0.85), 4)
    s.position = Vector2(isz + 18, sz.y * 0.6)
    s.size = Vector2(sz.x - isz - 26, sz.y * 0.36)
    s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    b.add_child(s)
    return b


func panel(rect: Rect2, color: Color = Color(0.1, 0.05, 0.14, 0.88), radius: int = 26) -> Panel:
    var p := Panel.new()
    p.position = rect.position
    p.size = rect.size
    p.add_theme_stylebox_override("panel", style(color, radius, 3, Color(1, 0.8, 0.35, 0.8)))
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
    pb.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.55), 12, 2, Color(1, 1, 1, 0.6)))
    pb.add_theme_stylebox_override("fill", style(fill, 12))
    pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(pb)
    return pb


# Top bar: back button, title and live currency counters.
func top_bar(parent: Control, title: String, area: Vector2, back: bool = true) -> void:
    var bg := ColorRect.new()
    bg.color = Color(0.08, 0.03, 0.12, 0.72)
    bg.position = Vector2.ZERO
    bg.size = Vector2(area.x, 92)
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bg)
    var x := 16.0
    if back:
        var b := button("<", Color("#6b3fa0"), Vector2(70, 64), 34)
        b.position = Vector2(12, 14)
        b.pressed.connect(goto.bind("home"))
        parent.add_child(b)
        x = 92.0
    var t := label(title, 28, Color("#ffd23f"), 8)
    t.position = Vector2(x, 14)
    t.size = Vector2(area.x - x - 270, 64)
    t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    t.clip_text = true
    parent.add_child(t)
    var items := [["icon_coin", "taka"], ["icon_star", "stars"], ["icon_heart", "hearts"]]
    var cx := area.x - 262.0
    for it in items:
        parent.add_child(icon_rect(it[0], Rect2(cx, 26, 40, 40)))
        var l := label(str(int(data[it[1]])), 21, Color.WHITE, 6)
        l.position = Vector2(cx + 38, 24)
        l.size = Vector2(52, 44)
        l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        l.set_meta("key", it[1])
        parent.add_child(l)
        hud_labels.append(l)
        cx += 88.0


func _refresh_hud() -> void:
    var keep := []
    for l in hud_labels:
        if is_instance_valid(l):
            l.text = str(int(data[l.get_meta("key")]))
            keep.append(l)
    hud_labels = keep


func toast(text: String, color: Color = Color.WHITE) -> void:
    var area := toast_layer.get_viewport_rect().size
    var p := panel(Rect2(40, 110, area.x - 80, 70), Color(0.1, 0.04, 0.14, 0.94), 22)
    toast_layer.add_child(p)
    clabel(p, text, Rect2(10, 0, area.x - 100, 70), 24, color, 6)
    p.modulate.a = 0.0
    var tw := p.create_tween()
    tw.tween_property(p, "modulate:a", 1.0, 0.2)
    tw.tween_interval(2.2)
    tw.tween_property(p, "modulate:a", 0.0, 0.4)
    tw.tween_callback(p.queue_free)


func float_text(parent: Node, text: String, pos: Vector2, color: Color = Color.WHITE, fsize: int = 40) -> void:
    var l := label(text, fsize, color, 10)
    l.size = Vector2(420, 70)
    l.position = pos - Vector2(210, 35)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.pivot_offset = Vector2(210, 35)
    l.scale = Vector2(0.4, 0.4)
    parent.add_child(l)
    var tw := l.create_tween()
    tw.tween_property(l, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(l, "scale", Vector2.ONE, 0.1)
    tw.parallel().tween_property(l, "position:y", l.position.y - 90, 0.8)
    tw.tween_property(l, "modulate:a", 0.0, 0.3)
    tw.tween_callback(l.queue_free)


func bubble(parent: Node, text: String, pos: Vector2, color: Color = Color.WHITE, dur: float = 1.8, width: float = 300.0) -> Control:
    var area := parent.get_viewport().get_visible_rect().size
    var p := PanelContainer.new()
    var sb := style(color, 22, 3, Color(0.2, 0.1, 0.2))
    sb.content_margin_left = 14
    sb.content_margin_right = 14
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    p.add_theme_stylebox_override("panel", sb)
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var l := label(text, 22, Color(0.15, 0.05, 0.12), 0)
    l.custom_minimum_size = Vector2(width, 0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    p.add_child(l)
    var x := clampf(pos.x - width * 0.5 - 14, 8, area.x - width - 36)
    p.position = Vector2(x, pos.y)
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


func burst(parent: Node, pos: Vector2, color: Color = Color.WHITE, amount: int = 14, icon: String = "icon_star") -> void:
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
        p.scale_amount_min = 0.07
        p.scale_amount_max = 0.15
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


# Full-screen modal with a centred panel. Returns the dim layer (free it to close).
func modal(parent: Control, area: Vector2, height: float, title: String) -> Control:
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.62)
    dim.size = area
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    parent.add_child(dim)
    var p := panel(Rect2(30, (area.y - height) * 0.5, area.x - 60, height))
    p.name = "Panel"
    dim.add_child(p)
    clabel(p, title, Rect2(0, 12, area.x - 60, 60), 34, Color("#ffd23f"))
    var close := button("X", Color("#c0392b"), Vector2(62, 62), 30)
    close.position = Vector2(area.x - 60 - 74, 10)
    close.pressed.connect(dim.queue_free)
    p.add_child(close)
    p.pivot_offset = p.size * 0.5
    p.scale = Vector2(0.7, 0.7)
    var tw := p.create_tween()
    tw.tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    return dim


# Generic end-of-round panel. retry may be an empty Callable.
func result_panel(parent: Control, area: Vector2, title: String, lines: Array, retry: Callable, win: bool = true) -> Control:
    sfx("win" if win else "lose")
    var h := 300.0 + lines.size() * 46.0
    var dim := modal(parent, area, h, title)
    var p: Panel = dim.get_node("Panel")
    var y := 84.0
    for ln in lines:
        clabel(p, str(ln), Rect2(20, y, area.x - 100, 44), 26, Color.WHITE, 6)
        y += 46.0
    var bw := (area.x - 60 - 60) / 2.0
    if retry.is_valid():
        var r := button("PLAY AGAIN", Color("#27ae60"), Vector2(bw, 80), 26)
        r.position = Vector2(20, h - 104)
        r.pressed.connect(dim.queue_free)
        r.pressed.connect(retry)
        p.add_child(r)
    var hm := button("HOME", Color("#8e44ad"), Vector2(bw, 80), 26)
    hm.position = Vector2(40 + bw, h - 104)
    hm.pressed.connect(goto.bind("home"))
    p.add_child(hm)
    if win:
        burst(dim, Vector2(area.x * 0.5, (area.y - h) * 0.5 + 40), Color(1, 1, 1), 24)
    return dim


# Flying prop from a to b (spins), then frees itself.
func throw_prop(parent: Node, icon: String, from: Vector2, to: Vector2, dur: float = 0.25, size: float = 110.0) -> void:
    var s := Sprite2D.new()
    s.texture = tex(icon)
    if s.texture == null:
        return
    var sc := size / float(s.texture.get_width())
    s.scale = Vector2(sc, sc)
    s.position = from
    parent.add_child(s)
    var tw := s.create_tween()
    tw.set_parallel(true)
    tw.tween_property(s, "position", to, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tw.tween_property(s, "rotation", TAU * 1.5, dur)
    tw.set_parallel(false)
    tw.tween_property(s, "modulate:a", 0.0, 0.1)
    tw.tween_callback(s.queue_free)


func open_daily(parent: Control, area: Vector2) -> void:
    check_daily()
    var dim := modal(parent, area, 620, "DAILY CHAOS")
    var p: Panel = dim.get_node("Panel")
    var w := area.x - 60
    p.add_child(icon_rect("icon_heart", Rect2(w * 0.5 - 70, 80, 140, 140)))
    var task := str(data["daily_task"])
    clabel(p, "Today's challenge:", Rect2(20, 230, w - 40, 40), 24, Color("#ffd23f"))
    clabel(p, str(DAILY_TASKS.get(task, "")), Rect2(20, 270, w - 40, 70), 28)
    clabel(p, "DONE! +250 Tk" if bool(data["daily_done"]) else "Reward: 250 Tk + 2 stars", Rect2(20, 340, w - 40, 40), 24, Color("#7dff8a"))
    var cb := button("OPEN DAILY CHEST" if chest_ready() else "OPENED - BACK TOMORROW", Color("#e67e22"), Vector2(w - 80, 100), 26)
    cb.position = Vector2(40, 420)
    cb.disabled = not chest_ready()
    cb.pressed.connect(_on_open_chest.bind(cb, dim))
    p.add_child(cb)
    clabel(p, "Achievements: %d / %d" % [data["ach"].size(), ACHIEVEMENTS.size()], Rect2(20, 540, w - 40, 40), 22, Color(0.9, 0.9, 0.95))


func _on_open_chest(cb: Button, dim: Control) -> void:
    if not chest_ready():
        return
    var r := open_chest()
    cb.disabled = true
    cb.text = "+%d Tk   +%d stars   +%d hearts" % [r[0], r[1], r[2]]
    sfx("coin")
    burst(dim, cb.global_position + cb.size * 0.5, Color(1, 0.9, 0.4), 22, "icon_coin")


func open_achievements(parent: Control, area: Vector2) -> void:
    var h := 150.0 + ACHIEVEMENTS.size() * 58.0
    h = min(h, area.y - 60)
    var dim := modal(parent, area, h, "ACHIEVEMENTS")
    var p: Panel = dim.get_node("Panel")
    var y := 80.0
    for id in ACHIEVEMENTS.keys():
        var got: bool = data["ach"].has(id)
        var col := Color("#ffd23f") if got else Color(0.6, 0.6, 0.65)
        var mark := "[x] " if got else "[ ] "
        var l := label(mark + ACHIEVEMENTS[id][0] + " - " + ACHIEVEMENTS[id][1], 19, col, 4)
        l.position = Vector2(24, y)
        l.size = Vector2(area.x - 110, 52)
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        p.add_child(l)
        y += 58.0


func mood_face() -> String:
    var r := int(data["rag"])
    if r < 25:
        return "face_bou_love"
    if r < 45:
        return "face_bou_laugh"
    if r < 70:
        return "face_bou_suspicious"
    return "face_bou_angry"


func mood_text() -> String:
    var r := int(data["rag"])
    if r < 25:
        return "Bou is in LOVE"
    if r < 45:
        return "Bou is happy"
    if r < 70:
        return "Bou is suspicious..."
    return "Bou is FURIOUS!"
