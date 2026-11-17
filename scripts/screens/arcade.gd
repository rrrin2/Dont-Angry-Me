extends Control
var S:=Vector2.ZERO;var state:="menu";var game:="";var score:=0;var timer:=30.0;var target:=Vector2.ZERO;var is_bou:=false;var jam:Node2D;var bird_y:=360.0;var vy:=0.0;var rings:Array=[];var ring_x:=1300.0;var ring_y:=360.0;var passed:=0;var tray_x:=640.0;var drops:Array=[];var spawn:=0.0;var hud:Label
func _ready()->void:S=get_viewport().get_visible_rect().size;size=S;Game.music("home");_menu()
func _clear()->void:for c in get_children():c.queue_free()
func _menu()->void:
 _clear();state="menu";Game.add_bg(self,"bg_rooftop",S,.5);Game.top_bar(self,"ARCADE",S)
 var games=[["mole","HIT-A-JAMAI","Tap Jamai pop-ups. Never tap Bou!","face_jamai_shocked","#9a3b62"],["flappy","FLAPPY JAMAI","Flap through rooftop rings to reach Bou","icon_heart","#2f86c4"],["cha","CHA CATCHER","Catch tea. Dodge flying slippers","icon_cha","#a7612a"]]
 for i in range(games.size()):var g:Array=games[i];var b=Game.tile(g[1],g[2],g[3],Color(g[4]),Vector2(380,250));b.position=Vector2(45+i*410,220);b.pressed.connect(_start.bind(g[0]));add_child(b)
 Game.clabel(self,"Three simple comedy mini-games",Rect2(0,510,S.x,50),26,Color("#ffd45a"),7)
func _start(g:String)->void:
 _clear();game=g;state="play";score=0;timer=30;Game.add_bg(self,"bg_rooftop" if g!="cha" else "bg_apartment",S,.25);Game.top_bar(self,"ARCADE • "+g.to_upper(),S);hud=Game.clabel(self,"",Rect2(30,105,300,60),28,Color("#ffd45a"),8)
 if g=="mole":_new_target()
 elif g=="flappy":jam=Game.make_char("jamai","run",170);jam.position=Vector2(250,bird_y);add_child(jam);_new_ring()
 else:jam=Game.make_char("jamai","idle",180);jam.position=Vector2(tray_x,680);add_child(jam)
func _process(d:float)->void:
 if state!="play":return
 timer-=d;hud.text="SCORE %d    %ds"%[score,int(ceil(maxf(timer,0)))];if timer<=0:_end();return
 if game=="flappy":vy+=780*d;bird_y+=vy*d;jam.position=Vector2(250,bird_y);ring_x-=360*d;if ring_x<150:score+=1;passed+=1;Game.sfx("coin");_new_ring();if abs(bird_y-ring_y)>95 and ring_x<310 and ring_x>190:_flap_crash();elif bird_y<120 or bird_y>690:_flap_crash()
 elif game=="cha":spawn-=d;if spawn<=0:spawn=.55;drops.append({"x":randf_range(120,1160),"y":120.0,"bad":randf()<.28});for o in drops:o["y"]+=330*d;if abs(float(o["x"])-tray_x)<85 and float(o["y"])>565 and float(o["y"])<650:score+=(-2 if o["bad"] else 1);o["y"]=900;Game.sfx("bonk" if o["bad"] else "coin")
 queue_redraw()
func _new_target()->void:target=Vector2(randf_range(130,1150),randf_range(230,610));is_bou=randf()<.22;queue_redraw()
func _new_ring()->void:ring_x=1320;ring_y=randf_range(220,560);Game.toast(["Bou is waiting...","She checked WhatsApp 👀","BRO... FLY FASTER!","Getting closer to wife..."].pick_random(),Color.WHITE)
func _gui_input(e)->void:
 if state!="play" or not(e is InputEventMouseButton) or not e.pressed:return
 if game=="mole" and e.position.distance_to(target)<85:if is_bou:score=maxi(0,score-3);Game.sfx("lose");Game.float_text(self,"DON'T HIT BOU!",target,Color("#ff5566"),28);else:score+=1;Game.sfx("bonk");Game.float_text(self,"BONK!",target,Color.WHITE,30);_new_target()
 elif game=="flappy":vy=-380;Game.sfx("boing")
 elif game=="cha":tray_x=clampf(e.position.x,100,1180);jam.position.x=tray_x
func _flap_crash()->void:Game.sfx("hit");bird_y=360;vy=0;score=maxi(0,score-1);_new_ring()
func _draw()->void:
 if state!="play":return
 if game=="mole":var t=Game.tex("face_bou_angry" if is_bou else "face_jamai_shocked");draw_texture_rect(t,Rect2(target-Vector2(75,75),Vector2(150,150)),false)
 elif game=="flappy":draw_arc(Vector2(ring_x,ring_y),105,0,TAU,50,Color("#ffd45a"),15);Game.clabel if false else null
 elif game=="cha":draw_rect(Rect2(tray_x-90,590,180,18),Color.LIGHT_GRAY);for o in drops:var t=Game.tex("icon_slipper" if o["bad"] else "icon_cha");draw_texture_rect(t,Rect2(float(o["x"])-40,float(o["y"])-40,80,80),false)
func _end()->void:state="done";var taka=score*5;Game.add_rewards(taka,1 if score>=10 else 0,0);Game.report("arcade",score);Game.result_panel(self,S,"ARCADE RESULT",["Score %d"%score,"+%d Taka"%taka],_start.bind(game),true)
func on_back()->bool:if state!="menu":_menu();return true;return false
func ci_poke()->void:_start("mole");_new_target()
