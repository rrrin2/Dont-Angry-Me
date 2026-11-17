extends Control
var S := Vector2.ZERO

func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    _background("bg_apartment")
    _top_icons()

    var left := Game.panel(Rect2(24, 104, 820, 592), Color(0.055,0.025,0.09,0.70), 28)
    add_child(left)
    Game.clabel(left,"DON'T ANGRY ME!",Rect2(24,12,770,58),42,Color("#ff5577"),10)
    Game.clabel(left,"DHAKA COUPLE CHAOS",Rect2(24,65,770,28),18,Color("#ffd45a"),5)

    var entries := [
        ["jamai","JAMAI EDITION","Choose • react • survive","icon_sorry","#2477b3"],
        ["escape","ESCAPE FROM BOU","Run • jump • slide","icon_jharu","#d47727"],
        ["excuse","EXCUSE ME, JAMAI!","Weapons • tap • combos","icon_slipper","#bf3864"],
        ["arcade","ARCADE","Hit-a-Jamai • Flappy • Cha","icon_star","#a97918"],
        ["kombat","COUPLE KOMBAT","4 powers • CPU • multiplayer","icon_bat","#a42538"],
        ["apartment","OUR APARTMENT","Quiet moments • rewards","icon_heart","#714594"],
    ]
    var card_w := 374.0
    var card_h := 142.0
    for i in range(entries.size()):
        var e: Array = entries[i]
        var b := Game.tile(str(e[1]),str(e[2]),str(e[3]),Color(str(e[4])),Vector2(card_w,card_h))
        b.position = Vector2(24 + (i % 2) * 390, 112 + int(i / 2) * 154)
        b.pressed.connect(Game.goto.bind(str(e[0])))
        left.add_child(b)

    var hero := Game.panel(Rect2(866,104,390,592),Color(0.055,0.025,0.09,0.46),28)
    add_child(hero)
    var bou := Game.make_char("bou","idle",300)
    bou.position=Vector2(130,495); hero.add_child(bou); Game.idle_bob(bou)
    var jam := Game.make_char("jamai","idle",285)
    jam.position=Vector2(275,500); hero.add_child(jam); Game.idle_bob(jam,0.03,0.7)
    Game.clabel(hero,Game.mood_text(),Rect2(20,18,350,35),20,Color("#ffd45a"),5)
    Game.clabel(hero,"RAG",Rect2(20,60,80,25),15,Color.WHITE,4)
    Game.bar(hero,Rect2(90,65,270,18),Color("#e74c3c"),float(Game.data["rag"]))
    Game.clabel(hero,"SUS",Rect2(20,92,80,25),15,Color.WHITE,4)
    Game.bar(hero,Rect2(90,97,270,18),Color("#9b59b6"),float(Game.data["suspicion"]))

func _background(name:String) -> void:
    var r:=TextureRect.new()
    r.texture=load("res://assets_landscape/"+name+".jpg")
    r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    r.size=S
    r.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(r)

func _top_icons() -> void:
    var bar:=ColorRect.new();bar.color=Color(0.04,0.02,0.08,.88);bar.size=Vector2(S.x,88);add_child(bar)
    Game.clabel(self,"৳%d   ★%d   ♥%d"%[int(Game.data["taka"]),int(Game.data["stars"]),int(Game.data["hearts"])],Rect2(24,16,400,55),25,Color("#ffd45a"),6)
    _nav("PROFILE","profile","face_jamai_love",910)
    _nav("DAILY","daily","icon_coin",1030)
    _nav("SETTINGS","settings","icon_star",1150)

func _nav(t:String,target:String,icon:String,x:float) -> void:
    var b:=Game.button("",Color(0.20,0.12,0.30,.98),Vector2(100,68),15)
    b.position=Vector2(x,10);b.add_child(Game.icon_rect(icon,Rect2(8,10,42,42)));Game.clabel(b,t,Rect2(48,7,48,54),12,Color.WHITE,3)
    if target=="daily": b.pressed.connect(Game.open_daily.bind(self,S))
    else: b.pressed.connect(Game.goto.bind(target))
    add_child(b)
func ci_poke()->void: pass
