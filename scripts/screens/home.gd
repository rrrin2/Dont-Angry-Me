extends Control
# Landscape premium main menu. Bou Edition and Couple Chaos are intentionally removed.
var S := Vector2.ZERO

func _ready() -> void:
    S = get_viewport().get_visible_rect().size
    size = S
    Game.music("home")
    Game.add_bg(self,"bg_apartment",S,0.43)
    var title:=Game.clabel(self,"DON'T ANGRY ME!",Rect2(30,20,650,80),54,Color("#ff5577"),12)
    Game.clabel(self,"DHAKA COUPLE CHAOS",Rect2(36,88,620,40),22,Color("#ffd45a"),7)
    var bou=Game.make_char("bou","idle",330); bou.position=Vector2(930,610); add_child(bou); Game.idle_bob(bou)
    var jam=Game.make_char("jamai","idle",310); jam.position=Vector2(1120,615); add_child(jam); Game.idle_bob(jam,0.03,0.7)
    var modes=[
        ["jamai","JAMAI EDITION","Conversation survival + apartment quick challenges","icon_sorry","#2878b8"],
        ["escape","ESCAPE FROM BOU","Run, jump, slide. Three mistakes and Bou catches you!","icon_jharu","#db7629"],
        ["excuse","EXCUSE ME, JAMAI!","Questions + weapon selection + tap combos","icon_slipper","#c83868"],
        ["arcade","ARCADE","Hit-a-Jamai + Flappy Jamai + Cha Catcher","icon_star","#a97618"],
        ["kombat","COUPLE KOMBAT","4 powers each. CPU, local 2P and Wi-Fi 2-phone","icon_bat","#a92538"],
        ["apartment","OUR APARTMENT","Quiet moments, funny conversations, daily rewards","icon_heart","#7d4a9f"],
    ]
    var x0=32.0; var y0=145.0; var w=405.0; var h=150.0; var gap=14.0
    for i in range(modes.size()):
        var m:Array=modes[i]
        var b=Game.tile(m[1],m[2],m[3],Color(m[4]),Vector2(w,h))
        b.position=Vector2(x0+(i%2)*(w+gap),y0+int(i/2)*(h+gap)); b.pressed.connect(Game.goto.bind(m[0])); add_child(b)
    _icon_nav("PROFILE","profile","face_jamai_love",Vector2(860,30))
    _icon_nav("DAILY","daily","icon_coin",Vector2(980,30))
    _icon_nav("SETTINGS","settings","icon_star",Vector2(1100,30))

func _icon_nav(label:String,target:String,icon:String,pos:Vector2)->void:
    var b=Game.button("",Color(0.10,0.05,0.17,0.92),Vector2(100,100),17); b.position=pos
    b.add_child(Game.icon_rect(icon,Rect2(27,8,46,46))); Game.clabel(b,label,Rect2(0,57,100,35),15,Color.WHITE,4)
    if target=="daily": b.pressed.connect(Game.open_daily.bind(self,S))
    else: b.pressed.connect(Game.goto.bind(target))
    add_child(b)

func ci_poke()->void: pass
