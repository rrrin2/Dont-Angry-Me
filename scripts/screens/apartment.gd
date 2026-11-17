extends Control
var S:=Vector2.ZERO
var bou:Node2D
var jam:Node2D
var chat_index:=0
const CHATS=[
 ["Ami mota hoye gechi?","Next question please.","Wrong answer."],
 ["Tumi amar upor ekhono raag?","Na.","Sure? Ekhon raag holam."],
 ["Cholo rickshaw-e ghurte jai.","Tumi bhara diba?","...hente jai?"],
 ["Wet towel ta abar bed-e keno?","Gravity.","Newton-ke phone dao."],
 ["Amar charger kothay?","Safe jaygay rekhechi.","Safe jayga ta kothay?"],
 ["Bazar theke dhonia ante bolechilam.","Ami ilish enechi!","Dhonia koi?!"],
 ["Dinner-e ki khabe?","Ja tumi chao.","Ami ki chai? Dangerous question."],
 ["Amake bhalobasho?","Wi-Fi-er cheye beshi.","Battery-er cheye? Why are you thinking?!"],
 ["Fuchka khete jabo?","Doctor mana koreche.","Doctor-keo niye jabo."],
 ["Don't angry me.","Ami raag kori na.","Tumar jharu ta kothay?"],
 ["Ami jodi 1 week kotha na boli?","Peace and quiet?","Ki bolle?!"],
 ["Amar ranna kemon?","Five star!","Kon five star? Name bolo."],
]
func _ready()->void:
    S=get_viewport().get_visible_rect().size;size=S;_bg();Game.music("home");Game.top_bar(self,"OUR APARTMENT",S)
    bou=Game.make_char("bou","idle",350);bou.position=Vector2(360,680);add_child(bou)
    jam=Game.make_char("jamai","idle",335);jam.position=Vector2(730,680);add_child(jam)
    _action("QUIET MOMENT","icon_heart",Color("#b83968"),960,180,_quiet)
    _action("WARDROBE","icon_star",Color("#72489e"),960,285,Game.goto.bind("profile"))
    _action("DAILY CHAOS","icon_coin",Color("#d47b28"),960,390,Game.open_daily.bind(self,S))
    Game.clabel(self,"A quiet moment is now a short randomized comedy scene.",Rect2(900,510,340,65),18,Color.WHITE,5)
func _bg()->void:
    var r:=TextureRect.new();r.texture=load("res://assets_landscape/bg_apartment.jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r)
func _action(t:String,icon:String,c:Color,x:float,y:float,cb:Callable)->void:
    var b:=Game.button("",c,Vector2(260,82),22);b.position=Vector2(x,y);b.add_child(Game.icon_rect(icon,Rect2(10,10,60,60)));Game.clabel(b,t,Rect2(75,8,175,65),18,Color.WHITE,4);b.pressed.connect(cb);add_child(b)
func _quiet()->void:
    var c:Array=CHATS[chat_index%CHATS.size()];chat_index+=1;Game.change_mood(-4,-2);Game.sfx("heal")
    Game.bubble(self,"BOU: "+str(c[0]),Vector2(340,160),Color("#ffe3ec"),1.9,360)
    var tw:=create_tween();tw.tween_interval(1.25);tw.tween_callback(Game.bubble.bind(self,"JAMAI: "+str(c[1]),Vector2(710,270),Color("#e3f2ff"),1.9,360));tw.tween_interval(1.25);tw.tween_callback(Game.bubble.bind(self,"BOU: "+str(c[2]),Vector2(410,390),Color("#ffe3ec"),2.2,380));tw.tween_callback(Game.add_rewards.bind(0,0,1))
func ci_poke()->void:_quiet()
