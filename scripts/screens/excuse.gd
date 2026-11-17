extends Control
const WEAPONS=[ ["JUTA","icon_slipper",1,0.18],["JHARU","icon_jharu",2,0.26],["BALISH","icon_pillow",1,0.12],["MOSHA BAT","icon_bat",3,0.34] ]
var S:=Vector2.ZERO; var bou:Node2D; var jam:Node2D; var weapon:=0; var streak:=0; var score:=0; var time_left:=60.0; var move_t:=1.3; var q:Array=[]; var qlabel:Label; var hud:Label; var wbtns:Array=[]; var active:=true
func _ready()->void:
 S=get_viewport().get_visible_rect().size; size=S; Game.music("home"); Game.add_bg(self,"bg_apartment",S,.12); Game.top_bar(self,"EXCUSE ME, JAMAI!",S)
 bou=Game.make_char("bou","idle",350); bou.position=Vector2(175,650); add_child(bou); jam=Game.make_char("jamai","idle",330); jam.position=Vector2(860,630); add_child(jam)
 var p=Game.panel(Rect2(280,105,750,120),Color(1,.96,.93,.96)); add_child(p); qlabel=Game.clabel(p,"",Rect2(20,5,710,110),24,Color("#47172e"),0)
 hud=Game.clabel(self,"",Rect2(1030,110,225,105),28,Color("#ffd45a"),8)
 for i in range(4): var w:Array=WEAPONS[i]; var b=Game.button("",Color("#633b7d"),Vector2(240,86),20); b.position=Vector2(255+i*250,610); b.add_child(Game.icon_rect(w[1],Rect2(10,10,65,65))); Game.clabel(b,w[0],Rect2(75,10,155,65),19,Color.WHITE,4); b.pressed.connect(_select.bind(i)); add_child(b); wbtns.append(b)
 _select(0); _question()
func _select(i:int)->void: weapon=i; for k in range(wbtns.size()):wbtns[k].modulate=Color.WHITE if k==i else Color(.62,.62,.7)
func _question()->void: q=Game.QUESTIONS.pick_random(); qlabel.text="BOU: %s\nJAMAI: %s"%[q[0],q[[1,4].pick_random()]]; Game.bubble(self,"Ami nirdosh!",Game.char_center(jam)+Vector2(0,-220),Color("#e3f2ff"),1.2,210)
func _process(d:float)->void:
 if not active:return
 time_left-=d; hud.text="%ds\nCOMBO x%d\nSCORE %d"%[int(ceil(maxf(time_left,0))),streak,score]; if time_left<=0:_finish();return
 move_t-=d; if move_t<=0:_move()
func _move()->void: move_t=randf_range(.8,1.5); var target=Vector2(randf_range(560,1100),randf_range(380,570)); var t=jam.create_tween(); t.tween_property(jam,"position",target,.3).set_trans(Tween.TRANS_QUAD); Game.set_flip(jam,target.x>jam.position.x); if randf()<.25:_question()
func _gui_input(e)->void:
 if not active or not(e is InputEventMouseButton) or not e.pressed:return
 if e.position.y>595:return
 if e.position.distance_to(Game.char_center(jam))<150:_hit()
 else: streak=0;Game.sfx("miss");Game.float_text(self,"MISS",e.position,Color.LIGHT_GRAY,30)
func _hit()->void:
 var w:Array=WEAPONS[weapon]; streak+=1; score+=int(w[2])+streak/5; Game.set_pose(bou,"attack"); Game.throw_prop(self,w[1],Game.char_center(bou),Game.char_center(jam),w[3],125); var t=create_tween();t.tween_interval(float(w[3]));t.tween_callback(_impact.bind(w)); if streak>=15:Game.unlock("excuse_15")
func _impact(w:Array)->void: Game.set_pose(jam,"hit");Game.sfx("zap" if weapon==3 else "bonk");Game.vibrate(25);Game.burst(self,Game.char_center(jam),Color("#fff49a"),10);Game.float_text(self,["BONK!","THAP!","DHUM!","PAK!"].pick_random(),Game.char_center(jam)+Vector2(0,-150),Color.WHITE,38); var t=create_tween();t.tween_interval(.35);t.tween_callback(Game.set_pose.bind(jam,"idle"));t.tween_callback(Game.set_pose.bind(bou,"idle"))
func _finish()->void: active=false;var taka=score*3;Game.add_rewards(taka,1 if streak>=10 else 0,1);Game.set_best("excuse",score);Game.report("excuse_streak",streak);Game.result_panel(self,S,"TIME!",["Score %d"%score,"Best combo x%d"%streak,"+%d Taka"%taka],Game.goto.bind("excuse"),true)
func ci_poke()->void:_hit()
