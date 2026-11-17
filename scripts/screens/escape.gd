extends Control
var S:=Vector2.ZERO; var jam:Node2D; var bou:Node2D; var lane:=1; var mistakes:=0; var clean:=0.0; var dist:=0.0; var speed:=420.0; var obstacle_y:=180.0; var obstacle_lane:=1; var obstacle_kind:="CNG"; var jump_phase:=0.0; var sliding:=0.0; var caught:=false; var press:=Vector2.ZERO; var hud:Label; var chase:ProgressBar
func _ready()->void:
 S=get_viewport().get_visible_rect().size;size=S;Game.music("run");Game.add_bg(self,"bg_street",S,0.03);Game.top_bar(self,"ESCAPE FROM BOU",S)
 jam=Game.make_char("jamai","run",260);add_child(jam);bou=Game.make_char("bou","run",210);add_child(bou);hud=Game.clabel(self,"",Rect2(20,105,300,80),28,Color("#ffd45a"),8);Game.clabel(self,"BOU CHASE",Rect2(930,112,130,30),17,Color.WHITE,4);chase=Game.bar(self,Rect2(1055,117,200,22),Color("#e74c3c"),15);_spawn()
func _process(d:float)->void:
 if caught:return
 dist+=speed*d/10; clean+=d; if clean>=5.0: clean=0; mistakes=maxi(0,mistakes-1);Game.float_text(self,"CLEAN RUN! Bou falls back",Vector2(640,210),Color("#7dff8a"),28)
 obstacle_y+=speed*d; if obstacle_y>S.y+100:_spawn()
 jump_phase=maxf(0,jump_phase-d);sliding=maxf(0,sliding-d);_place();hud.text="%d m\nMistakes %d / 3"%[int(dist),mistakes];chase.value=15+mistakes*28
 if obstacle_y>510 and obstacle_y<650 and obstacle_lane==lane:_check_obstacle()
func _place()->void:
 var xs=[475.0,640.0,805.0];var hop=0.0;if jump_phase>0:var t=1.0-jump_phase/.85;hop=sin(t*PI)*150
 jam.position=Vector2(xs[lane],625-hop);jam.scale=Vector2(1,.58) if sliding>0 else Vector2.ONE;bou.position=Vector2(360+mistakes*55,650)
func _spawn()->void: obstacle_y=170;obstacle_lane=randi_range(0,2);obstacle_kind=["CNG","RICKSHAW","POTHOLE","BARRIER","TEA CART"].pick_random();queue_redraw()
func _check_obstacle()->void:
 var low:=obstacle_kind in ["POTHOLE","BARRIER"];var high:=obstacle_kind=="TEA CART";if low and jump_phase>0:return;if high and sliding>0:return;_mistake();_spawn()
func _mistake()->void:mistakes+=1;clean=0;Game.sfx("hit");Game.vibrate(50);Game.shake(self,15,.3);Game.set_pose(jam,"hit");var t=create_tween();t.tween_interval(.35);t.tween_callback(Game.set_pose.bind(jam,"run"));if mistakes>=3:_finish()
func _finish()->void:
 caught=true;Game.set_pose(jam,"hit");Game.set_pose(bou,"attack");Game.float_text(self,"CAUGHT!",Vector2(640,300),Color("#ff5566"),70);var m=int(dist);Game.add_rewards(m/12,1 if m>=1000 else 0,0);Game.set_best("run",m);Game.report("run",m);var t=create_tween();t.tween_interval(1);t.tween_callback(Game.result_panel.bind(self,S,"BOU CAUGHT JAMAI!",["Distance %d m"%m,"3 mistakes = caught","Clean running pushes Bou back"],Game.goto.bind("escape"),false))
func _gui_input(e)->void:
 if not(e is InputEventMouseButton):return
 if e.pressed:press=e.position;return
 var d:Vector2=e.position-press;if abs(d.x)>50 and abs(d.x)>abs(d.y):lane=clampi(lane+(1 if d.x>0 else -1),0,2);Game.sfx("whoosh")
 elif d.y < -50 and jump_phase<=0:jump_phase=.85;Game.sfx("boing")
 elif d.y > 50 and sliding<=0:sliding=.7;Game.sfx("whoosh")
func _draw()->void:
 var xs=[475.0,640.0,805.0];var x=xs[obstacle_lane];var scale=clampf((obstacle_y-120)/500,.25,1.1);x=640+(x-640)*scale
 if obstacle_kind=="CNG":_cng(Vector2(x,obstacle_y),scale)
 elif obstacle_kind=="RICKSHAW":_rickshaw(Vector2(x,obstacle_y),scale)
 elif obstacle_kind=="POTHOLE":draw_set_transform(Vector2(x,obstacle_y),0,Vector2(1,.28));draw_circle(Vector2.ZERO,70*scale,Color("#271d1b"));draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
 elif obstacle_kind=="BARRIER":draw_rect(Rect2(x-75*scale,obstacle_y-45*scale,150*scale,55*scale),Color("#e67e22"));draw_line(Vector2(x-65*scale,obstacle_y-35*scale),Vector2(x+65*scale,obstacle_y),Color.WHITE,12*scale)
 else:draw_rect(Rect2(x-70*scale,obstacle_y-120*scale,140*scale,125*scale),Color("#8b5a2b"));draw_circle(Vector2(x,obstacle_y-155*scale),75*scale,Color("#d84435"))
func _cng(p:Vector2,s:float)->void:
 var body=Rect2(p.x-70*s,p.y-120*s,140*s,120*s);draw_rect(body,Color("#168b43"));draw_rect(Rect2(p.x-58*s,p.y-108*s,116*s,42*s),Color("#9ad9dd"));draw_rect(Rect2(p.x-71*s,p.y-130*s,142*s,25*s),Color("#24262b"));draw_circle(Vector2(p.x-45*s,p.y),24*s,Color("#151515"));draw_circle(Vector2(p.x+45*s,p.y),24*s,Color("#151515"));draw_rect(Rect2(p.x-55*s,p.y-55*s,22*s,15*s),Color("#ffb229"));draw_rect(Rect2(p.x+33*s,p.y-55*s,22*s,15*s),Color("#ffb229"))
func _rickshaw(p:Vector2,s:float)->void:draw_circle(Vector2(p.x-55*s,p.y),28*s,Color("#202020"));draw_circle(Vector2(p.x+55*s,p.y),28*s,Color("#202020"));draw_rect(Rect2(p.x-65*s,p.y-95*s,130*s,75*s),Color("#d74658"));draw_circle(Vector2(p.x,p.y-105*s),65*s,Color("#2876b2"));draw_circle(Vector2(p.x,p.y-105*s),45*s,Color("#f2c84b"))
func ci_poke()->void:_mistake();jump_phase=.8;sliding=.6
