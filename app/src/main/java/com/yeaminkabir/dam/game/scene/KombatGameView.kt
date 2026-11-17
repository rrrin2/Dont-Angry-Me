package com.yeaminkabir.dam.game.scene
import android.content.Context
import android.graphics.*
import android.view.MotionEvent
import com.yeaminkabir.dam.game.core.*
import kotlin.math.*
import kotlin.random.Random
class KombatGameView(ctx:Context,val exit:()->Unit):GameView(ctx){
 val bou=Actor(165f,760f,Color.rgb(233,76,87),"BOU"); val jamai=Actor(565f,760f,Color.rgb(20,111,119),"JAMAI")
 var bouHp=100;var jamaiHp=100;var bouCd=0f;var jamaiCd=0f;var shield=0f;var roundOver=false;var particles=0f;var commentary="Dhaka Couple Kombat. Keep it cartoon!";var winsB=0;var winsJ=0
 override fun update(dt:Float){bouCd=(bouCd-dt).coerceAtLeast(0f);jamaiCd=(jamaiCd-dt).coerceAtLeast(0f);shield=(shield-dt).coerceAtLeast(0f);particles=(particles-dt).coerceAtLeast(0f);bou.step(dt,W,H);jamai.step(dt,W,H);bou.vx*=.9f;jamai.vx*=.9f}
 fun damageJamai(n:Int,name:String){if(roundOver||bouCd>0)return;bouCd=.45f;jamaiHp=(jamaiHp-n).coerceAtLeast(0);jamai.flash=.14f;jamai.vx=380f;particles=.35f;commentary=listOf("$name lands!","Jamai: Appeal korte chai!","Crowd: OHHH!","Rag meter rising!").random();Sfx.beep(330+n*8,70);check()}
 fun damageBou(n:Int,name:String){if(roundOver||jamaiCd>0)return;jamaiCd=.48f;val d=if(shield>0){shield=0f;0}else n;bouHp=(bouHp-d).coerceAtLeast(0);bou.flash=.14f;bou.vx=-350f;particles=.35f;commentary=if(d==0)"BALISH SHIELD BLOCK!" else listOf("$name connects!","Flower distraction is somehow working!","Bou: Eta foul!","Ultimate survival instinct!").random();Sfx.beep(if(d==0)800 else 460+n*6,70);check()}
 fun check(){if(jamaiHp<=0){roundOver=true;winsB++;commentary="BOU WINS! Jamai activates emergency sorry 🙏"};if(bouHp<=0){roundOver=true;winsJ++;commentary="JAMAI SURVIVES! Relationship saved. For now. ❤️"}}
 fun reset(){bouHp=100;jamaiHp=100;roundOver=false;commentary="REMATCH! Previous argument has been archived.";bou.x=165f;jamai.x=565f}
 override fun render(c:Canvas){bg(c,Color.rgb(242,143,77),Color.rgb(30,87,101));text(c,"COUPLE KOMBAT",W/2,58f,38f);text(c,"BOU $winsB   •   JAMAI $winsJ",W/2,94f,19f)
  p.color=Color.DKGRAY;c.drawRoundRect(30f,112f,W*.46f,142f,12f,12f,p);p.color=Color.rgb(235,77,86);c.drawRoundRect(30f,112f,30f+(W*.46f-30f)*bouHp/100f,142f,12f,12f,p);p.color=Color.DKGRAY;c.drawRoundRect(W*.54f,112f,W-30,142f,12f,12f,p);p.color=Color.rgb(20,164,140);c.drawRoundRect(W*.54f,112f,W*.54f+(W-30-W*.54f)*jamaiHp/100f,142f,12f,12f,p)
  p.color=Color.rgb(91,52,40);c.drawRect(0f,H*.57f,W,H*.83f,p);for(i in 0..5){p.color=if(i%2==0)Color.rgb(25,116,121) else Color.rgb(234,177,62);c.drawCircle(70f+i*125,H*.59f,22f,p)};bou.draw(c,p);jamai.draw(c,p)
  if(particles>0){p.color=Color.argb(180,255,220,70);for(i in 0..8)c.drawCircle(W/2+cos(i*.7).toFloat()*particles*260,H*.58f+sin(i*.7).toFloat()*particles*180,11f,p)};text(c,commentary,W/2,H*.50f,21f)
  button(c,"JUTA",20f,H-240f,125f,78f,Color.rgb(232,79,85));button(c,"JHARU",153f,H-240f,125f,78f,Color.rgb(232,79,85));button(c,"RAG MAX",286f,H-240f,150f,78f,Color.rgb(180,45,48));button(c,"FLOWER",444f,H-240f,125f,78f,Color.rgb(20,112,119));button(c,"SORRY",577f,H-240f,125f,78f,Color.rgb(20,112,119));button(c,"SHIELD",20f,H-150f,160f,80f,Color.rgb(67,91,158));button(c,"DODGE ◀",190f,H-150f,160f,80f,Color.rgb(7,30,37));button(c,"DODGE ▶",360f,H-150f,160f,80f,Color.rgb(7,30,37));button(c,if(roundOver)"REMATCH" else "BALISH",530f,H-150f,172f,80f,Color.rgb(128,74,153));button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};if(e.y in H-270f..H-155f){when{e.x<150->damageJamai(Random.nextInt(9,15),"Juta Express");e.x<282->damageJamai(12,"Jharu Tornado");e.x<440->damageJamai(20,"RAG MAX");e.x<575->damageBou(11,"Flower Distraction");else->damageBou(18,"Ultimate Sorry")}} else if(e.y>H-170){when{e.x<185->{shield=4f;commentary="BALISH SHIELD READY"};e.x<355->{jamai.x=(jamai.x-95).coerceAtLeast(90f);commentary="Panic dodge!"};e.x<525->{jamai.x=(jamai.x+95).coerceAtMost(W-90);commentary="Panic Dash!"};else->{if(roundOver)reset() else damageJamai(10,"Balish Blast")}}};return true}
}
