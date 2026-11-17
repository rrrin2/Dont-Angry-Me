extends Control
# PROFILE + WARDROBE: rename, buy and wear outfits, stats.

var S := Vector2.ZERO
var bou: Node2D
var jam: Node2D
var name_edit: LineEdit
var bou_btns := []
var jam_btns := []


func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self, "bg_apartment", S, 0.55)
    Game.top_bar(self, "PROFILE & WARDROBE", S)
    name_edit = LineEdit.new()
    name_edit.text = str(Game.data["name"])
    name_edit.max_length = 16
    name_edit.position = Vector2(20, 106)
    name_edit.size = Vector2(S.x - 220, 70)
    name_edit.add_theme_font_size_override("font_size", 30)
    add_child(name_edit)
    var sv := Game.button("SAVE NAME", Color("#25a065"), Vector2(170, 70), 22)
    sv.position = Vector2(S.x - 190, 106)
    sv.pressed.connect(_save_name)
    add_child(sv)
    var col_w := (S.x - 30) / 2.0
    bou = Game.make_char("bou", "idle", 300)
    bou.position = Vector2(10 + col_w * 0.5, 510)
    add_child(bou)
    Game.idle_bob(bou)
    jam = Game.make_char("jamai", "idle", 290)
    jam.position = Vector2(20 + col_w * 1.5, 510)
    add_child(jam)
    Game.idle_bob(jam, 0.03, 0.7)
    Game.clabel(self, "BOU", Rect2(10, 190, col_w, 40), 28, Color("#ff9ecb"))
    Game.clabel(self, "JAMAI", Rect2(20 + col_w, 190, col_w, 40), 28, Color("#7fdbff"))
    for i in range(Game.BOU_OUTFITS.size()):
        var b := Game.button("", Color("#7a2a52"), Vector2(col_w, 64), 18)
        b.position = Vector2(10, 530 + i * 72)
        b.pressed.connect(_outfit.bind("bou", i))
        add_child(b)
        bou_btns.append(b)
    for i in range(Game.JAMAI_OUTFITS.size()):
        var b2 := Game.button("", Color("#1f4f7a"), Vector2(col_w, 64), 18)
        b2.position = Vector2(20 + col_w, 530 + i * 72)
        b2.pressed.connect(_outfit.bind("jamai", i))
        add_child(b2)
        jam_btns.append(b2)
    _refresh()
    var st := Game.panel(Rect2(10, 900, S.x - 20, maxf(150.0, S.y - 910)))
    add_child(st)
    var lines := [
        "Best Bou Edition score: %d" % Game.get_best("bou_score"),
        "Best run: %d m    Kombat wins: %d" % [Game.get_best("run"), int(Game.data["kombat_wins"])],
        "Best excuse streak: %d    Story chapter: %d/5" % [Game.get_best("excuse"), mini(int(Game.data["story"]), 5)],
        "Achievements: %d / %d" % [Game.data["ach"].size(), Game.ACHIEVEMENTS.size()],
    ]
    for i in range(lines.size()):
        Game.clabel(st, lines[i], Rect2(10, 10 + i * 40, S.x - 40, 40), 21, Color.WHITE, 5)


func _save_name() -> void:
    var n := name_edit.text.strip_edges()
    if n == "":
        n = "Jamai No.1"
    Game.data["name"] = n
    Game.save()
    Game.toast("Name saved: " + n, Color("#7dff8a"))


func _outfit(who: String, i: int) -> void:
    var list: Array = Game.BOU_OUTFITS if who == "bou" else Game.JAMAI_OUTFITS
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
    Game.data[who + "_outfit"] = i
    Game.save()
    var holder := bou if who == "bou" else jam
    Game.apply_outfit(holder)
    Game.burst(self, Game.char_center(holder), Color(1, 1, 1), 12)
    _refresh()


func _refresh() -> void:
    for pair in [["bou", bou_btns, Game.BOU_OUTFITS], ["jamai", jam_btns, Game.JAMAI_OUTFITS]]:
        var who: String = pair[0]
        var btns: Array = pair[1]
        var list: Array = pair[2]
        var owned: Array = Game.data["owned_" + who]
        var wearing := int(Game.data[who + "_outfit"])
        for i in range(btns.size()):
            var b: Button = btns[i]
            var nm := str(list[i]["name"])
            if i == wearing:
                b.text = nm + "  (WEARING)"
                b.modulate = Color(1, 1, 0.75)
            elif owned.has(i):
                b.text = nm + "  (OWNED)"
                b.modulate = Color(1, 1, 1)
            else:
                b.text = "%s  %d Tk" % [nm, int(list[i]["price"])]
                b.modulate = Color(0.85, 0.85, 0.9)


func ci_poke() -> void:
    Game.add_rewards(400, 0, 0)
    _outfit("bou", 1)
    _outfit("jamai", 1)
    _outfit("bou", 0)
    _outfit("jamai", 0)
