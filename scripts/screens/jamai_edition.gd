extends Control
const TOTAL:=8
var S:=Vector2.ZERO; var bou:Node2D; var jam:Node2D; var rag:=30.0; var sus:=20.0; var love:=60.0; var panic:=15.0; var round:=0; var q:Array=[]; var prompt:Label; var bars:Dictionary={}; var buttons:Array=[]; var quick_layer:Control; var done:=false
func _ready()->void:
 S=get_viewport().get_visible_rect().size; size=S; Game.music("home"); Game.add_bg(self,"bg_apartment",S,0.28); Game.top_bar(self,"JAMAI EDITION",S)
 bou=Game.make_char("bou","idle",355); bou.position=Vector2(210,630); add_child(bou); jam=Game.make_char("jamai","idle",335); jam.position=Vector2(1040,630); add_child(jam)
 var card=Game.panel(Rect2(330,115,620,180),Color(1,.96,.93,.97)); add_child(card); prompt=Game.clabel(card,"",Rect2(20,15,580,150),27,Color("#4b1830"),0)
 _meter("RELATIONSHIP",Color("#ff5c8a"),love,340); _meter("RAG",Color("#e74c3c"),rag,385); _meter("SUSPICION",Color("#9b59b6"),sus,430); _meter("PANIC",Color("#f39c12"),panic,475)
 var acts=[["EXCUSE","#d87828",0],["DEFEND","#2878b8",1],["DISTRACT","#af4276",2],["APOLOGISE","#33945c",3]]
 for i in range(4): var b=Game.button(acts[i][0],Color(acts[i][1]),Vector2(220,80),24); b.position=Vector2(315+i*235,570); b.pressed.connect(_choose.bind(acts[i][2])); add_child(b); buttons.append(b)
 _next()
func _meter(n:String,c:Color,v:float,y:float)->void: Game.clabel(self,n,Rect2(350,y,155,30),17,Color.WHITE,5); bars[n]=Game.bar(self,Rect2(505,y+4,420,24),c,v)
func _next()->void:
 if done:return
 if round>=TOTAL or rag>=100 or love<=0: _finish(); return
 round+=1; q=Game.QUESTIONS.pick_random(); prompt.text="%d/%d  BOU: %s"%[round,TOTAL,q[0]]; Game.set_pose(bou,"idle"); Game.set_pose(jam,"idle")
 if round in [3,6]: _search_event()
func _choose(k:int)->void:
 var text:String=str(q[k+1]); Game.bubble(self,"JAMAI: "+text,Vector2(980,245),Color("#e3f2ff"),1.7,330)
 var good:=false
 match k:
  0: rag+=randf_range(-5,15); sus+=12; panic-=3; good=rag<55
  1: rag+=8; sus-=13; love+=4; panic+=5; good=sus<50
  2: rag-=15; love+=8; sus+=5; panic-=8; good=true
  3: rag-=12; love+=5; sus-=4; panic-=10; good=true
 rag=clampf(rag,0,100); sus=clampf(sus,0,100); love=clampf(love,0,100); panic=clampf(panic,0,100); _update_bars()
 Game.set_pose(bou,"idle" if good else "attack"); if not good: Game.throw_prop(self,"icon_slipper",Game.char_center(bou),Game.char_center(jam),.28,110); Game.sfx("bonk")
 var t=create_tween(); t.tween_interval(1.8); t.tween_callback(_next)
func _search_event()->void:
 for b in buttons:b.disabled=true
 quick_layer=ColorRect.new(); quick_layer.color=Color(0,0,0,.62); quick_layer.size=S; add_child(quick_layer); Game.clabel(quick_layer,"QUICK! FIND BOU'S CHARGER",Rect2(0,95,S.x,60),34,Color("#ffd45a"))
 var objects=[["SOFA",Vector2(280,330),false],["TABLE",Vector2(515,270),false],["BAG",Vector2(760,390),true],["TV",Vector2(990,260),false]]
 for o in objects: var b=Game.button(o[0],Color("#56406b"),Vector2(180,100),25); b.position=o[1]; b.pressed.connect(_search_pick.bind(bool(o[2]))); quick_layer.add_child(b)
func _search_pick(ok:bool)->void:
 if ok: love+=8; rag-=8; Game.toast("FOUND IT! +Relationship",Color("#7dff8a")); Game.sfx("coin")
 else: panic+=10; rag+=5; Game.toast("Not there! Bou is watching...",Color("#ffad66")); Game.sfx("miss")
 if quick_layer: quick_layer.queue_free(); quick_layer=null
 for b in buttons:b.disabled=false
 _update_bars()
func _update_bars()->void: bars["RELATIONSHIP"].value=love; bars["RAG"].value=rag; bars["SUSPICION"].value=sus; bars["PANIC"].value=panic
func _finish()->void:
 if done:return
 done=true; var win:=rag<100 and love>0; var reward:=180 if win else 40; Game.add_rewards(reward,1 if win else 0,2 if win else 0); if win:Game.unlock("survivor");Game.report("survive")
 Game.result_panel(self,S,"SURVIVED THE CONVERSATION!" if win else "BOU WINS THE ARGUMENT!",["Relationship %d%%   Rag %d%%"%[int(love),int(rag)],"Suspicion %d%%   Panic %d%%"%[int(sus),int(panic)],"+%d Taka"%reward],Game.goto.bind("jamai"),win)
func ci_poke()->void:_choose(2)
