extends Control
var S:=Vector2.ZERO
var music_btn:Button; var sfx_btn:Button; var vibe_btn:Button
func _ready()->void:
    S=get_viewport().get_visible_rect().size; size=S; Game.music("home"); Game.add_bg(self,"bg_apartment",S,0.72); Game.top_bar(self,"SETTINGS",S)
    _section("AUDIO & FEEDBACK",Rect2(40,130,570,430))
    music_btn=_toggle("MUSIC",165,"music","icon_star"); sfx_btn=_toggle("SOUND EFFECTS",270,"sfx","icon_bat"); vibe_btn=_toggle("VIBRATION",375,"vibe","icon_heart")
    var controls=Game.panel(Rect2(640,130,600,210)); add_child(controls); Game.clabel(controls,"CONTROLS",Rect2(20,12,560,45),28,Color("#ffd45a")); Game.clabel(controls,"Runner: swipe left/right • swipe up = jump • swipe down = slide\nKombat: tap one of 4 large powers\nExcuse Me, Jamai!: choose weapon, then tap Jamai",Rect2(30,60,540,125),21)
    var about=Game.panel(Rect2(640,360,600,250)); add_child(about); Game.clabel(about,"ABOUT",Rect2(20,12,560,45),28,Color("#ffd45a")); Game.clabel(about,"Don't Angry Me! / Dhaka Couple Chaos\nAffectionate cartoon slapstick. No realistic injury.\nDeveloped by Yeamin Kabir",Rect2(30,65,540,130),22); Game.clabel(about,"Landscape Edition v2",Rect2(30,195,540,35),18,Color("#ff9ecb"))
    var reset=Game.button("RESET PROGRESS",Color("#7c3038"),Vector2(570,72),22); reset.position=Vector2(40,580); reset.pressed.connect(_reset); add_child(reset)
func _section(t:String,r:Rect2)->void: var p=Game.panel(r); add_child(p); Game.clabel(p,t,Rect2(0,12,r.size.x,45),28,Color("#ffd45a"))
func _toggle(t:String,y:float,key:String,icon:String)->Button:
    var b=Game.button("",Color("#39465e"),Vector2(510,82),24); b.position=Vector2(70,y); b.set_meta("key",key); b.set_meta("title",t); b.add_child(Game.icon_rect(icon,Rect2(12,10,62,62))); b.pressed.connect(_flip.bind(b)); add_child(b); _refresh_btn(b); return b
func _flip(b:Button)->void: var k:String=b.get_meta("key"); Game.data[k]=not bool(Game.data[k]); Game.save(); if k=="music": Game.refresh_music(); _refresh_btn(b)
func _refresh_btn(b:Button)->void: var k:String=b.get_meta("key"); b.text="          "+str(b.get_meta("title"))+": "+("ON" if bool(Game.data[k]) else "OFF")
func _reset()->void: Game.reset_progress(); Game.toast("Progress reset",Color.WHITE)
func ci_poke()->void: pass
