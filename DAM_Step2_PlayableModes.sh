#!/usr/bin/env bash
set -euo pipefail
BASE="${PWD}"
PKG_DIR="app/src/main/java/com/yeaminkabir/dam/game"
if [ ! -d app/src/main ]; then echo "Run from repository root after Step 1."; exit 1; fi
mkdir -p "$PKG_DIR/scene" "$PKG_DIR/ui"
cat > "$PKG_DIR/scene/BouGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.*;import kotlin.math.*;import kotlin.random.Random
class BouGameView(ctx:Context,val exit:()->Unit):GameView(ctx){
 val bou=Actor(180f,900f,Color.rgb(235,77,88),"BOU");val jamai=Actor(650f,900f,Color.rgb(22,112,119),"JAMAI");var combo=0;var rag=15;var line="5 minute bolchila?";var fx=0f;var score=0
 override fun update(dt:Float){bou.step(dt,W,H);jamai.step(dt,W,H);fx=(fx-dt).coerceAtLeast(0f);jamai.vx*=.91f;bou.vx*=.9f}
 override fun render(c:Canvas){bg(c);text(c,"BOU EDITION",W/2,70f,42f);text(c,"RAG $rag%   COMBO x$combo   SCORE $score",W/2,118f,24f);p.color=Color.argb(185,7,30,37);c.drawRoundRect(25f,145f,W-25,230f,28f,28f,p);text(c,line,W/2,198f,25f); // apartment foreground
 p.color=Color.rgb(234,210,166);c.drawRect(0f,H*.58f,W,H,p);p.color=Color.rgb(24,106,110);c.drawRoundRect(30f,H*.62f,300f,H*.79f,35f,35f,p);p.color=Color.rgb(101,61,43);c.drawRect(W*.78f,H*.55f,W*.96f,H*.82f,p);bou.draw(c,p);jamai.draw(c,p);button(c,"JUTA",20f,H-150f,150f,105f,Color.rgb(230,74,82));button(c,"JHARU",185f,H-150f,150f,105f,Color.rgb(26,116,119));button(c,"BALISH",350f,H-150f,150f,105f,Color.rgb(125,73,153));button(c,"ZAP",515f,H-150f,125f,105f,Color.rgb(226,159,42));button(c,"BACK",W-130f,25f,105f,68f,Color.rgb(7,30,37));if(fx>0){p.color=Color.argb((180*fx).toInt().coerceIn(0,180),255,232,80);c.drawCircle(jamai.x,jamai.y,95f*(1f-fx)+30f,p)}}
 fun hit(kind:String,power:Int){combo++;score+=power*combo;rag=(rag+3).coerceAtMost(100);jamai.flash=.12f;jamai.vx=if(jamai.x<W/2)520f else -520f;fx=1f;line=listOf("Jamai: Ami explain korte pari!","Rag level: Mirpur traffic!","Bhaag Jamai, bhaag!","Relationship status: buffering...","Bou: DARAO! 🚦").random();Sfx.beep(300+power*18,70)}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=MotionEvent.ACTION_DOWN)return true;val y=e.y;if(e.x>W-140&&y<110){exit();return true};if(y>H-180){when{e.x<175->hit("juta",12);e.x<340->hit("jharu",10);e.x<505->hit("balish",8);else->hit("zap",14)}} else {jamai.vx=(e.x-jamai.x)*2.2f;jamai.vy=(e.y-jamai.y)*1.3f};return true}
}
K
cat > "$PKG_DIR/scene/JamaiGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.*
class JamaiGameView(ctx:Context,val exit:()->Unit):GameView(ctx){var sus=12;var hearts=3;var result="Choose carefully...";val q=listOf("Ami mota hoye gechi?","Amar birthday kobe?","Message seen kore reply nai keno?","Bazarer list koi?");var question=q.random();override fun update(dt:Float){}
 override fun render(c:Canvas){bg(c,Color.rgb(248,172,99),Color.rgb(30,106,113));text(c,"JAMAI EDITION",W/2,72f,42f);text(c,"SUSPICION $sus%   ♥ $hearts",W/2,120f,25f);p.color=Color.argb(190,7,30,37);c.drawRoundRect(35f,170f,W-35,330f,32f,32f,p);text(c,"Bou asks:",W/2,220f,24f,Color.rgb(255,198,63));text(c,question,W/2,280f,30f);button(c,"A  Tumi perfect ❤️",55f,390f,W-110,100f,Color.rgb(22,116,119));button(c,"B  Camera-r lens wide 😬",55f,510f,W-110,100f,Color.rgb(230,81,84));button(c,"C  Cha banai? ☕",55f,630f,W-110,100f,Color.rgb(204,144,38));button(c,"D  Ful niye ashi 🌹",55f,750f,W-110,100f,Color.rgb(123,72,151));text(c,result,W/2,900f,25f);button(c,"BACK",W-130,25f,105f,68f,Color.rgb(7,30,37))}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<110){exit();return true};when(e.y){in 390f..490f->{sus=(sus-8).coerceAtLeast(0);hearts++;result="SAFE! Relationship saved. For now. ❤️"};in 510f..610f->{sus=(sus+24).coerceAtMost(100);result="Wrong answer. Emergency exit recommended."};in 630f..730f->{sus=(sus+4).coerceAtMost(100);result="Cha diplomacy activated ☕"};in 750f..850f->{sus=(sus-5).coerceAtLeast(0);hearts++;result="Flower Distraction successful 🌹"}};question=q.random();Sfx.beep(520,80);return true}}
K
cat > "$PKG_DIR/scene/ExcuseGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.*;import kotlin.random.Random;import kotlin.math.*
class ExcuseGameView(ctx:Context,val exit:()->Unit):GameView(ctx){val jamai=Actor(350f,700f,Color.rgb(20,108,115),"JAMAI");var targetX=350f;var targetY=700f;var streak=0;var timer=30f;var speed=2.1f;var item="BALISH";val qs=listOf("Phone silent keno?","Bazarer list koi?","5 minute bolchila na?","Ei cup ekhane ke rakhse?");val es=listOf("Network-er dosh!","Rickshaw mama shortcut dise!","Dhaka-r 5 minute!","Cup ta nijer icchay ashche!");var banner="Bou: ${qs.random()}\nJamai: ${es.random()}"
 override fun update(dt:Float){timer=(timer-dt).coerceAtLeast(0f);val dx=targetX-jamai.x;val dy=targetY-jamai.y;if(abs(dx)<25&&abs(dy)<25)newTarget();jamai.vx=dx*speed;jamai.vy=dy*speed;jamai.step(dt,W,H-180);if(timer==0f)banner="TIME! STREAK $streak"}
 fun newTarget(){targetX=Random.nextFloat()*(W-180)+90;targetY=Random.nextFloat()*(H*.48f)+H*.28f;speed=(speed+.05f).coerceAtMost(4.8f)}
 override fun render(c:Canvas){bg(c,Color.rgb(250,188,115),Color.rgb(37,120,121));text(c,"EXCUSE ME, JAMAI!",W/2,70f,38f);text(c,"TIME ${timer.toInt()}   STREAK $streak",W/2,115f,25f);p.color=Color.argb(190,7,30,37);c.drawRoundRect(30f,145f,W-30,280f,28f,28f,p);banner.split("\n").forEachIndexed{i,s->text(c,s,W/2,195f+i*42,23f)};jamai.draw(c,p);text(c,"Tap Jamai! Random item: $item",W/2,H-85f,25f);button(c,"BACK",W-130,25f,105f,68f,Color.rgb(7,30,37))}
 override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<110){exit();return true};if(timer<=0)return true;val d=hypot(e.x-jamai.x,e.y-jamai.y);if(d<105){streak++;item=listOf("BALISH","JUTA","GAMCHA","SOFT TOY","SHOPPING BAG").random();jamai.flash=.15f;banner=listOf("Critical fluff!","Jamai used Lame Excuse. Not effective.","Bou: DARAO!","Appeal rejected!","Dhaka court of chaos: guilty!").random();Sfx.beep(620+streak*10,55);newTarget()}else{streak=0;banner="MISS! Jamai: hehe 😅"};return true}}
K
cat > "$PKG_DIR/ui/GameHubView.kt" <<'K'
package com.yeaminkabir.dam.game.ui
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.GameView
class GameHubView(ctx:Context,val open:(Int)->Unit):GameView(ctx){override fun update(dt:Float){};override fun render(c:Canvas){bg(c,Color.rgb(255,181,94),Color.rgb(20,105,112));text(c,"DON'T ANGRY ME!",W/2,95f,48f);text(c,"DHAKA COUPLE CHAOS",W/2,140f,25f,Color.rgb(255,232,163));text(c,"TAP • RUN • CHOOSE • TEAMWORK • KOMBAT",W/2,182f,19f);val labels=listOf("BOU EDITION","JAMAI EDITION","EXCUSE ME, JAMAI!","ESCAPE FROM BOU","COUPLE CHAOS","ARCADE","COUPLE KOMBAT");val colors=listOf(Color.rgb(232,79,85),Color.rgb(18,112,119),Color.rgb(130,72,153),Color.rgb(218,148,42),Color.rgb(215,73,111),Color.rgb(54,88,150),Color.rgb(7,30,37));labels.forEachIndexed{i,s->button(c,s,45f,245f+i*112,W-90,90f,colors[i])};text(c,"Our Home • Profile • Rewards • Settings",W/2,H-35f,20f)};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;val i=((e.y-245)/112).toInt();if(i in 0..6&&e.y>=245)open(i);return true}}
K
cat > "$PKG_DIR/GameActivity.kt" <<'K'
package com.yeaminkabir.dam.game
import android.app.*;import android.os.*;import com.yeaminkabir.dam.game.ui.*;import com.yeaminkabir.dam.game.scene.*
class GameActivity:Activity(){override fun onCreate(b:Bundle?){super.onCreate(b);showHub()};fun showHub(){setContentView(GameHubView(this){open(it)})};fun open(i:Int){when(i){0->setContentView(BouGameView(this){showHub()});1->setContentView(JamaiGameView(this){showHub()});2->setContentView(ExcuseGameView(this){showHub()});else->setContentView(ComingSoonView(this,i){showHub()})}};override fun onBackPressed(){showHub()}}
K
cat > "$PKG_DIR/scene/ComingSoonView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.GameView
class ComingSoonView(ctx:Context,val id:Int,val exit:()->Unit):GameView(ctx){override fun update(dt:Float){};override fun render(c:Canvas){bg(c);text(c,listOf("","","","ESCAPE FROM BOU","COUPLE CHAOS","ARCADE","COUPLE KOMBAT")[id],W/2,100f,42f);text(c,"Reserved for Step 3/4 gameplay implementation",W/2,H/2,24f);button(c,"BACK",W/2-100,H/2+80,200f,90f,Color.rgb(7,30,37))};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action==0)exit();return true}}
K
# adapt manifest to new activity/package without destroying existing app configuration
python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/AndroidManifest.xml')
s=p.read_text()
if 'com.yeaminkabir.dam.game.GameActivity' not in s:
    s=s.replace('<application ', '<application ')
    s=s.replace('</application>', '<activity android:name="com.yeaminkabir.dam.game.GameActivity" android:screenOrientation="portrait" android:exported="false"/></application>')
p.write_text(s)
PY
cat > /mnt/data/DAM_STEP2_READY.txt <<E
Step 2 generated in $BASE. Real-time Bou Edition, Jamai Edition, and Excuse Me Jamai are implemented.
E
