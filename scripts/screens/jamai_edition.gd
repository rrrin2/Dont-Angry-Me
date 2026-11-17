extends Control
const TOTAL:=8
var S:=Vector2.ZERO
var bou:Node2D
var jam:Node2D
var rag:=30.0
var suspicion:=20.0
var relationship:=60.0
var panic:=15.0
var round_no:=0
var question:Array=[]
var prompt:Label
var bars:Dictionary={}
var answer_buttons:Array=[]
var quick:Control
var finished:=false
func _ready()->void:
    S=get_viewport().get_visible_rect().size;size=S;_bg();Game.music("home");Game.top_bar(self,"JAMAI EDITION",S)
    bou=Game.make_char("bou","idle",330);bou.position=Vector2(175,675);add_child(bou)
    jam=Game.make_char("jamai","idle",315);jam.position=Vector2(1090,675);add_child(jam)
    var card:=Game.panel(Rect2(300,110,680,155),Color(1,.96,.93,.97),26);add_child(card);prompt=Game.clabel(card,"",Rect2(20,10,640,135),26,Color("#43142c"),0)
    _meter("RELATIONSHIP",Color("#ff5c8a"),relationship,305);_meter("RAG",Color("#e74c3c"),rag,345);_meter("SUSPICION",Color("#9b59b6"),suspicion,385);_meter("PANIC",Color("#f39c12"),panic,425)
    var actions=[["EXCUSE","#d87828"],["DEFEND","#2878b8"],["DISTRACT","#a84277"],["APOLOGISE","#33945c"]]
    for i in range(4):
        var a:Array=actions[i];var b:=Game.button(str(a[0]),Color(str(a[1])),Vector2(220,76),22);b.position=Vector2(300+i*230,560);b.pressed.connect(_choose.bind(i));add_child(b);answer_buttons.append(b)
    _next()
func _bg()->void:
    var r:=TextureRect.new();r.texture=load("res://assets_landscape/bg_apartment.jpg");r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;r.size=S;add_child(r)
func _meter(n:String,c:Color,v:float,y:float)->void:
    Game.clabel(self,n,Rect2(330,y,145,28),16,Color.WHITE,4);bars[n]=Game.bar(self,Rect2(480,y+4,440,20),c,v)
func _next()->void:
    if finished:return
    if round_no>=TOTAL or rag>=100 or relationship<=0:_finish();return
    round_no+=1;question=Game.QUESTIONS.pick_random();prompt.text="%d/%d   BOU: %s"%[round_no,TOTAL,str(question[0])];Game.set_pose(bou,"idle");Game.set_pose(jam,"idle")
    if round_no==3 or round_no==6:_quick_search()
func _choose(kind:int)->void:
    if quick:return
    Game.bubble(self,"JAMAI: "+str(question[kind+1]),Vector2(920,210),Color("#e3f2ff"),1.5,330)
    var good:=false
    if kind==0:rag+=randf_range(-4,14);suspicion+=11;panic-=2;good=rag<55
    elif kind==1:rag+=7;suspicion-=12;relationship+=3;panic+=4;good=suspicion<50
    elif kind==2:rag-=14;relationship+=8;suspicion+=4;panic-=7;good=true
    else:rag-=11;relationship+=5;suspicion-=3;panic-=10;good=true
    rag=clampf(rag,0,100);suspicion=clampf(suspicion,0,100);relationship=clampf(relationship,0,100);panic=clampf(panic,0,100);_update()
    if not good:
        Game.set_pose(bou,"attack");Game.throw_prop(self,"icon_slipper",Game.char_center(bou),Game.char_center(jam),.24,105);Game.sfx("bonk")
    else:Game.sfx("heal");Game.burst(self,Game.char_center(jam),Color("#ff9ecb"),8,"icon_heart")
    var tw:=create_tween();tw.tween_interval(1.55);tw.tween_callback(_next)
func _quick_search()->void:
    for b in answer_buttons:b.disabled=true
    quick=ColorRect.new();quick.color=Color(0,0,0,.66);quick.size=S;add_child(quick);Game.clabel(quick,"QUICK! FIND BOU'S CHARGER",Rect2(0,105,S.x,50),30,Color("#ffd45a"))
    var choices=[["SOFA",Vector2(230,285),false],["TABLE",Vector2(470,360),false],["BAG",Vector2(715,270),true],["TV CABINET",Vector2(955,365),false]]
    for c in choices:var b:=Game.button(str(c[0]),Color("#58416d"),Vector2(200,90),22);b.position=c[1];b.pressed.connect(_search.bind(bool(c[2])));quick.add_child(b)
func _search(ok:bool)->void:
    if ok:relationship+=8;rag-=8;Game.toast("FOUND IT! +Relationship",Color("#7dff8a"));Game.sfx("coin")
    else:panic+=10;rag+=5;Game.toast("Not there! Bou is watching...",Color("#ffb36a"));Game.sfx("miss")
    quick.queue_free();quick=null;for b in answer_buttons:b.disabled=false;_update()
func _update()->void:bars["RELATIONSHIP"].value=relationship;bars["RAG"].value=rag;bars["SUSPICION"].value=suspicion;bars["PANIC"].value=panic
func _finish()->void:
    if finished:return
    finished=true;var win:=rag<100 and relationship>0;var reward:=180 if win else 40;Game.add_rewards(reward,1 if win else 0,2 if win else 0);if win:Game.unlock("survivor");Game.report("survive")
    Game.result_panel(self,S,"CONVERSATION SURVIVED!" if win else "BOU WINS THE ARGUMENT!",["Relationship %d%%  •  Rag %d%%"%[int(relationship),int(rag)],"Suspicion %d%%  •  Panic %d%%"%[int(suspicion),int(panic)],"+%d Taka"%reward],Game.goto.bind("jamai"),win)
func ci_poke()->void:_choose(2)
