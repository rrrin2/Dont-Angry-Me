#!/usr/bin/env bash
set -euo pipefail

# Existing repository is preserved. This replaces the app module only.
rm -rf app
mkdir -p app/src/main/java/com/yeaminkabir/dontangryme app/src/main/res/values .github/workflows

cat > app/build.gradle.kts <<'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}
android {
    namespace = "com.yeaminkabir.dontangryme"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.yeaminkabir.dontangryme"
        minSdk = 26
        targetSdk = 35
        versionCode = 5
        versionName = "5.0"
    }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
}
kotlin { jvmToolchain(17) }
dependencies { implementation("androidx.core:core-ktx:1.15.0") }
EOF

cat > app/src/main/AndroidManifest.xml <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
 <uses-permission android:name="android.permission.INTERNET"/>
 <uses-permission android:name="android.permission.VIBRATE"/>
 <application android:theme="@style/AppTheme" android:label="Don't Angry Me!" android:allowBackup="true" android:supportsRtl="true">
  <activity android:name=".MainActivity" android:screenOrientation="portrait" android:exported="true">
   <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
  </activity>
 </application>
</manifest>
EOF

cat > app/src/main/res/values/styles.xml <<'EOF'
<resources><style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar"><item name="android:fontFamily">sans</item><item name="android:windowFullscreen">true</item><item name="android:navigationBarColor">#090716</item><item name="android:colorAccent">#ffbc2e</item></style></resources>
EOF

cat > app/src/main/java/com/yeaminkabir/dontangryme/MainActivity.kt <<'KOTLIN'
package com.yeaminkabir.dontangryme

import android.app.*
import android.os.*
import android.content.*
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.media.*
import android.view.*
import android.view.animation.*
import android.widget.*
import kotlin.math.*
import kotlin.random.Random
import java.net.*
import java.io.*
import java.util.concurrent.Executors

class MainActivity : Activity() {
    lateinit var game: ChaosGameView
    override fun onCreate(b: Bundle?) { super.onCreate(b); game=ChaosGameView(this); setContentView(game) }
    override fun onBackPressed(){ if(game.scene==Scene.HOME) super.onBackPressed() else game.goHome() }
}

enum class Scene { HOME, APARTMENT, BOU, JAMAI, RUNNER, EXCUSE, COOP, ARCADE, KOMBAT, PROFILE, SETTINGS, RESULT }
data class PlayerProfile(var name:String="Jamai No.1",var coins:Int=1250,var stars:Int=18,var hearts:Int=9,var bouLook:Int=0,var jamaiLook:Int=0,var bestRun:Int=0,var kombatWins:Int=0,var arcadeBest:Int=0)
data class Particle(var x:Float,var y:Float,var vx:Float,var vy:Float,var life:Float,var color:Int,var size:Float)
data class HitBox(val r:RectF,val action:String)

class ChaosGameView(private val a:MainActivity): View(a) {
    var scene=Scene.HOME
    private val p=Paint(Paint.ANTI_ALIAS_FLAG); private val rnd=Random.Default; private val hit=mutableListOf<HitBox>(); private val particles=mutableListOf<Particle>()
    private val prefs=a.getSharedPreferences("chaos_save",Context.MODE_PRIVATE); private val tone=ToneGenerator(AudioManager.STREAM_MUSIC,72)
    private var prof=PlayerProfile(prefs.getString("name","Jamai No.1")?:"Jamai No.1",prefs.getInt("coins",1250),prefs.getInt("stars",18),prefs.getInt("hearts",9),prefs.getInt("bouLook",0),prefs.getInt("jamaiLook",0),prefs.getInt("run",0),prefs.getInt("wins",0),prefs.getInt("arcade",0))
    private var time=0f; private var score=0; private var combo=0; private var rage=25; private var suspicion=22; private var message=""; private var msgT=0f
    private var bouHp=100;private var jamaiHp=100;private var specialBou=0;private var specialJamai=0;private var attackT=0f;private var attackName="";private var attackFromBou=true
    private var lane=1;private var runMeters=0f;private var speed=360f;private var obstacleY=-100f;private var obstacleLane=1;private var pickupY=-450f;private var pickupLane=0;private var runnerAlive=true
    private var arcadeType=0;private var arcadeTimer=30f;private var targetX=.5f;private var targetY=.45f
    private var coopProgress=0;private var dailyOpened=prefs.getBoolean("daily",false);private var musicOn=prefs.getBoolean("music",true);private var vibrationOn=prefs.getBoolean("vibe",true)
    private var net:LanKombat?=null; private var remoteConnected=false
    private val bg=Color.rgb(11,8,27);private val purple=Color.rgb(67,35,101);private val gold=Color.rgb(255,190,45);private val cream=Color.rgb(255,244,220)

    init { p.typeface=Typeface.create("sans",Typeface.NORMAL); isFocusable=true; postInvalidateOnAnimation() }
    fun goHome(){save();scene=Scene.HOME;score=0;message="";invalidate()}
    private fun save(){prefs.edit().putString("name",prof.name).putInt("coins",prof.coins).putInt("stars",prof.stars).putInt("hearts",prof.hearts).putInt("bouLook",prof.bouLook).putInt("jamaiLook",prof.jamaiLook).putInt("run",prof.bestRun).putInt("wins",prof.kombatWins).putInt("arcade",prof.arcadeBest).putBoolean("daily",dailyOpened).putBoolean("music",musicOn).putBoolean("vibe",vibrationOn).apply()}
    override fun onDraw(c:Canvas){super.onDraw(c);time+=.016f;hit.clear();updateParticles(.016f);gradient(c);when(scene){Scene.HOME->home(c);Scene.APARTMENT->apartment(c);Scene.BOU->bou(c);Scene.JAMAI->jamai(c);Scene.RUNNER->runner(c);Scene.EXCUSE->excuse(c);Scene.COOP->coop(c);Scene.ARCADE->arcade(c);Scene.KOMBAT->kombat(c);Scene.PROFILE->profile(c);Scene.SETTINGS->settings(c);Scene.RESULT->result(c)};drawParticles(c);if(msgT>0){msgT-=.016f;toastDraw(c,message)};postInvalidateOnAnimation()}
    private fun gradient(c:Canvas){p.shader=LinearGradient(0f,0f,0f,height.toFloat(),Color.rgb(27,14,46),bg,Shader.TileMode.CLAMP);c.drawRect(0f,0f,width.toFloat(),height.toFloat(),p);p.shader=null}
    private fun text(c:Canvas,s:String,x:Float,y:Float,size:Float,color:Int=Color.WHITE,center:Boolean=false,bold:Boolean=false){p.color=color;p.textSize=size;p.typeface=Typeface.create("sans",if(bold)Typeface.BOLD else Typeface.NORMAL);p.textAlign=if(center)Paint.Align.CENTER else Paint.Align.LEFT;c.drawText(s,x,y,p);p.textAlign=Paint.Align.LEFT}
    private fun rr(c:Canvas,r:RectF,color:Int,rad:Float=25f){p.color=color;c.drawRoundRect(r,rad,rad,p)}
    private fun btn(c:Canvas,r:RectF,label:String,action:String,color:Int=purple){rr(c,r,color);text(c,label,r.centerX(),r.centerY()+9,25f,Color.WHITE,true,true);hit+=HitBox(r,action)}
    private fun hud(c:Canvas,title:String){text(c,title,26f,48f,31f,cream,false,true);p.textAlign=Paint.Align.RIGHT;text(c,"৳${prof.coins}  ★${prof.stars}  ♥${prof.hearts}",width-24f,48f,18f,gold,false,true);p.textAlign=Paint.Align.LEFT}
    private fun back(c:Canvas){btn(c,RectF(18f,height-67f,165f,height-16f),"‹ HOME","home",Color.rgb(70,47,97))}
    private fun toastDraw(c:Canvas,s:String){val r=RectF(45f,height*.78f,width-45f,height*.86f);rr(c,r,Color.argb(225,20,18,29),24f);text(c,s,r.centerX(),r.centerY()+8,21f,gold,true,true)}
    private fun say(s:String){message=s;msgT=2.1f;tone.startTone(ToneGenerator.TONE_PROP_BEEP,70)}
    private fun vibrate(){if(vibrationOn)(a.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator).vibrate(VibrationEffect.createOneShot(35,90))}
    private fun burst(x:Float,y:Float,col:Int,n:Int=18){repeat(n){particles+=Particle(x,y,rnd.nextFloat()*420-210,rnd.nextFloat()*-360-40,1f,col,rnd.nextFloat()*12+6)}}
    private fun updateParticles(dt:Float){particles.forEach{it.x+=it.vx*dt;it.y+=it.vy*dt;it.vy+=650*dt;it.life-=dt};particles.removeAll{it.life<=0}}
    private fun drawParticles(c:Canvas){particles.forEach{p.color=it.color;p.alpha=(255*it.life.coerceIn(0f,1f)).toInt();c.drawCircle(it.x,it.y,it.size,p)};p.alpha=255}
    private fun face(c:Canvas,x:Float,y:Float,bou:Boolean,scale:Float=1f,pose:Int=0){val skin=Color.rgb(232,178,137);val cloth=if(bou)listOf(Color.rgb(214,58,97),Color.rgb(129,69,176),Color.rgb(242,107,65))[prof.bouLook%3] else listOf(Color.rgb(36,157,190),Color.rgb(54,112,204),Color.rgb(66,170,100))[prof.jamaiLook%3];p.color=Color.rgb(43,29,27);c.drawCircle(x,y-112*scale,57*scale,p);p.color=skin;c.drawCircle(x,y-104*scale,47*scale,p);p.color=Color.WHITE;c.drawCircle(x-16*scale,y-111*scale,8*scale,p);c.drawCircle(x+16*scale,y-111*scale,8*scale,p);p.color=Color.BLACK;c.drawCircle(x-14*scale,y-111*scale,4*scale,p);c.drawCircle(x+18*scale,y-111*scale,4*scale,p);p.color=cloth;c.drawRoundRect(RectF(x-57*scale,y-55*scale,x+57*scale,y+88*scale),28*scale,28*scale,p);p.strokeWidth=17*scale;p.strokeCap=Paint.Cap.ROUND;p.color=skin;c.drawLine(x-42*scale,y-28*scale,x-86*scale+(pose*12),y+15*scale,p);c.drawLine(x+42*scale,y-28*scale,x+86*scale-(pose*12),y+15*scale,p);p.color=Color.rgb(39,35,48);c.drawLine(x-25*scale,y+84*scale,x-34*scale,y+150*scale,p);c.drawLine(x+25*scale,y+84*scale,x+34*scale,y+150*scale,p)}
    private fun skyline(c:Canvas,top:Float,bottom:Float){p.color=Color.rgb(27,47,67);c.drawRect(0f,top,width.toFloat(),bottom,p);for(i in 0..8){val x=i*width/8f;p.color=Color.rgb(36+i*2,58,76);c.drawRect(x,top+30+(i%3)*20,x+width/7f,bottom,p);for(wi in 0..2){p.color=if((i+wi)%2==0)Color.rgb(255,204,80) else Color.rgb(65,83,96);c.drawRect(x+14+wi*28,top+70,x+30+wi*28,top+95,p)}}}

    private fun home(c:Canvas){hud(c,"DON'T ANGRY ME!");text(c,"DHAKA COUPLE CHAOS",26f,83f,20f,Color.rgb(255,105,90),false,true);skyline(c,105f,315f);face(c,width*.32f,282f,true,.63f,(sin(time*2)*2).toInt());face(c,width*.68f,282f,false,.63f,(cos(time*2)*2).toInt());text(c,"RAG $rage%",25f,345f,18f,gold);text(c,"SUSPICION $suspicion%",width*.55f,345f,18f,gold);val modes=listOf("🏠  OUR APARTMENT" to "apartment","👠  BOU EDITION" to "bou","😅  JAMAI EDITION" to "jamai","🏃  ESCAPE FROM BOU" to "runner","❓  EXCUSE ME, JAMAI!" to "excuse","🤝  COUPLE CHAOS" to "coop","🕹  ARCADE" to "arcade","⚡  COUPLE KOMBAT" to "kombat","👤  PROFILE" to "profile","⚙  SETTINGS" to "settings");var y=365f;for((lab,act) in modes){val r=RectF(20f,y,width-20f,y+61);rr(c,r,if(act=="kombat")Color.rgb(132,43,68) else Color.rgb(44,29,66));text(c,lab,42f,y+40,21f,Color.WHITE,false,true);hit+=HitBox(r,act);y+=68}}

    private fun apartment(c:Canvas){hud(c,"OUR APARTMENT");p.color=Color.rgb(102,71,71);c.drawRect(25f,95f,width-25f,620f,p);p.color=Color.rgb(232,203,160);c.drawRect(55f,135f,width-55f,420f,p);p.color=Color.rgb(105,75,54);c.drawRect(70f,430f,width-70f,600f,p);face(c,width*.31f,515f,true,.52f);face(c,width*.70f,515f,false,.52f);text(c,"Dhaka Apartment",width/2f,655f,24f,gold,true,true);btn(c,RectF(35f,690f,width*.48f,755f),"WARDROBE","wardrobe");btn(c,RectF(width*.52f,690f,width-35f,755f),if(dailyOpened)"CHEST ✓":"DAILY CHEST","chest",Color.rgb(145,76,41));btn(c,RectF(35f,770f,width-35f,835f),"ACHIEVEMENTS","achievements");back(c)}
    private fun bou(c:Canvas){hud(c,"BOU EDITION");skyline(c,90f,300f);face(c,width*.27f,500f,true,.86f,1);face(c,width*.72f,500f,false,.86f,if(combo%2==0)0:2);text(c,"COMBO x${max(1,combo)}",width/2f,650f,25f,gold,true,true);text(c,"Rag meter: $rage%",width/2f,690f,20f,cream,true);btn(c,RectF(75f,725f,width-75f,805f),"TAP JAMAI 👋","bonk",Color.rgb(169,51,82));text(c,listOf("Pillow • slipper • jharu combos","Time taps for bigger rewards","Keep it silly. No realistic injury.")[(score/4)%3],width/2f,850f,18f,Color.LTGRAY,true);back(c)}
    private fun jamai(c:Canvas){hud(c,"JAMAI EDITION");face(c,width*.27f,360f,true,.66f);face(c,width*.73f,360f,false,.66f);text(c,"BOU: Why is the wet towel on the bed?",width/2f,495f,22f,cream,true,true);val choices=listOf("Traffic did it" to "jbad","I was drying the bed" to "jbad","Sorry! Cha banai?" to "jgood");var y=535f;choices.forEach{btn(c,RectF(42f,y,width-42f,y+67),it.first,it.second);y+=78};text(c,"Suspicion $suspicion%",width/2f,795f,20f,gold,true);back(c)}
    private fun excuse(c:Canvas){hud(c,"EXCUSE ME, JAMAI!");face(c,width*.28f,385f,true,.7f,1);face(c,width*.72f,385f,false,.7f);text(c,"BOU: Where were you?",width/2f,525f,24f,cream,true,true);text(c,if(message.isBlank())"Jamai needs an excuse..." else message,width/2f,570f,18f,gold,true);btn(c,RectF(55f,620f,width-55f,690f),"GENERATE LAME EXCUSE","generate");btn(c,RectF(55f,710f,width-55f,780f),"RANDOM SLAPSTICK TAP","bonk",Color.rgb(169,51,82));back(c)}

    private fun runner(c:Canvas){hud(c,"ESCAPE FROM BOU");if(runnerAlive){speed=min(760f,360f+runMeters*.09f);runMeters+=speed*.016f/10f;obstacleY+=speed*.016f;pickupY+=speed*.016f;if(obstacleY>height){obstacleY=-120f;obstacleLane=rnd.nextInt(3)};if(pickupY>height){pickupY=-420f;pickupLane=rnd.nextInt(3)};if(obstacleY in height*.65f..height*.82f && obstacleLane==lane){runnerAlive=false;prof.bestRun=max(prof.bestRun,runMeters.toInt());say("Caught! ${runMeters.toInt()} m")};if(pickupY in height*.62f..height*.82f && pickupLane==lane){prof.coins+=8;pickupY=-500f;burst(width*(.28f+lane*.22f),height*.72f,gold,12)}};val l=width*.16f;val r=width*.84f;p.color=Color.rgb(48,50,57);c.drawRect(l,85f,r,height.toFloat(),p);for(i in 1..2){p.color=Color.WHITE;for(j in 0..8){val yy=((j*170+time*speed)%1530).toFloat();c.drawRect(l+(r-l)*i/3f-4,yy,l+(r-l)*i/3f+4,yy+75,p)}};val ox=width*(.28f+obstacleLane*.22f);text(c,if(obstacleLane%2==0)"🛺" else "🕳",ox,obstacleY,48f,Color.WHITE,true);text(c,"৳",width*(.28f+pickupLane*.22f),pickupY,42f,gold,true,true);face(c,width*(.28f+lane*.22f),height*.72f,false,.55f,2);face(c,width*.5f,height*.91f,true,.34f,2);text(c,"${runMeters.toInt()} m",width/2f,120f,26f,gold,true,true);if(!runnerAlive)btn(c,RectF(100f,560f,width-100f,635f),"RUN AGAIN","runagain",Color.rgb(169,51,82));btn(c,RectF(25f,height-145f,width*.47f,height-82f),"◀ LEFT","left");btn(c,RectF(width*.53f,height-145f,width-25f,height-82f),"RIGHT ▶","right");back(c)}

    private fun health(c:Canvas,x:Float,y:Float,w:Float,hp:Int,col:Int){rr(c,RectF(x,y,x+w,y+25),Color.rgb(53,47,62),12f);rr(c,RectF(x+3,y+3,x+3+(w-6)*hp/100f,y+22),col,10f)}
    private fun kombat(c:Canvas){hud(c,"COUPLE KOMBAT");skyline(c,78f,280f);p.color=Color.rgb(102,77,68);c.drawRect(0f,280f,width.toFloat(),650f,p);health(c,24f,100f,width*.39f,bouHp,Color.rgb(235,62,93));health(c,width*.57f,100f,width*.39f,jamaiHp,Color.rgb(45,179,216));text(c,"BOU",25f,145f,17f,gold);text(c,"JAMAI",width*.78f,145f,17f,gold);face(c,width*.25f,520f,true,.87f,if(attackFromBou&&attackT>0)2:0);face(c,width*.75f,520f,false,.87f,if(!attackFromBou&&attackT>0)2:0);if(attackT>0){attackT-=.016f;val u=1-attackT/.55f;val sx=if(attackFromBou)width*.31f else width*.69f;val ex=if(attackFromBou)width*.69f else width*.31f;p.color=if(attackFromBou)gold:Color.CYAN;c.drawCircle(sx+(ex-sx)*u,355f,24+u*15,p);text(c,attackName,width/2f,210f,22f,gold,true,true);if(attackT<=0)burst(ex,355f,if(attackFromBou)gold:Color.CYAN,25)};if(bouHp<=0||jamaiHp<=0){scene=Scene.RESULT;prof.kombatWins+=if(jamaiHp<=0)1 else 0;prof.stars+=1;save();return};val w=(width-42f)/3f;val powers=listOf("JUTA" to "B:Juta Express","JHARU" to "B:Jharu Tornado","BALISH" to "B:Balish Blast","SHIELD" to "J:Balish Shield","FLOWER" to "J:Flower Distraction","SORRY" to "J:Ultimate Sorry");powers.forEachIndexed{i,x->val row=i/3;val col=i%3;btn(c,RectF(12+col*w,675+row*75,7+(col+1)*w,735+row*75),x.first,x.second,if(row==0)Color.rgb(157,48,79) else Color.rgb(34,116,149))};text(c,if(remoteConnected)"2-PHONE LINKED" else "LOCAL BATTLE • MULTIPLAYER under PROFILE",width/2f,840f,16f,Color.LTGRAY,true);back(c)}

    private fun coop(c:Canvas){hud(c,"COUPLE CHAOS");text(c,"ROOFTOP LAUNDRY RESCUE",width/2f,120f,25f,gold,true,true);p.color=Color.rgb(45,72,94);c.drawRect(0f,150f,width.toFloat(),610f,p);p.strokeWidth=6f;p.color=Color.WHITE;c.drawLine(60f,245f,width-60f,245f,p);for(i in 0..4){p.color=listOf(Color.RED,Color.YELLOW,Color.CYAN)[i%3];val yy=(sin(time*2+i)*11).toFloat();c.drawRect(80f+i*150,250f+yy,160f+i*150,340f+yy,p)};face(c,width*.29f,535f,true,.5f);face(c,width*.71f,535f,false,.5f);text(c,"Saved: $coopProgress / 8",width/2f,655f,24f,cream,true);btn(c,RectF(75f,700f,width-75f,780f),"GRAB TOGETHER","grab");back(c)}
    private fun arcade(c:Canvas){hud(c,"ARCADE");arcadeTimer=max(0f,arcadeTimer-.016f);text(c,"${arcadeTimer.toInt()}s    SCORE $score",width/2f,110f,24f,gold,true,true);text(c,listOf("MOSQUITO BAT MAYHEM","RICKSHAW REFLEX","CHA CATCHER","PILLOW POP")[arcadeType],width/2f,155f,25f,cream,true,true);val tx=width*targetX;val ty=height*targetY;p.color=listOf(Color.YELLOW,Color.CYAN,Color.rgb(255,100,100))[score%3];c.drawCircle(tx,ty,52f+(sin(time*5)*8).toFloat(),p);text(c,listOf("🦟","☕","🛺","🛏")[arcadeType],tx,ty+17,45f,Color.WHITE,true);hit+=HitBox(RectF(tx-75,ty-75,tx+75,ty+75),"target");if(arcadeTimer<=0){prof.arcadeBest=max(prof.arcadeBest,score);say("Arcade finished: $score");arcadeTimer=30f;score=0;arcadeType=(arcadeType+1)%4};back(c)}
    private fun profile(c:Canvas){hud(c,"PROFILE");text(c,prof.name,width/2f,135f,31f,cream,true,true);face(c,width*.36f,350f,true,.62f);face(c,width*.66f,350f,false,.62f);btn(c,RectF(45f,500f,width-45f,565f),"RENAME PROFILE","rename");btn(c,RectF(45f,585f,width-45f,650f),"CHANGE BOU LOOK","boulook");btn(c,RectF(45f,670f,width-45f,735f),"CHANGE JAMAI LOOK","jamailook");btn(c,RectF(45f,755f,width-45f,820f),"2-PHONE KOMBAT","network",Color.rgb(34,116,149));text(c,"Best Run ${prof.bestRun}m • Kombat Wins ${prof.kombatWins} • Arcade ${prof.arcadeBest}",width/2f,870f,17f,gold,true);back(c)}
    private fun settings(c:Canvas){hud(c,"SETTINGS");btn(c,RectF(45f,140f,width-45f,210f),"MUSIC: ${if(musicOn)"ON" else "OFF"}","music");btn(c,RectF(45f,230f,width-45f,300f),"VIBRATION: ${if(vibrationOn)"ON" else "OFF"}","vibe");text(c,"ABOUT",42f,390f,25f,gold,false,true);text(c,"Don't Angry Me! / Dhaka Couple Chaos",42f,435f,20f,cream);text(c,"Affectionate cartoon slapstick. No realistic injury.",42f,475f,17f,Color.LTGRAY);text(c,"Developed by Yeamin Kabir",42f,515f,18f,cream);back(c)}
    private fun result(c:Canvas){hud(c,"MATCH RESULT");text(c,if(jamaiHp<=0)"BOU WINS!" else "JAMAI SURVIVES!",width/2f,250f,40f,gold,true,true);face(c,width*.34f,500f,true,.7f,2);face(c,width*.67f,500f,false,.7f,2);text(c,"★ +1   Taka +50",width/2f,650f,25f,cream,true);btn(c,RectF(70f,705f,width-70f,780f),"REMATCH","rematch");back(c)}

    override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=MotionEvent.ACTION_UP)return true;val h=hit.lastOrNull{it.r.contains(e.x,e.y)}?.action?:return true;when(h){"home"->goHome();"apartment"->scene=Scene.APARTMENT;"bou"->{scene=Scene.BOU;score=0;combo=0};"jamai"->scene=Scene.JAMAI;"runner"->{scene=Scene.RUNNER;resetRunner()};"excuse"->scene=Scene.EXCUSE;"coop"->{scene=Scene.COOP;coopProgress=0};"arcade"->{scene=Scene.ARCADE;score=0;arcadeTimer=30f};"kombat"->{scene=Scene.KOMBAT;resetFight()};"profile"->scene=Scene.PROFILE;"settings"->scene=Scene.SETTINGS;"bonk"->{score++;combo=min(12,combo+1);rage=min(100,rage+2);prof.coins+=3+combo;burst(width*.72f,height*.46f,gold);vibrate();say(listOf("Pillow diplomacy!","Jharu warning!","Dhaka chaos +${3+combo}৳").random())};"jbad"->{suspicion=min(100,suspicion+10);say("Bou: Hmmm... suspicious!")};"jgood"->{suspicion=max(0,suspicion-12);prof.hearts++;say("Peace restored ♥")};"generate"->say(listOf("The rickshaw kidnapped me!","My phone entered silent meditation!","I was buying emergency cha!","Google Maps sent me to Mirpur!").random());"left"->{lane=max(0,lane-1)};"right"->{lane=min(2,lane+1)};"runagain"->resetRunner();"grab"->{coopProgress++;prof.hearts++;prof.coins+=10;burst(width/2f,height*.5f,Color.CYAN);if(coopProgress>=8){prof.stars+=2;say("TEAMWORK! ★ +2");coopProgress=0}};"target"->{score++;prof.coins+=2;targetX=.2f+rnd.nextFloat()*.6f;targetY=.25f+rnd.nextFloat()*.45f;burst(e.x,e.y,gold,10)};"chest"->{if(!dailyOpened){dailyOpened=true;prof.coins+=150;prof.stars+=2;prof.hearts++;save();say("Daily Chaos: ৳150 ★2 ♥1") }else say("Chest already opened")};"wardrobe","boulook"->{prof.bouLook=(prof.bouLook+1)%3;save();say("Bou look changed")};"jamailook"->{prof.jamaiLook=(prof.jamaiLook+1)%3;save();say("Jamai look changed")};"achievements"->say("Sprinter • Excuse Artist • Peace Treaty • Kombat Champion");"rename"->renameDialog();"music"->{musicOn=!musicOn;save();say(if(musicOn)"Music ON" else "Music OFF")};"vibe"->{vibrationOn=!vibrationOn;save();say(if(vibrationOn)"Vibration ON" else "Vibration OFF")};"network"->networkDialog();"rematch"->{resetFight();scene=Scene.KOMBAT};else->if(h.startsWith("B:")||h.startsWith("J:"))power(h)};invalidate();return true}
    private fun resetRunner(){lane=1;runMeters=0f;speed=360f;obstacleY=-120f;pickupY=-450f;runnerAlive=true}
    private fun resetFight(){bouHp=100;jamaiHp=100;specialBou=0;specialJamai=0;attackT=0f}
    private fun power(code:String){if(attackT>0)return;attackFromBou=code.startsWith("B:");attackName=code.substring(2);attackT=.55f;val dmg=when{attackName.contains("Jharu")->16;attackName.contains("Ultimate")->18;attackName.contains("Shield")->6;else->12};if(attackFromBou)jamaiHp=max(0,jamaiHp-dmg) else bouHp=max(0,bouHp-dmg);prof.coins+=2;vibrate();tone.startTone(ToneGenerator.TONE_PROP_ACK,90);net?.send("HIT|$code|$dmg")}
    private fun renameDialog(){val e=EditText(a);e.setText(prof.name);AlertDialog.Builder(a).setTitle("Rename profile").setView(e).setPositiveButton("SAVE"){_,_->prof.name=e.text.toString().take(20).ifBlank{"Jamai No.1"};save();invalidate()}.setNegativeButton("CANCEL",null).show()}
    private fun networkDialog(){AlertDialog.Builder(a).setTitle("2-Phone Couple Kombat").setMessage("Both phones must be on the same Wi-Fi. One phone hosts. The other joins by entering the host phone's local IP shown on screen.").setPositiveButton("HOST"){_,_-> net=LanKombat{remoteConnected=true;post{say("Opponent connected");scene=Scene.KOMBAT;resetFight()}};val ip=net!!.host();AlertDialog.Builder(a).setTitle("ROOM HOSTED").setMessage("Room address: $ip\nOn phone 2 choose JOIN and enter this address.").setPositiveButton("OK",null).show()}.setNeutralButton("JOIN"){_,_-> val e=EditText(a);e.hint="192.168.1.25";AlertDialog.Builder(a).setTitle("JOIN ROOM").setView(e).setPositiveButton("CONNECT"){_,_->net=LanKombat{remoteConnected=true;post{say("Connected");scene=Scene.KOMBAT;resetFight()}};net!!.join(e.text.toString())}.setNegativeButton("CANCEL",null).show()}.setNegativeButton("CANCEL",null).show()}
}

class LanKombat(private val connected:()->Unit){
    private val ex=Executors.newSingleThreadExecutor();private var socket:Socket?=null;private var out:PrintWriter?=null
    fun host():String{val ip=localIp();ex.execute{try{val ss=ServerSocket(27891);socket=ss.accept();out=PrintWriter(socket!!.getOutputStream(),true);connected();ss.close()}catch(_:Exception){}};return ip}
    fun join(ip:String){ex.execute{try{socket=Socket(ip.trim(),27891);out=PrintWriter(socket!!.getOutputStream(),true);connected()}catch(_:Exception){}}}
    fun send(s:String){ex.execute{try{out?.println(s)}catch(_:Exception){}}}
    private fun localIp():String=try{val en=NetworkInterface.getNetworkInterfaces();var found="Unavailable";while(en.hasMoreElements()){val e=en.nextElement().inetAddresses;while(e.hasMoreElements()){val x=e.nextElement();if(!x.isLoopbackAddress&&x is Inet4Address){found=x.hostAddress?:found}}};found}catch(_:Exception){"Unavailable"}
}
KOTLIN

cat > .github/workflows/build.yml <<'EOF'
name: Build Dont Angry Me APK
on:
  workflow_dispatch:
  push:
    branches: [ main ]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: '17' }
      - uses: gradle/actions/setup-gradle@v4
        with: { gradle-version: '8.9' }
      - run: gradle :app:assembleDebug --stacktrace
      - uses: actions/upload-artifact@v4
        with:
          name: DontAngryMe-v5-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOF

# Keep root Gradle files on known-compatible versions.
cat > build.gradle.kts <<'EOF'
plugins { id("com.android.application") version "8.7.3" apply false; id("org.jetbrains.kotlin.android") version "2.0.21" apply false }
EOF
cat > settings.gradle.kts <<'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name="DontAngryMe"
include(":app")
EOF
cat > gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
EOF

git add -A
git commit -m "Complete v5 gameplay rebuild" || true
git push origin main

echo "DONE: pushed v5 rebuild. GitHub Actions will build the APK."
