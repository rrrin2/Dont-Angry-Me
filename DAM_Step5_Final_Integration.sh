#!/usr/bin/env bash
set -euo pipefail
PKG="app/src/main/java/com/yeaminkabir/dam/game"
[ -d "$PKG/scene" ] || { echo "ERROR: Run from repository root after Steps 1-4."; exit 1; }

cat > "$PKG/core/ProfileStore.kt" <<'K'
package com.yeaminkabir.dam.game.core
import android.content.Context
class ProfileStore(ctx:Context){private val p=ctx.getSharedPreferences("dam_profile",0);var name=p.getString("name","Player")?:"Player";var level=p.getInt("level",1);var xp=p.getInt("xp",0);var chest=p.getInt("chest",0);var totalRuns=p.getInt("runs",0);var kombatWins=p.getInt("kw",0);fun addXp(n:Int){xp+=n;while(xp>=level*100){xp-=level*100;level++};save()};fun save(){p.edit().putString("name",name).putInt("level",level).putInt("xp",xp).putInt("chest",chest).putInt("runs",totalRuns).putInt("kw",kombatWins).apply()}}
K

cat > "$PKG/core/AudioDirector.kt" <<'K'
package com.yeaminkabir.dam.game.core
import android.media.*
import kotlin.math.*
object AudioDirector{private var track:AudioTrack?=null;private var worker:Thread?=null;@Volatile private var running=false;var musicOn=true;var sfxOn=true
 fun start(theme:Int=0){stop();if(!musicOn)return;running=true;worker=Thread{val sr=8000;val buf=ShortArray(800);val roots=arrayOf(intArrayOf(220,277,330),intArrayOf(196,247,294),intArrayOf(165,220,247),intArrayOf(147,196,247));var phase=0.0;val a=AudioTrack.Builder().setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()).setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(sr).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()).setBufferSizeInBytes(buf.size*4).setTransferMode(AudioTrack.MODE_STREAM).build();track=a;a.play();var beat=0;while(running){val f=roots[theme%roots.size][beat%3];for(i in buf.indices){phase+=2*Math.PI*f/sr;val pulse=if(i%400<35)1800 else 0;buf[i]=(sin(phase)*850+pulse).toInt().toShort()};a.write(buf,0,buf.size);beat++};a.stop();a.release()}.apply{start()}}
 fun stop(){running=false;try{worker?.join(80)}catch(_:Exception){};worker=null;track=null}
}
K

cat > "$PKG/scene/ProfileGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.MotionEvent;import com.yeaminkabir.dam.game.core.*
class ProfileGameView(ctx:Context,val exit:()->Unit):GameView(ctx){val profile=ProfileStore(ctx);val state=GameState(ctx);var msg="Dhaka Chaos career";override fun update(dt:Float){};override fun render(c:Canvas){bg(c,Color.rgb(248,179,98),Color.rgb(26,104,116));text(c,"PLAYER PROFILE",W/2,70f,40f);p.color=Color.argb(190,7,30,37);c.drawRoundRect(55f,160f,W-55,690f,40f,40f,p);text(c,profile.name,W/2,245f,36f,Color.rgb(255,207,70));text(c,"LEVEL ${profile.level}",W/2,300f,25f);text(c,"XP ${profile.xp}/${profile.level*100}",W/2,345f,21f);text(c,"৳${state.taka}   ★${state.stars}   ♥${state.hearts}",W/2,405f,24f);text(c,"Best title",W/2,475f,20f,Color.LTGRAY);text(c,listOf("CHA COMMANDER","JUTA DODGER","TEA DIPLOMAT","MIRPUR SURVIVOR","MASTER OF SORRY")[profile.level%5],W/2,520f,27f);text(c,msg,W/2,610f,20f);button(c,"+50 XP DEMO",120f,H-180f,230f,90f,Color.rgb(20,112,119));button(c,"FUN TITLE",380f,H-180f,230f,90f,Color.rgb(126,73,153));button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};if(e.y>H-210){if(e.x<W/2){profile.addXp(50);msg="XP earned. Keep causing responsible chaos."}else msg=listOf("Cha Commander ☕","Balish Knight","Rickshaw Negotiator","Ultimate Sorry Specialist").random()};return true}}
K

cat > "$PKG/scene/RewardsGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.MotionEvent;import com.yeaminkabir.dam.game.core.*;import java.util.*
class RewardsGameView(ctx:Context,val exit:()->Unit):GameView(ctx){val state=GameState(ctx);val pref=ctx.getSharedPreferences("dam_rewards",0);var msg="Daily Chaos is ready";var claimed=pref.getLong("day",-1)==Calendar.getInstance().get(Calendar.DAY_OF_YEAR).toLong();override fun update(dt:Float){};override fun render(c:Canvas){bg(c,Color.rgb(250,190,105),Color.rgb(35,107,115));text(c,"DAILY CHAOS & CHESTS",W/2,70f,36f);text(c,"৳${state.taka}   ★${state.stars}   ♥${state.hearts}",W/2,115f,23f);p.color=Color.argb(185,7,30,37);c.drawRoundRect(55f,180f,W-55,675f,38f,38f,p);text(c,"TODAY'S CHAOS",W/2,245f,25f,Color.rgb(255,203,65));text(c,"Survive one domestic mystery",W/2,300f,23f);text(c,"Reward: ৳150 + ★1",W/2,350f,22f);button(c,if(claimed)"CLAIMED ✓" else "CLAIM DAILY",130f,405f,W-260,90f,if(claimed)Color.GRAY else Color.rgb(232,79,85));text(c,"CHEST",W/2,555f,24f,Color.rgb(255,203,65));button(c,"OPEN CHAOS CHEST",130f,585f,W-260,90f,Color.rgb(126,73,153));text(c,msg,W/2,735f,20f);button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};if(e.y in 390f..520f&&!claimed){state.taka+=150;state.stars++;state.save();claimed=true;pref.edit().putLong("day",Calendar.getInstance().get(Calendar.DAY_OF_YEAR).toLong()).apply();msg="Daily Chaos cleared! +৳150 +★1";Sfx.beep(850,80)}else if(e.y in 560f..700f){if(state.stars>=2){state.stars-=2;val n=listOf(80,100,120,150).random();state.taka+=n;state.hearts++;state.save();msg="Chest opened: +৳$n +♥1";Sfx.beep(920,100)}else msg="Need ★2 to open this chest"};return true}}
K

cat > "$PKG/scene/AchievementsGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.MotionEvent;import com.yeaminkabir.dam.game.core.GameView
class AchievementsGameView(ctx:Context,val exit:()->Unit):GameView(ctx){override fun update(dt:Float){};override fun render(c:Canvas){bg(c,Color.rgb(246,181,100),Color.rgb(45,95,140));text(c,"ACHIEVEMENTS",W/2,70f,39f);val a=listOf("✓ TEA DIPLOMAT  • Make peace with cha","✓ JUTA DODGER  • Survive Bou Edition","✓ RICKSHAW NEGOTIATOR  • Arcade master","○ MIRPUR TRAFFIC LEGEND  • Escape 1000m","○ ULTIMATE SORRY MASTER  • Win Kombat","○ COUPLE GOALS  • Complete teamwork streak");a.forEachIndexed{i,s->{p.color=Color.argb(175,7,30,37);c.drawRoundRect(45f,160f+i*105,W-45,245f+i*105,26f,26f,p);text(c,s,W/2,213f+i*105,20f)}};button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action==0&&e.x>W-140&&e.y<90)exit();return true}}
K

cat > "$PKG/scene/SettingsGameView.kt" <<'K'
package com.yeaminkabir.dam.game.scene
import android.content.Context;import android.graphics.*;import android.view.MotionEvent;import com.yeaminkabir.dam.game.core.*
class SettingsGameView(ctx:Context,val exit:()->Unit):GameView(ctx){var music=AudioDirector.musicOn;var sfx=AudioDirector.sfxOn;var vibration=true;override fun update(dt:Float){};override fun render(c:Canvas){bg(c,Color.rgb(239,174,107),Color.rgb(42,99,111));text(c,"SETTINGS",W/2,70f,40f);button(c,"MUSIC: ${if(music)"ON" else "OFF"}",95f,210f,W-190,100f,Color.rgb(20,112,119));button(c,"SFX: ${if(sfx)"ON" else "OFF"}",95f,330f,W-190,100f,Color.rgb(126,73,153));button(c,"VIBRATION: ${if(vibration)"ON" else "OFF"}",95f,450f,W-190,100f,Color.rgb(49,91,151));p.color=Color.argb(180,7,30,37);c.drawRoundRect(80f,610f,W-80,825f,35f,35f,p);text(c,"DON'T ANGRY ME!",W/2,670f,29f,Color.rgb(255,202,62));text(c,"Dhaka Couple Chaos",W/2,715f,22f);text(c,"TAP • RUN • CHOOSE • TEAMWORK • KOMBAT",W/2,755f,17f);text(c,"Created by Yeamin Kabir",W/2,802f,20f);button(c,"BACK",W-120,18f,95f,58f,Color.rgb(7,30,37))};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;if(e.x>W-140&&e.y<90){exit();return true};when(e.y){in 190f..325f->{music=!music;AudioDirector.musicOn=music;if(music)AudioDirector.start(0)else AudioDirector.stop()};in 325f..445f->{sfx=!sfx;AudioDirector.sfxOn=sfx};in 445f..570f->vibration=!vibration};invalidate();return true}}
K

# Replace hub with final premium navigation, preserving all 7 gameplay modes.
cat > "$PKG/ui/GameHubView.kt" <<'K'
package com.yeaminkabir.dam.game.ui
import android.content.Context;import android.graphics.*;import android.view.*;import com.yeaminkabir.dam.game.core.*
class GameHubView(ctx:Context,val open:(Int)->Unit):GameView(ctx){val state=GameState(ctx);var pulse=0f;override fun update(dt:Float){pulse=(pulse+dt)%6.28f};override fun render(c:Canvas){bg(c,Color.rgb(249,164,84),Color.rgb(17,104,114));p.color=Color.argb(80,255,220,100);c.drawCircle(W*.82f,130f,80f+(kotlin.math.sin(pulse)*8).toFloat(),p);text(c,"DON'T ANGRY ME!",W/2,72f,43f);text(c,"DHAKA COUPLE CHAOS",W/2,112f,21f,Color.rgb(255,220,128));text(c,"৳${state.taka}   ★${state.stars}   ♥${state.hearts}",W/2,150f,20f);val labels=listOf("BOU EDITION","JAMAI EDITION","EXCUSE ME, JAMAI!","ESCAPE FROM BOU","COUPLE CHAOS","DHAKA ARCADE","COUPLE KOMBAT");val cols=listOf(Color.rgb(232,79,85),Color.rgb(18,112,119),Color.rgb(129,72,153),Color.rgb(215,145,39),Color.rgb(211,72,110),Color.rgb(52,90,151),Color.rgb(7,30,37));labels.forEachIndexed{i,s->button(c,s,42f,190f+i*88,W-84,72f,cols[i])};val y=825f;button(c,"HOME",25f,y,130f,68f,Color.rgb(20,112,119));button(c,"PROFILE",165f,y,130f,68f,Color.rgb(42,79,120));button(c,"REWARDS",305f,y,130f,68f,Color.rgb(211,145,39));button(c,"TROPHIES",445f,y,130f,68f,Color.rgb(126,73,153));button(c,"SETTINGS",585f,y,130f,68f,Color.rgb(7,30,37));text(c,"All modes open • Play your way",W/2,930f,18f)};override fun onTouchEvent(e:MotionEvent):Boolean{if(e.action!=0)return true;val a=context as? com.yeaminkabir.dam.game.GameActivity;if(e.y in 810f..920f){when{e.x<160->a?.showOurHome();e.x<300->a?.showProfile();e.x<440->a?.showRewards();e.x<580->a?.showAchievements();else->a?.showSettings()};return true};val i=((e.y-190f)/88f).toInt();if(i in 0..6&&e.y>=190f)open(i);return true}}
K

cat > "$PKG/GameActivity.kt" <<'K'
package com.yeaminkabir.dam.game
import android.app.*;import android.os.*;import com.yeaminkabir.dam.game.ui.*;import com.yeaminkabir.dam.game.scene.*;import com.yeaminkabir.dam.game.core.*
class GameActivity:Activity(){override fun onCreate(b:Bundle?){super.onCreate(b);AudioDirector.start(0);showHub()};fun showHub(){setContentView(GameHubView(this){open(it)})};fun open(i:Int){AudioDirector.start(if(i==3)1 else if(i==6)3 else 0);when(i){0->setContentView(BouGameView(this){showHub()});1->setContentView(JamaiGameView(this){showHub()});2->setContentView(ExcuseGameView(this){showHub()});3->setContentView(RunnerGameView(this){showHub()});4->setContentView(CoupleChaosView(this){showHub()});5->setContentView(ArcadeView(this){showHub()});6->setContentView(KombatGameView(this){showHub()})}};fun showOurHome(){setContentView(HomeGameView(this,{showCustomize()},{showHub()}))};fun showCustomize(){setContentView(CustomizeGameView(this){showOurHome()})};fun showProfile(){setContentView(ProfileGameView(this){showHub()})};fun showRewards(){setContentView(RewardsGameView(this){showHub()})};fun showAchievements(){setContentView(AchievementsGameView(this){showHub()})};fun showSettings(){setContentView(SettingsGameView(this){showHub()})};override fun onBackPressed(){showHub()};override fun onDestroy(){AudioDirector.stop();super.onDestroy()}}
K

# Make GameActivity the launcher so the rebuilt real-time game actually opens, while preserving old activity if present.
python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/AndroidManifest.xml');s=p.read_text()
import re
# strip launcher intent-filter from all existing activities
s=re.sub(r'<intent-filter>\s*<action android:name="android.intent.action.MAIN"\s*/>\s*<category android:name="android.intent.category.LAUNCHER"\s*/>\s*</intent-filter>','',s)
# if GameActivity exists, ensure exported true and inject launcher
pat=r'<activity android:name="com\.yeaminkabir\.dam\.game\.GameActivity"([^>]*)/>'
replacement='<activity android:name="com.yeaminkabir.dam.game.GameActivity" android:screenOrientation="portrait" android:exported="true"><intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter></activity>'
if re.search(pat,s): s=re.sub(pat,replacement,s)
elif 'com.yeaminkabir.dam.game.GameActivity' not in s: s=s.replace('</application>',replacement+'</application>')
p.write_text(s)
PY

# Add/replace GitHub Actions workflow with Gradle provisioning, so no wrapper is required.
mkdir -p .github/workflows
cat > .github/workflows/build.yml <<'Y'
name: Build Don't Angry Me APK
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
        with:
          distribution: temurin
          java-version: '17'
      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.9'
      - name: Build debug APK
        run: gradle :app:assembleDebug --stacktrace
      - uses: actions/upload-artifact@v4
        with:
          name: Dont-Angry-Me-APK
          path: app/build/outputs/apk/debug/app-debug.apk
Y

cat > README.md <<'R'
# Don't Angry Me! - Dhaka Couple Chaos

A playful Android couple-comedy game set in Dhaka.

Gameplay pillars: **TAP • RUN • CHOOSE • TEAMWORK • KOMBAT**

Modes: Bou Edition, Jamai Edition, Escape From Bou, Excuse Me Jamai!, Couple Chaos, Dhaka Arcade, Couple Kombat.

All modes are open from the start. Includes Our Home, customization, profile/progression, Daily Chaos, chests, achievements, persistent Taka/Stars/Hearts, audio settings, and About credit for Yeamin Kabir.
R

# Static sanity checks for expected final files and Kotlin brace balance.
python3 - <<'PY'
from pathlib import Path
base=Path('app/src/main/java/com/yeaminkabir/dam/game')
req=['GameActivity.kt','core/GameState.kt','core/Actor.kt','core/GameView.kt','core/ProfileStore.kt','core/AudioDirector.kt','scene/BouGameView.kt','scene/JamaiGameView.kt','scene/ExcuseGameView.kt','scene/RunnerGameView.kt','scene/CoupleChaosView.kt','scene/ArcadeView.kt','scene/KombatGameView.kt','scene/HomeGameView.kt','scene/CustomizeGameView.kt','scene/ProfileGameView.kt','scene/RewardsGameView.kt','scene/AchievementsGameView.kt','scene/SettingsGameView.kt','ui/GameHubView.kt']
missing=[x for x in req if not (base/x).exists()]
if missing: raise SystemExit('Missing final files: '+', '.join(missing))
for rel in req:
 s=(base/rel).read_text()
 if s.count('{')!=s.count('}'): raise SystemExit('Brace mismatch: '+rel)
print('Final static checks passed for',len(req),'Kotlin files')
PY

echo "STEP 5 COMPLETE: final integration generated and static checks passed."
