extends Control
const WEAPONS=[["JUTA","icon_slipper",1,.18],["JHARU","icon_jharu",2,.24],["BALISH","icon_pillow",1,.12],["MOSQUITO BAT","icon_bat",3,.30]]
var S:=Vector2.ZERO
var bou:Node2D
var jam:Node2D
var selected:=0
var streak:=0
var best_streak:=0
var score:=0
var seconds:=60.0
var move_wait:=1.2
var q:Array=[]
var qlabel:Label
var hud:Label
var weapon_buttons:Array=[]
var running:=true
func _ready()->void:
    S=get_viewport().get_visible_rect().size;size=S;_bg();Game.music("home");Game.top_bar(self,"EXCUSE ME, JAMAI!",S)
    bou=Game.make_char("bou","idle",330);bou.position=Vector2(170,680);add_child(bou)
    jam=Game.make_char("jamai","idle",310);jam.position=Vector2(850,655);add_child(jam)
    var p:=Game.panel(Rect2(290,110,710,112),Color(1,.96,.93,.97),24);add_child(p);qlabel=Game.clabel(p,"",Rect2(18,7,674,98),22,Color("#40142a"),0)
    hud=Game.clabel(self,"",Rect2(1010,108,245,105),25,Color("#ffd45a"),7)
    for i in range(4):
        var w:Array=WEAPONS[i];var b:=Game.button("",Color("#64407d"),Vector2(224,78),18);b.position=Vector2(300+i*235,615);b.add_child(Game.icon_rect(str(w[1]),Rect2(8,8,58,58)));Game.clabel(b,str(w[0]),Rect2(70,7,146,64),17,Color.WHITE,4);b.pressed.connect(_select.bind(i));add_child(b);weapon_buttons.append(b)
    _select(0);_question()
func _bg()->void:
    var r:=TextureRect.new();r.texture=load("res://assets_landscape/bg_apartment.jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r)
func _select(i:int)->void:selected=i;for k in range(weapon_buttons.size()):weapon_buttons[k].modulate=Color.WHITE if k==i else Color(.62,.62,.7)
func _question()->void:q=Game.QUESTIONS.pick_random();qlabel.text="BOU: %s\nJAMAI: %s"%[str(q[0]),str(q[[1,4].pick_random()])];Game.bubble(self,"Ami nirdosh!",Game.char_center(jam)+Vector2(0,-200),Color("#e3f2ff"),1.0,210)
func _process(d:float)->void:
    if not running:return
    seconds-=d;move_wait-=d;hud.text="%ds\nCOMBO x%d\nSCORE %d"%[int(ceil(maxf(seconds,0))),streak,score]
    if seconds<=0:_finish();return
    if move_wait<=0:_move()
func _move()->void:
    move_wait=randf_range(.75,1.4);var target:=Vector2(randf_range(570,1100),randf_range(350,560));var tw:=jam.create_tween();tw.tween_property(jam,"position",target,.28).set_trans(Tween.TRANS_QUAD);Game.set_flip(jam,target.x>jam.position.x);if randf()<.28:_question()
func _gui_input(e)->void:
    if not running or not(e is InputEventMouseButton) or not e.pressed:return
    if e.position.y>595:return
    if e.position.distance_to(Game.char_center(jam))<145:_hit()
    else:streak=0;Game.sfx("miss");Game.float_text(self,"MISS",e.position,Color.LIGHT_GRAY,28)
func _hit()->void:
    var w:Array=WEAPONS[selected];streak+=1;best_streak=maxi(best_streak,streak);score+=int(w[2])+streak/5;Game.set_pose(bou,"attack");Game.throw_prop(self,str(w[1]),Game.char_center(bou),Game.char_center(jam),float(w[3]),120)
    var tw:=create_tween();tw.tween_interval(float(w[3]));tw.tween_callback(_impact)
    if streak>=15:Game.unlock("excuse_15")
func _impact()->void:
    Game.set_pose(jam,"hit");Game.sfx("zap" if selected==3 else "bonk");Game.vibrate(25);Game.burst(self,Game.char_center(jam),Color("#fff49a"),9);Game.float_text(self,["BONK!","THAP!","DHUM!","PAK!"].pick_random(),Game.char_center(jam)+Vector2(0,-140),Color.WHITE,36)
    var tw:=create_tween();tw.tween_interval(.32);tw.tween_callback(Game.set_pose.bind(jam,"idle"));tw.tween_callback(Game.set_pose.bind(bou,"idle"))
func _finish()->void:
    running=false;var taka:=score*3;Game.add_rewards(taka,1 if best_streak>=10 else 0,1);Game.set_best("excuse",score);Game.report("excuse_streak",best_streak);Game.result_panel(self,S,"TIME!",["Score %d"%score,"Best combo x%d"%best_streak,"+%d Taka"%taka],Game.goto.bind("excuse"),true)
func ci_poke()->void:_hit()
