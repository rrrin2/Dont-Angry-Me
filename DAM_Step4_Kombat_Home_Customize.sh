#!/usr/bin/env bash
set -euo pipefail
PKG="app/src/main/java/com/yeaminkabir/dam/game"
[ -d "$PKG/scene" ] || { echo "ERROR: Run from repository root after Steps 1-3."; exit 1; }

cat > "$PKG/scene/KombatGameView.kt" <<'K'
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
K

cat > "$PKG/scene/HomeGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context
import android.graphics.*
import android.view.MotionEvent
import com.yeaminkabir.dam.game.core.*
class HomeGameView(ctx:Context,val openCustomize:()->Unit,val exit:()->Unit):GameView(ctx){var room=0;var hearts=5;var taka=250;var msg="Tap objects around Our Home";val rooms=listOf("LIVING ROOM","KITCHEN","BALCONY")
 override fun update(dt:Float){}
 override fun render(c:Canvas){bg(c,Color.rgb(250,187,111),Color.rgb(40,121,122));text(c,"OUR HOME • ${rooms[room]}",W/2,65f,34f);text(c,"৳$taka   ♥$hearts",W/2,105f,22f);p.color=Color.rgb(244,223,184);c.drawRect(0f,H*.34f,W,H,p)
  when(room){0->{p.color=Color.rgb(24,112,116);c.drawRoundRect(45f,H*.55f,345f,H*.75f,35f,35f,p);p.color=Color.rgb(150,71,67);c.drawCircle(125f,H*.58f,35f,p);p.color=Color.rgb(255,199,62);c.drawCircle(260f,H*.59f,32f,p);p.color=Color.rgb(100,62,41);c.drawRect(W*.70f,H*.48f,W*.92f,H*.73f,p);text(c,"SOFA",190f,H*.68f,22f);text(c,"TV",W*.81f,H*.60f,22f)};1->{p.color=Color.rgb(112,73,52);c.drawRect(30f,H*.60f,W-30,H*.76f,p);p.color=Color.rgb(219,218,204);c.drawCircle(W*.28f,H*.57f,45f,p);p.color=Color.rgb(212,76,57);c.drawCircle(W*.66f,H*.57f,38f,p);text(c,"CHA",W*.28f,H*.58f,20f);text(c,"BIRYANI",W*.66f,H*.58f,18f)};2->{p.color=Color.rgb(22,90,99);c.drawRect(20f,H*.59f,W-20,H*.64f,p);for(i in 0..4){p.color=if(i%2==0)Color.rgb(227,80,85) else Color.rgb(241,188,56);c.drawRect(70f+i*130,H*.43f,150f+i*130,H*.53f,p)};text(c,"Dhaka lights • Cha • Quiet moment",W/2,H*.70f,22f,Color.rgb(7,30,37))}}
  text(c,msg,W/2,H-245f,21f,Color.rgb(7,30,37));button(c,"ROOM ◀",35f,H-160f,155f,90f,Color.rgb(7,30,37));button(c,"INTERACT",205f,H-160f,190f,90f,Color.rgb(232,79,85));button(c,"WARDROBE",410f,H-160f,190f,90f,Color.rgb(126,73,153));button(c,"ROOM ▶",615f,H-160f,155f,90f,Color.rgb(7,30,37));button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))}
 fun interact(){when(room){0->{taka+=20;msg=listOf("Found ৳20 under sofa. Nobody claims it.","Remote located exactly where everyone checked.","Balish fort constructed. +1 peace.").random()};1->{hearts++;msg=listOf("Cha diplomacy successful ☕ +♥","Last biryani piece shared. Historic moment. +♥","Who finished cha pata? Investigation postponed.").random()};2->{hearts++;msg=listOf("Dhaka evening. No argument for 12 seconds. +♥","Rickshaw bells below, cha above. +♥","Quiet Couple Heart moment unlocked. ❤️").random()};};Sfx.beep(720,50)}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};if(e.y>H-190){when{e.x<200->room=(room+2)%3;e.x<405->interact();e.x<610->openCustomize();else->room=(room+1)%3}};return true}
}
K

cat > "$PKG/scene/CustomizeGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context
import android.graphics.*
import android.view.MotionEvent
import com.yeaminkabir.dam.game.core.*
class CustomizeGameView(ctx:Context,val exit:()->Unit):GameView(ctx){val state=GameState(ctx);val names=listOf("Dhaka Casual","Panjabi Night","Coral Kurti + Teal","Eid Look","Survival Helmet","Chaos Sunglasses");val prices=listOf(0,120,140,180,200,160);var selected=0;var equipped=0;var msg="Swipe choices with arrows, then equip"
 override fun update(dt:Float){}
 override fun render(c:Canvas){bg(c,Color.rgb(246,184,108),Color.rgb(51,100,139));text(c,"CUSTOMIZE",W/2,68f,40f);text(c,"৳${state.taka}",W/2,112f,24f);p.color=Color.argb(180,7,30,37);c.drawRoundRect(65f,170f,W-65,H*.66f,40f,40f,p);p.color=if(selected%2==0)Color.rgb(232,79,85) else Color.rgb(20,112,119);c.drawCircle(W/2,300f,55f,p);c.drawRoundRect(W/2-65,350f,W/2+65,590f,32f,32f,p);text(c,names[selected],W/2,650f,29f);text(c,if(selected==equipped)"EQUIPPED" else "PRICE ৳${prices[selected]}",W/2,695f,21f,Color.rgb(255,207,67));text(c,msg,W/2,745f,20f);button(c,"◀",65f,H-160f,150f,90f,Color.rgb(7,30,37));button(c,"BUY / EQUIP",235f,H-160f,300f,90f,Color.rgb(126,73,153));button(c,"▶",555f,H-160f,150f,90f,Color.rgb(7,30,37));button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))}
 fun equip(){val price=prices[selected];if(selected==equipped){msg="Already equipped";return};if(state.taka>=price){state.taka-=price;equipped=selected;state.save();msg="${names[selected]} equipped ✓";Sfx.beep(800,60)}else{msg="Need ৳${price-state.taka} more. Play chaos first!";Sfx.beep(220,90)}}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};if(e.y>H-190){when{e.x<225->selected=(selected+names.size-1)%names.size;e.x<545->equip();else->selected=(selected+1)%names.size}};return true}
}
K

python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/java/com/yeaminkabir/dam/game/GameActivity.kt')
s=p.read_text()
s=s.replace('else->setContentView(ComingSoonView(this,i){showHub()})','6->setContentView(KombatGameView(this){showHub()});else->setContentView(ComingSoonView(this,i){showHub()})')
# add helpers only once
if 'fun showOurHome()' not in s:
    s=s.replace('override fun onBackPressed(){showHub()}', 'fun showOurHome(){setContentView(HomeGameView(this,{showCustomize()},{showHub()}))};fun showCustomize(){setContentView(CustomizeGameView(this){showOurHome()})};override fun onBackPressed(){showHub()}')
p.write_text(s)
PY

# Extend hub footer areas to launch Home and Customize without disrupting seven game-mode hit zones.
python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/java/com/yeaminkabir/dam/game/ui/GameHubView.kt')
s=p.read_text()
old='text(c,"Our Home • Profile • Rewards • Settings",W/2,H-35f,20f)'
new='button(c,"OUR HOME",45f,H-112f,(W-105f)/2,72f,Color.rgb(24,111,116));button(c,"CUSTOMIZE",60f+(W-105f)/2,H-112f,(W-105f)/2,72f,Color.rgb(126,73,153))'
s=s.replace(old,new)
old2='val i=((e.y-245)/112).toInt();if(i in 0..6&&e.y>=245)open(i);return true'
new2='if(e.y>H-135f){if(e.x<W/2)(context as? com.yeaminkabir.dam.game.GameActivity)?.showOurHome() else (context as? com.yeaminkabir.dam.game.GameActivity)?.showCustomize();return true};val i=((e.y-245)/112).toInt();if(i in 0..6&&e.y>=245)open(i);return true'
s=s.replace(old2,new2)
p.write_text(s)
PY

cat > /mnt/data/DAM_STEP4_READY.txt <<'T'
Step 4 generated: real-time Couple Kombat, interactive Our Home, and persistent customization economy.
T
