extends Control
const LANE_OFF := [-1.0, 0.0, 1.0]
var S := Vector2.ZERO
var lane := 1
var lane_v := 0.0
var jump_t := 0.0
var slide_t := 0.0
var mistakes := 0
var clean_t := 0.0
var distance := 0.0
var speed := 17.0
var spawn_left := 12.0
var objects := []
var jam: Node2D
var bou: Node2D
var hud: Label
var press := Vector2.ZERO
var active := true

func _ready() -> void:
    S=get_viewport().get_visible_rect().size; size=S
    Game.music("run"); Game.add_bg(self,"landscape_street",S,.08); Game.top_bar(self,"ESCAPE FROM BOU",S)
    jam=Game.make_char("jamai","run",240); add_child(jam)
    bou=Game.make_char("bou","run",205); add_child(bou)
    hud=Game.clabel(self,"",Rect2(20,78,390,55),26,Game.C_GOLD,8)
    _place()
func _factor(d:float)->float: return 6.0/(d+6.0)
func _x(d:float,o:float)->float: return S.x*.5+o*_factor(d)*S.x*.34
func _y(d:float)->float: return S.y*.31+(S.y*.96-S.y*.31)*_factor(d)
func _process(dt:float)->void:
    if not active:return
    speed=minf(33.0,speed+dt*.22); distance+=speed*dt; clean_t+=dt
    jump_t=maxf(0.0,jump_t-dt); slide_t=maxf(0.0,slide_t-dt); lane_v=move_toward(lane_v,LANE_OFF[lane],dt*7.5)
    if clean_t>=7.0 and mistakes>0:
        clean_t=0; mistakes-=1; Game.toast("Clean run! Bou falls back",Color("#7dff8a"))
    spawn_left-=speed*dt
    if spawn_left<=0:
        _spawn(); spawn_left=randf_range(7,12)
    var keep:=[]
    for o in objects:
        o["d"]=float(o["d"])-speed*dt
        if not bool(o["done"]) and float(o["d"])<3.8 and float(o["d"])>2.3 and absf(float(o["lane"])-lane_v)<.42:
            _collide(o)
        if float(o["d"])>-2 and not bool(o["done"]):keep.append(o)
    objects=keep; hud.text="%d m     Mistakes %d / 3"%[int(distance),mistakes]; _place(); queue_redraw()
func _spawn()->void:
    var a=["ob_cng","ob_rickshaw","ob_bus","ob_barrier","ob_pothole","ob_puddle","ob_dog"]
    var k:String=a.pick_random(); objects.append({"kind":k,"lane":randi_range(0,2),"d":52.0,"done":false})
    if randf()<.4: objects.append({"kind":"ui_coin","lane":randi_range(0,2),"d":57.0,"done":false})
func _collide(o:Dictionary)->void:
    var k:String=o["kind"]
    if k=="ui_coin":o["done"]=true;Game.add_rewards(1);Game.sfx("coin");return
    var safe_jump:=k in ["ob_barrier","ob_pothole","ob_puddle","ob_dog"] and jump_t>.12
    var safe_slide:=k in ["ob_cng","ob_rickshaw","ob_bus"] and slide_t>.1
    if safe_jump or safe_slide:return
    o["done"]=true; mistakes+=1; clean_t=0; Game.sfx("hit"); Game.pose_then(jam,"hit",.35,"run"); Game.shake(self,12,.25)
    if mistakes>=3:_caught()
func _place()->void:
    var hop:=0.0
    if jump_t>0:
        var t:=1.0-jump_t/.78; hop=sin(t*PI)*135
    jam.position=Vector2(_x(3.0,lane_v),_y(3.0)-hop); jam.scale=Vector2(1,.62) if slide_t>0 else Vector2.ONE
    bou.position=Vector2(S.x*.5+(mistakes-1)*55,S.y+150-mistakes*55)
func _jump()->void:
    if jump_t<=0:jump_t=.78;slide_t=0;Game.set_pose(jam,"jump");Game.sfx("boing")
func _slide()->void:
    if slide_t<=0:slide_t=.68;Game.set_pose(jam,"slide");Game.sfx("whoosh")
func _gui_input(e)->void:
    if not(e is InputEventMouseButton):return
    if e.pressed:press=e.position;return
    var d:Vector2=e.position-press
    if absf(d.x)>45 and absf(d.x)>absf(d.y):lane=clampi(lane+(1 if d.x>0 else -1),0,2);Game.sfx("whoosh")
    elif d.y<-45:_jump()
    elif d.y>45:_slide()
func _draw()->void:
    for o in objects:
        var d:float=o["d"]
        if d<0:continue
        var f:=_factor(d); var p:=Vector2(_x(d,LANE_OFF[int(o["lane"])]),_y(d)); var tx=Game.tex(str(o["kind"]))
        if tx==null:continue
        var h:=clampf(360*f,34,285); var w:=h*tx.get_width()/float(tx.get_height()); draw_texture_rect(tx,Rect2(p.x-w*.5,p.y-h,w,h),false)
func _caught()->void:
    active=false; Game.set_pose(jam,"hit"); Game.set_pose(bou,"win"); Game.set_best("run",int(distance)); Game.report("run",int(distance))
    Game.result_panel(self,S,"CAUGHT!",["Distance %d m"%int(distance),"3 mistakes = Bou catches Jamai","7 seconds clean running pushes Bou back"],Game.goto.bind("escape"),false)
func ci_poke()->void:_spawn();_jump();_slide();mistakes=2;_caught()
