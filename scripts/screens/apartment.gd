extends Control
var S:=Vector2.ZERO; var bou:Node2D; var jam:Node2D; var convo_i:=0
const CHATS=[
 ["Ami mota hoye gechi?","Next question please.","Wrong answer."],
 ["Tumi amar upor ekhono raag?","Na.","Sure? Ekhon raag holam."],
 ["Cholo rickshaw-e ghurte jai.","Tumi bhara diba?","...hente jai?"],
 ["Wet towel ta abar bed-e keno?","Gravity.","Newton-ke phone dao."],
 ["Amar charger kothay?","Safe jaygay rekhechi.","Safe jayga ta kothay?"],
 ["Bazar theke dhonia ante bolechilam.","Ami ilish enechi!","Dhonia koi?!"],
 ["Dinner-e ki khabe?","Ja tumi chao.","Ami ki chai? ...dangerous question."],
 ["Amake bhalobasho?","Wi-Fi-er cheye beshi.","Battery-er cheye? ...thinking too long!"],
 ["Fuchka khete jabo?","Doctor mana koreche.","Doctor-keo niye jabo."],
 ["Don't angry me.","Ami raag kori na.","Tumar jharu ta kothay?"],
]
func _ready()->void:
 S=get_viewport().get_visible_rect().size; size=S; Game.music("home"); Game.add_bg(self,"bg_apartment",S,0.06); Game.top_bar(self,"OUR APARTMENT",S)
 bou=Game.make_char("bou","idle",390); bou.position=Vector2(420,650); add_child(bou); jam=Game.make_char("jamai","idle",370); jam.position=Vector2(790,650); add_child(jam)
 var q=Game.button("QUIET MOMENT",Color("#b63868"),Vector2(250,82),24); q.position=Vector2(970,200); q.pressed.connect(_quiet); add_child(q)
 var w=Game.button("WARDROBE",Color("#70469c"),Vector2(250,82),24); w.position=Vector2(970,300); w.pressed.connect(Game.goto.bind("profile")); add_child(w)
 var d=Game.button("DAILY CHAOS",Color("#d17926"),Vector2(250,82),24); d.position=Vector2(970,400); d.pressed.connect(Game.open_daily.bind(self,S)); add_child(d)
 Game.clabel(self,"Tap QUIET MOMENT for a random couple conversation",Rect2(910,510,330,70),19,Color.WHITE,5)
func _quiet()->void:
 var chat:Array=CHATS[convo_i%CHATS.size()]; convo_i+=1; Game.change_mood(-5,-2); Game.sfx("heal")
 Game.bubble(self,"BOU: "+chat[0],Vector2(420,190),Color("#ffe3ec"),2.2,340)
 var t=create_tween(); t.tween_interval(1.4); t.tween_callback(Game.bubble.bind(self,"JAMAI: "+chat[1],Vector2(770,290),Color("#e3f2ff"),2.2,340)); t.tween_interval(1.5); t.tween_callback(Game.bubble.bind(self,"BOU: "+chat[2],Vector2(420,390),Color("#ffe3ec"),2.6,360)); t.tween_callback(Game.add_rewards.bind(0,0,1))
func ci_poke()->void: _quiet()
