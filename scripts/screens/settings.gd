extends Control
var S:=Vector2.ZERO
var controls:Dictionary={}
func _ready()->void:
    S=get_viewport().get_visible_rect().size;size=S;_bg();Game.music("home");Game.top_bar(self,"SETTINGS",S)
    var a:=Game.panel(Rect2(35,120,585,520),Color(0.06,0.03,0.10,.88),28);add_child(a)
    var b:=Game.panel(Rect2(660,120,585,520),Color(0.06,0.03,0.10,.88),28);add_child(b)
    Game.clabel(a,"AUDIO & FEEDBACK",Rect2(20,14,545,45),29,Color("#ffd45a"))
    _switch(a,"MUSIC","music","icon_star",85);_switch(a,"SOUND EFFECTS","sfx","icon_bat",190);_switch(a,"VIBRATION","vibe","icon_heart",295)
    Game.clabel(a,"Changes save automatically",Rect2(30,425,525,35),18,Color(0.8,0.8,0.85),4)
    Game.clabel(b,"GAME & ABOUT",Rect2(20,14,545,45),29,Color("#ffd45a"))
    Game.clabel(b,"ESCAPE FROM BOU\nSwipe left/right • swipe up = jump • swipe down = slide\n\nEXCUSE ME, JAMAI!\nPick Juta, Jharu, Balish or Mosquito Bat, then tap Jamai\n\nCOUPLE KOMBAT\nFour large powers per character",Rect2(28,75,525,245),20,Color.WHITE,5)
    Game.clabel(b,"Don't Angry Me! • Landscape Edition v3\nDeveloped by Yeamin Kabir",Rect2(28,350,525,70),20,Color("#ff9ecb"),5)
    var reset:=Game.button("RESET PROGRESS",Color("#7b3039"),Vector2(500,62),20);reset.position=Vector2(42,437);reset.pressed.connect(_reset);b.add_child(reset)
func _bg()->void:
    var r:=TextureRect.new();r.texture=load("res://assets_landscape/bg_apartment.jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r)
func _switch(p:Control,title:String,key:String,icon:String,y:float)->void:
    var bt:=Game.button("",Color("#33475f"),Vector2(505,82),23);bt.position=Vector2(40,y);bt.set_meta("key",key);bt.set_meta("title",title);bt.add_child(Game.icon_rect(icon,Rect2(12,10,58,58)));bt.pressed.connect(_toggle.bind(bt));p.add_child(bt);controls[key]=bt;_refresh(bt)
func _toggle(bt:Button)->void:
    var k:String=bt.get_meta("key");Game.data[k]=not bool(Game.data[k]);Game.save();if k=="music":Game.refresh_music();Game.sfx("click");_refresh(bt)
func _refresh(bt:Button)->void:
    var k:String=bt.get_meta("key");bt.text="       "+str(bt.get_meta("title"))+"                         "+("ON" if bool(Game.data[k]) else "OFF")
func _reset()->void:Game.reset_progress();Game.toast("Progress reset",Color.WHITE)
func ci_poke()->void:pass
