extends Control
# PROFILE + WARDROBE: real outfit changes (different artwork, not recolouring).

const PREVIEW_POSES := ["idle", "talk", "win", "attack", "block", "run"]

var S := Vector2.ZERO
var previews := {}
var btns := {"bou": [], "jamai": []}
var name_edit: LineEdit
var pose_i := {"bou": 0, "jamai": 0}


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "landscape_apartment", S, 0.55)
    Game.top_bar(self, "PROFILE & WARDROBE", S)
    name_edit = LineEdit.new()
    name_edit.text = str(Game.data["name"])
    name_edit.max_length = 16
    name_edit.position = Vector2(20, 82)
    name_edit.size = Vector2(320, 54)
    name_edit.add_theme_font_size_override("font_size", 26)
    add_child(name_edit)
    var sv := Game.button("SAVE NAME", Color("#25a065"), Vector2(170, 54), 20)
    sv.position = Vector2(350, 82)
    sv.pressed.connect(_save_name)
    add_child(sv)
    var st := Game.llabel(self, "Kombat wins %d   Best run %d m   Achievements %d/%d" % [int(Game.data["kombat_wins"]), Game.get_best("run"), Game.data["ach"].size(), Game.ACHIEVEMENTS.size()], Rect2(540, 82, S.x - 560, 54), 19, Game.C_GOLD, 5)
    st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    var half := S.x * 0.5
    for k in range(2):
        var who: String = ["bou", "jamai"][k]
        var x0 := k * half
        var pnl := Game.panel(Rect2(x0 + 10, 148, half - 20, S.y - 160), Color(0.08, 0.03, 0.12, 0.8), 22)
        add_child(pnl)
        Game.clabel(self, who.to_upper(), Rect2(x0 + 10, 152, half * 0.42, 40), 30, Color("#ff9ecb") if who == "bou" else Color("#7fdbff"), 8)
        var pv := Game.make_char(who, "idle", S.y - 260)
        pv.position = Vector2(x0 + half * 0.23, S.y - 24)
        add_child(pv)
        previews[who] = pv
        var tap := Game.button("TAP TO POSE", Color(0.3, 0.2, 0.45, 0.9), Vector2(150, 40), 15)
        tap.position = Vector2(x0 + half * 0.23 - 75, S.y - 60)
        tap.pressed.connect(_next_pose.bind(who))
        add_child(tap)
        var list: Array = Game.OUTFITS[who]
        var bw := half * 0.52
        for i in range(list.size()):
            var b := Game.button("", Color("#4a2a6a"), Vector2(bw, 96), 18)
            b.position = Vector2(x0 + half * 0.45, 160 + i * 104)
            b.add_child(Game.icon_rect("%s_o%d_idle" % [who, i + 1], Rect2(6, 4, 70, 88)))
            var nl := Game.llabel(b, str(list[i]["name"]), Rect2(82, 6, bw - 90, 44), 20, Color.WHITE, 5)
            nl.name = "N"
            var sl := Game.llabel(b, "", Rect2(82, 48, bw - 90, 40), 17, Game.C_GOLD, 4)
            sl.name = "St"
            b.pressed.connect(_outfit.bind(who, i))
            add_child(b)
            btns[who].append(b)
    _refresh()


func _save_name() -> void:
    var n := name_edit.text.strip_edges()
    if n == "":
        n = "Jamai No.1"
    Game.data["name"] = n
    Game.save()
    Game.toast("Name saved: " + n, Color("#7dff8a"))


func _next_pose(who: String) -> void:
    pose_i[who] = (int(pose_i[who]) + 1) % PREVIEW_POSES.size()
    Game.set_pose(previews[who], str(PREVIEW_POSES[int(pose_i[who])]))
    Game.sfx("pop")


func _outfit(who: String, i: int) -> void:
    var list: Array = Game.OUTFITS[who]
    var owned: Array = Game.data["owned_" + who]
    if not owned.has(i):
        var price := int(list[i]["price"])
        if not Game.spend(price):
            Game.toast("Not enough Taka! Need %d" % price, Color("#ff6b6b"))
            Game.sfx("miss")
            return
        owned.append(i)
        Game.unlock("wardrobe")
        Game.sfx("coin")
        Game.toast("Bought: " + str(list[i]["name"]), Color("#7dff8a"))
    Game.data[who + "_outfit"] = i
    Game.save()
    var pv: Node2D = previews[who]
    Game.set_outfit(pv, i)
    Game.pose_then(pv, "win", 1.0)
    Game.burst(self, Game.char_center(pv), Color(1, 1, 1), 14)
    _refresh()


func _refresh() -> void:
    for who in ["bou", "jamai"]:
        var list: Array = Game.OUTFITS[who]
        var owned: Array = Game.data["owned_" + who]
        var wearing := int(Game.data[who + "_outfit"])
        var arr: Array = btns[who]
        for i in range(arr.size()):
            var b: Button = arr[i]
            var st: Label = b.get_node("St")
            if i == wearing:
                st.text = "WEARING"
                b.modulate = Color(1, 1, 0.8)
            elif owned.has(i):
                st.text = "OWNED - tap to wear"
                b.modulate = Color(1, 1, 1)
            else:
                st.text = "%d Taka - tap to buy" % int(list[i]["price"])
                b.modulate = Color(0.85, 0.85, 0.9)


func ci_poke() -> void:
    Game.add_rewards(2000, 0, 0)
    _outfit("bou", 1)
    _outfit("jamai", 3)
    _next_pose("bou")
    _outfit("bou", 0)
    _outfit("jamai", 0)
