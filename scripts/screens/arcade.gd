extends Control
var S:=Vector2.ZERO
var state:="menu"
var game:=""
var score:=0
var seconds:=30.0
var target:=Vector2.ZERO
var target_is_bou:=false
var jam:Node2D
var bird_y:=350.0
var velocity:=0.0
var ring_x:=1300.0
var ring_y:=360.0
var tray_x:=640.0
var drops:Array=[]
var spawn_t:=0.0
var hud:Label
func _ready()->void:S=get_viewport().get_visible_rect().size;size=S;Game.music("home");_menu()
func _clear()->void:for c in get_children():c.queue_free()
func _menu()->void:
    _clear();state="menu";_bg("bg_rooftop",.5);Game.top_bar(self,"ARCADE",S)
    var games=[["mole","HIT-A-JAMAI","Tap Jamai. Never tap Bou!","face_jamai_shocked","#9a3b62"],["flappy","FLAPPY JAMAI","Flap through rings to reach Bou","icon_heart","#2f86c4"],["cha","CHA CATCHER","Catch tea, dodge slippers","icon_cha","#a7612a"]]
    for i in range(3):var g:Array=games[i];var b:=Game.tile(str(g[1]),str(g[2]),str(g[3]),Color(str(g[4])),Vector2(380,255));b.position=Vector2(45+i*410,205);b.pressed.connect(_start.bind(str(g[0])));add_child(b)
func _bg(n:String,dim:float)->void:var r:=TextureRect.new();r.texture=load("res://assets_landscape/"+n+".jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r);var c:=ColorRect.new();c.color=Color(0,0,0,dim);c.size=S;c.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(c)
func _start(g:String)->void:
    _clear();game=g;state="play";score=0;seconds=30;drops.clear();spawn_t=0;_bg("bg_apartment" if g=="cha" else "bg_rooftop",.20);Game.top_bar(self,"ARCADE • "+g.to_upper(),S);hud=Game.clabel(self,"",Rect2(22,105,300,50),25,Color("#ffd45a"),7)
    if g=="mole":_new_target()
    elif g=="flappy":bird_y=350;velocity=0;jam=Game.make_char("jamai","run",160);jam.position=Vector2(230,bird_y);add_child(jam);_new_ring()
    else:tray_x=640;jam=Game.make_char("jamai","idle",170);jam.position=Vector2(tray_x,700);add_child(jam)
func _process(d:float)->void:
    if state!="play":return
    seconds-=d;hud.text="SCORE %d    %ds"%[score,int(ceil(maxf(seconds,0)))];if seconds<=0:_end();return
    if game=="flappy":
        velocity+=760*d;bird_y+=velocity*d;jam.position=Vector2(230,bird_y);ring_x-=340*d
        if ring_x<120:score+=1;Game.sfx("coin");_new_ring()
        if ring_x>175 and ring_x<290 and absf(bird_y-ring_y)>110:_flap_crash()
        if bird_y<100 or bird_y>705:_flap_crash()
    elif game=="cha":
        spawn_t-=d
        if spawn_t<=0:spawn_t=.55;drops.append({"x":randf_range(100,1180),"y":120.0,"bad":randf()<.28})
        for o in drops:
            o["y"]=float(o["y"])+320*d
            if absf(float(o["x"])-tray_x)<82 and float(o["y"])>540 and float(o["y"])<620:score+=(-2 if bool(o["bad"]) else 1);o["y"]=900.0;Game.sfx("bonk" if bool(o["bad"]) else "coin")
    queue_redraw()
func _new_target()->void:target=Vector2(randf_range(140,1140),randf_range(210,610));target_is_bou=randf()<.22;queue_redraw()
func _new_ring()->void:ring_x=1300;ring_y=randf_range(215,555);Game.toast(["Bou is waiting...","She checked WhatsApp...","BRO... FLY FASTER!","Getting closer to wife..."].pick_random(),Color.WHITE)
func _gui_input(e)->void:
    if state!="play" or not(e is InputEventMouseButton) or not e.pressed:return
    if game=="mole" and e.position.distance_to(target)<88:
        if target_is_bou:score=maxi(0,score-3);Game.sfx("lose");Game.float_text(self,"DON'T HIT BOU!",target,Color("#ff5566"),28)
        else:score+=1;Game.sfx("bonk");Game.float_text(self,"BONK!",target,Color.WHITE,30)
        _new_target()
    elif game=="flappy":velocity=-360;Game.sfx("boing")
    elif game=="cha":tray_x=clampf(e.position.x,100,1180);jam.position.x=tray_x
func _flap_crash()->void:Game.sfx("hit");bird_y=350;velocity=0;score=maxi(0,score-1);_new_ring()
func _draw()->void:
    if state!="play":return
    if game=="mole":var t:=Game.tex("face_bou_angry" if target_is_bou else "face_jamai_shocked");draw_texture_rect(t,Rect2(target-Vector2(75,75),Vector2(150,150)),false)
    elif game=="flappy":draw_arc(Vector2(ring_x,ring_y),105,0,TAU,64,Color("#ffd45a"),15)
    elif game=="cha":draw_rect(Rect2(tray_x-90,575,180,18),Color.LIGHT_GRAY);for o in drops:var t:=Game.tex("icon_slipper" if bool(o["bad"]) else "icon_cha");draw_texture_rect(t,Rect2(float(o["x"])-38,float(o["y"])-38,76,76),false)
func _end()->void:state="done";var taka:=maxi(0,score)*5;Game.add_rewards(taka,1 if score>=10 else 0,0);Game.report("arcade",score);Game.result_panel(self,S,"ARCADE RESULT",["Score %d"%score,"+%d Taka"%taka],_start.bind(game),true)
func on_back()->bool:if state!="menu":_menu();return true;return false
func ci_poke()->void:_start("mole");_new_target()
