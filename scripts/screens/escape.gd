extends Control
var S:=Vector2.ZERO
var jam:Node2D
var bou:Node2D
var lane:=1
var mistakes:=0
var clean_time:=0.0
var distance_m:=0.0
var obstacle_y:=155.0
var obstacle_lane:=1
var obstacle_kind:="CNG"
var jump_t:=0.0
var slide_t:=0.0
var press:=Vector2.ZERO
var ended:=false
var hud:Label
var chase:ProgressBar
const LANES=[475.0,640.0,805.0]
func _ready()->void:
    S=get_viewport().get_visible_rect().size;size=S;_bg();Game.music("run");Game.top_bar(self,"ESCAPE FROM BOU",S)
    jam=Game.make_char("jamai","run",250);add_child(jam);bou=Game.make_char("bou","run",195);add_child(bou)
    hud=Game.clabel(self,"",Rect2(20,105,280,80),26,Color("#ffd45a"),7);Game.clabel(self,"BOU CHASE",Rect2(930,108,120,30),16,Color.WHITE,4);chase=Game.bar(self,Rect2(1045,113,200,22),Color("#e74c3c"),15);_spawn()
func _bg()->void:
    var r:=TextureRect.new();r.texture=load("res://assets_landscape/bg_street.jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r)
func _process(d:float)->void:
    if ended:return
    distance_m+=42*d;clean_time+=d;obstacle_y+=310*d;jump_t=maxf(0,jump_t-d);slide_t=maxf(0,slide_t-d)
    if clean_time>=7 and mistakes>0:clean_time=0;mistakes-=1;Game.toast("Clean run! Bou falls back",Color("#7dff8a"))
    if obstacle_y>S.y+90:_spawn()
    var hop:=0.0
    if jump_t>0:var phase:=1.0-jump_t/.9;hop=sin(phase*PI)*150
    jam.position=Vector2(LANES[lane],650-hop);jam.scale=Vector2(1,.58) if slide_t>0 else Vector2.ONE;bou.position=Vector2(335+mistakes*58,665);chase.value=15+mistakes*28;hud.text="%d m\nMistakes %d / 3"%[int(distance_m),mistakes]
    if obstacle_y>500 and obstacle_y<640 and obstacle_lane==lane:_collision()
    queue_redraw()
func _spawn()->void:obstacle_y=150;obstacle_lane=randi_range(0,2);obstacle_kind=["CNG","RICKSHAW","POTHOLE","BARRIER","TEA CART"].pick_random()
func _collision()->void:
    var needs_jump:=obstacle_kind=="POTHOLE" or obstacle_kind=="BARRIER";var needs_slide:=obstacle_kind=="TEA CART"
    if needs_jump and jump_t>0.22:return
    if needs_slide and slide_t>0:return
    mistakes+=1;clean_time=0;Game.sfx("hit");Game.vibrate(50);Game.shake(self,12,.25);Game.set_pose(jam,"hit");var tw:=create_tween();tw.tween_interval(.35);tw.tween_callback(Game.set_pose.bind(jam,"run"));_spawn();if mistakes>=3:_finish()
func _finish()->void:
    ended=true;Game.set_pose(jam,"hit");Game.set_pose(bou,"attack");var m:=int(distance_m);Game.add_rewards(m/12,1 if m>=1000 else 0,0);Game.set_best("run",m);Game.report("run",m);Game.float_text(self,"CAUGHT!",Vector2(640,270),Color("#ff5566"),64);var tw:=create_tween();tw.tween_interval(.9);tw.tween_callback(Game.result_panel.bind(self,S,"BOU CAUGHT JAMAI!",["Distance %d m"%m,"Exactly 3 mistakes = caught","7 seconds clean running pushes Bou back"],Game.goto.bind("escape"),false))
func _gui_input(e)->void:
    if ended or not(e is InputEventMouseButton):return
    if e.pressed:press=e.position;return
    var d:Vector2=e.position-press
    if absf(d.x)>55 and absf(d.x)>absf(d.y):lane=clampi(lane+(1 if d.x>0 else -1),0,2);Game.sfx("whoosh")
    elif d.y<-55 and jump_t<=0:jump_t=.9;Game.sfx("boing")
    elif d.y>55 and slide_t<=0:slide_t=.72;Game.sfx("whoosh")
func _draw()->void:
    var x:float=LANES[obstacle_lane];var sc:=clampf((obstacle_y-100)/520,.22,1.05);x=640+(x-640)*sc
    if obstacle_kind=="CNG":_cng(Vector2(x,obstacle_y),sc)
    elif obstacle_kind=="RICKSHAW":_rickshaw(Vector2(x,obstacle_y),sc)
    elif obstacle_kind=="POTHOLE":draw_set_transform(Vector2(x,obstacle_y),0,Vector2(1,.25));draw_circle(Vector2.ZERO,65*sc,Color("#291f1b"));draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    elif obstacle_kind=="BARRIER":draw_rect(Rect2(x-70*sc,obstacle_y-45*sc,140*sc,50*sc),Color("#e67e22"));draw_line(Vector2(x-60*sc,obstacle_y-35*sc),Vector2(x+60*sc,obstacle_y-2*sc),Color.WHITE,10*sc)
    else:draw_rect(Rect2(x-70*sc,obstacle_y-120*sc,140*sc,120*sc),Color("#8b5a2b"));draw_circle(Vector2(x,obstacle_y-145*sc),70*sc,Color("#d84435"))
func _cng(p:Vector2,s:float)->void:
    draw_colored_polygon(PackedVector2Array([p+Vector2(-72,-115)*s,p+Vector2(-58,-145)*s,p+Vector2(58,-145)*s,p+Vector2(72,-115)*s,p+Vector2(72,0)*s,p+Vector2(-72,0)*s]),Color("#159148"));draw_rect(Rect2(p.x-53*s,p.y-127*s,106*s,52*s),Color("#8bcbd5"));draw_rect(Rect2(p.x-62*s,p.y-151*s,124*s,18*s),Color("#20252a"));draw_circle(p+Vector2(-45,0)*s,22*s,Color("#111111"));draw_circle(p+Vector2(45,0)*s,22*s,Color("#111111"));draw_circle(p+Vector2(-45,0)*s,9*s,Color("#aaaaaa"));draw_circle(p+Vector2(45,0)*s,9*s,Color("#aaaaaa"))
func _rickshaw(p:Vector2,s:float)->void:
    draw_circle(p+Vector2(-55,0)*s,28*s,Color("#161616"));draw_circle(p+Vector2(55,0)*s,28*s,Color("#161616"));draw_rect(Rect2(p.x-62*s,p.y-88*s,124*s,72*s),Color("#d74658"));draw_circle(p+Vector2(0,-96)*s,58*s,Color("#2876b2"));draw_circle(p+Vector2(0,-96)*s,40*s,Color("#f3c848"));draw_circle(p+Vector2(0,-96)*s,20*s,Color("#ea5674"))
func ci_poke()->void:_collision();jump_t=.8;slide_t=.6
