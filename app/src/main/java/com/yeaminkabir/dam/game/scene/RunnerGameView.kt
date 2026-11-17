package com.yeaminkabir.dam.game.scene
import android.content.Context
import android.graphics.*
import android.view.MotionEvent
import com.yeaminkabir.dam.game.core.*
import kotlin.math.*
import kotlin.random.Random
class RunnerGameView(ctx:Context,val exit:()->Unit):GameView(ctx){
 data class Ob(var lane:Int,var y:Float,var type:Int,var hit:Boolean=false)
 data class Pick(var lane:Int,var y:Float,var type:Int,var got:Boolean=false)
 var lane=1;var jump=0f;var slide=0f;var speed=440f;var distance=0f;var score=0;var combo=0;var bouGap=100f;var gameOver=false;var spawn=0f;var pickSpawn=1.3f;var shield=0f;var magnet=0f;var cha=0
 val obs=mutableListOf<Ob>();val picks=mutableListOf<Pick>();var msg="Bhaag Jamai, bhaag!"
 fun lx(i:Int)=W*(.23f+i*.27f)
 override fun update(dt:Float){if(gameOver)return;distance+=speed*dt*.045f;speed=(speed+5f*dt).coerceAtMost(850f);bouGap=(bouGap-.55f*dt).coerceAtLeast(0f);spawn-=dt;pickSpawn-=dt;jump=(jump-dt).coerceAtLeast(0f);slide=(slide-dt).coerceAtLeast(0f);shield=(shield-dt).coerceAtLeast(0f);magnet=(magnet-dt).coerceAtLeast(0f)
  if(spawn<=0){obs+=Ob(Random.nextInt(3),-120f,Random.nextInt(5));spawn=Random.nextDouble(.55,1.05).toFloat()*(520f/speed).coerceAtLeast(.55f)}
  if(pickSpawn<=0){picks+=Pick(Random.nextInt(3),-50f,if(Random.nextInt(9)==0)Random.nextInt(1,4) else 0);pickSpawn=Random.nextDouble(.65,1.3).toFloat()}
  obs.forEach{it.y+=speed*dt};picks.forEach{it.y+=speed*dt};val py=H*.76f
  obs.filter{!it.hit&&it.lane==lane&&abs(it.y-py)<82}.forEach{ o->val avoided=(o.type==3&&jump>0)||(o.type==4&&slide>0);if(!avoided){o.hit=true;if(shield>0){shield=0f;msg="BALISH SHIELD saved you!";Sfx.beep(700,80)}else{bouGap-=24;combo=0;msg=listOf("CNG surprise!","Pothole! Dhaka says hello.","Rickshaw mama: side den!","Bou is getting closer!").random();Sfx.beep(180,120)}}else{combo++;score+=25*combo}}
  picks.filter{!it.got && ((it.lane==lane&&abs(it.y-py)<90)||magnet>0&&abs(it.y-py)<155)}.forEach{it.got=true;when(it.type){0->{score+=10;combo++};1->{cha++;speed=(speed+80).coerceAtMost(900f);msg="CHA BOOST! ☕"};2->{shield=6f;msg="BALISH SHIELD!"};3->{magnet=7f;msg="Taka Magnet!"}};Sfx.beep(820,45)}
  obs.removeAll{it.y>H+160};picks.removeAll{it.y>H+100};if(bouGap<=0){gameOver=true;msg="CAUGHT! Ultimate Sorry recommended."}}
 override fun render(c:Canvas){bg(c,Color.rgb(244,173,91),Color.rgb(33,112,120));p.color=Color.rgb(50,53,55);c.drawRect(W*.09f,H*.18f,W*.91f,H,p);p.color=Color.WHITE;for(i in 1..2)c.drawRect(W*(.095f+i*.27f),H*.18f,W*(.105f+i*.27f),H,p)
  text(c,"ESCAPE FROM BOU",W/2,61f,38f);text(c,"${distance.toInt()}m   SCORE $score   x$combo",W/2,105f,22f);text(c,"BOU DISTANCE ${bouGap.toInt()}%",W/2,145f,20f,if(bouGap<35)Color.RED else Color.WHITE)
  obs.forEach{o->val names=listOf("🛺","CNG","BUS","BARRIER","LINE");p.color=listOf(Color.rgb(30,145,105),Color.rgb(20,132,92),Color.rgb(195,55,52),Color.rgb(234,147,38),Color.rgb(160,110,80))[o.type];c.drawRoundRect(lx(o.lane)-48,o.y-45,lx(o.lane)+48,o.y+45,20f,20f,p);text(c,names[o.type],lx(o.lane),o.y+9,18f)}
  picks.filter{!it.got}.forEach{p.color=if(it.type==0)Color.rgb(250,196,52) else Color.rgb(93,210,210);c.drawCircle(lx(it.lane),it.y,23f,p)}
  val py=H*.76f-(if(jump>0)sin((1-jump.coerceAtMost(.7f)/.7f)*Math.PI).toFloat()*150 else 0f);p.color=Color.rgb(22,112,119);c.drawRoundRect(lx(lane)-34,py-55,lx(lane)+34,py+55,24f,24f,p);text(c,"J",lx(lane),py+9,30f)
  text(c,msg,W/2,H-205f,22f);button(c,"◀",35f,H-150f,145f,100f,Color.rgb(7,30,37));button(c,"JUMP",195f,H-150f,145f,100f,Color.rgb(220,145,39));button(c,"SLIDE",355f,H-150f,145f,100f,Color.rgb(125,72,150));button(c,"▶",515f,H-150f,145f,100f,Color.rgb(7,30,37));button(c,"BACK",W-125,18f,100f,62f,Color.rgb(7,30,37));if(gameOver){p.color=Color.argb(210,7,30,37);c.drawRoundRect(50f,H*.35f,W-50,H*.62f,35f,35f,p);text(c,"CAUGHT!",W/2,H*.43f,48f,Color.rgb(255,190,64));text(c,"Distance ${distance.toInt()}m • Score $score",W/2,H*.49f,25f);button(c,"REMATCH",W/2-140,H*.53f,280f,90f,Color.rgb(232,79,85))}}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<95){exit();return true};if(gameOver){if(e.y in H*.53f..H*.64f){reset()};return true};if(e.y>H-180){when{e.x<190->lane=(lane-1).coerceAtLeast(0);e.x<350->jump=.7f;e.x<510->slide=.65f;else->lane=(lane+1).coerceAtMost(2)}};return true}
 fun reset(){lane=1;jump=0f;slide=0f;speed=440f;distance=0f;score=0;combo=0;bouGap=100f;gameOver=false;obs.clear();picks.clear();msg="Round 2. Bou remembers everything."}
}
