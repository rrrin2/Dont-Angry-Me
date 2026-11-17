#!/usr/bin/env bash
set -euo pipefail

APP_ID='com.yeaminkabir.dontangryme'
APP_NAME='Don’t Angry Me!'
PKG_DIR='app/src/main/java/com/yeaminkabir/dontangryme'

echo '== Don’t Angry Me! fresh rebuild =='
# Delete previous project contents but protect Git metadata and this running file.
find . -mindepth 1 -maxdepth 1 ! -name '.git' ! -name 'DontAngryMe_Rebuild.sh' -exec rm -rf -- {} +

mkdir -p "$PKG_DIR" app/src/main/res/drawable app/src/main/res/mipmap-hdpi app/src/main/res/values .github/workflows

cat > settings.gradle.kts <<'EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = "DontAngryMe"
include(":app")
EOF

cat > build.gradle.kts <<'EOF'
plugins {
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
}
EOF

cat > gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
EOF

cat > app/build.gradle.kts <<'EOF'
plugins { id("com.android.application"); id("org.jetbrains.kotlin.android") }

android {
    namespace = "com.yeaminkabir.dontangryme"
    compileSdk = 35
    defaultConfig {
        applicationId = "com.yeaminkabir.dontangryme"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "1.0.0"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0")
}
EOF

cat > app/src/main/AndroidManifest.xml <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:theme="@style/AppTheme" android:label="Don’t Angry Me!" android:allowBackup="true" android:supportsRtl="true">
        <activity android:name=".MainActivity" android:screenOrientation="portrait" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat > app/src/main/res/values/styles.xml <<'EOF'
<resources>
 <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
   <item name="android:fontFamily">sans</item><item name="android:colorAccent">#FFB000</item>
   <item name="android:navigationBarColor">#120F22</item><item name="android:statusBarColor">#120F22</item>
   <item name="android:windowLightStatusBar">false</item>
 </style>
</resources>
EOF

cat > "$PKG_DIR/MainActivity.kt" <<'KOTLIN'
package com.yeaminkabir.dontangryme

import android.app.*
import android.os.Bundle
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.view.*
import android.widget.*
import kotlin.math.*
import kotlin.random.Random

data class Profile(var name:String="Jamai No.1", var taka:Int=1250, var stars:Int=18, var hearts:Int=7, var high:Int=0)
data class Mode(val icon:String,val title:String,val sub:String)

class MainActivity: Activity() {
    private lateinit var root: LinearLayout
    private val profile=Profile()
    private val bg=Color.rgb(18,15,34); private val card=Color.rgb(36,28,55); private val gold=Color.rgb(255,176,0)
    private val modes=listOf(
        Mode("👠","BOU EDITION","Tap • combos • household chaos"),
        Mode("😅","JAMAI EDITION","Choose • excuse • apologise • survive"),
        Mode("🏃","ESCAPE FROM BOU","Dhaka endless runner"),
        Mode("❓","EXCUSE ME, JAMAI!","Questions • lame excuses • slapstick taps"),
        Mode("🤝","COUPLE CHAOS","Co-op Dhaka challenges"),
        Mode("🕹","ARCADE","Fast ridiculous mini-games"),
        Mode("⚡","COUPLE KOMBAT","Local battle prototype • powers • rematch")
    )
    override fun onCreate(b:Bundle?){super.onCreate(b); home()}
    private fun shell(title:String, body:(LinearLayout)->Unit){
        root=LinearLayout(this).apply{orientation=LinearLayout.VERTICAL;setPadding(28,24,28,20);setBackgroundColor(bg)}
        val top=LinearLayout(this).apply{gravity=Gravity.CENTER_VERTICAL}
        if(title!="HOME") top.addView(button("‹",70){home()})
        top.addView(text(if(title=="HOME") "DON’T ANGRY ME!" else title,22,Color.WHITE,true), LinearLayout.LayoutParams(0,-2,1f))
        top.addView(text("৳${profile.taka}  ★${profile.stars}  ♥${profile.hearts}",14,gold,true));root.addView(top)
        val scroll=ScrollView(this); val box=LinearLayout(this).apply{orientation=LinearLayout.VERTICAL;setPadding(0,18,0,30)}; body(box);scroll.addView(box);root.addView(scroll,LinearLayout.LayoutParams(-1,0,1f));setContentView(root)
    }
    private fun home()=shell("HOME") { b->
        b.addView(text("DHAKA COUPLE CHAOS",13,Color.rgb(255,110,90),true));b.addView(text("Love. Panic. Traffic. Jharu.",18,Color.LTGRAY,false));space(b,14)
        b.addView(panel("🏠  ${profile.name}\nRag  ▰▰▱▱▱     Suspicion  ▰▰▰▱▱\nApartment • Wardrobe • Daily Chaos") { profileScreen() });space(b,12)
        modes.forEach { m-> b.addView(panel("${m.icon}  ${m.title}\n${m.sub}"){ launch(m.title) }); space(b,10) }
        b.addView(panel("⚙  SETTINGS & ABOUT\nAudio • vibration • profile • credits"){settings()})
    }
    private fun launch(mode:String){when(mode){
        "ESCAPE FROM BOU"->runner();"EXCUSE ME, JAMAI!"->excuse();"COUPLE KOMBAT"->kombat();"ARCADE"->arcade();"BOU EDITION"->tapGame(true);"JAMAI EDITION"->jamai();"COUPLE CHAOS"->coop()
    }}
    private fun tapGame(bou:Boolean)=shell(if(bou)"BOU EDITION" else "TAP CHAOS") { b->
        var score=0; val s=text("Chaos: 0",22,gold,true);b.addView(s);b.addView(text(if(bou)"Tap Jamai when the timing ring flashes. Cartoon slapstick only." else "Tap!",16,Color.LTGRAY,false));space(b,40)
        val target=button("😰\nJAMAI",160){score++;profile.taka+=5;s.text="Chaos: $score   +৳5"};b.addView(target,LinearLayout.LayoutParams(-1,330));
        b.addView(text("Possible combo props: pillow • slipper • jharu • mosquito bat • cushion",14,Color.GRAY,false))
    }
    private fun jamai()=shell("JAMAI EDITION") { b->
        val q=text("BOU: ‘Who finished the biryani?’",22,Color.WHITE,true);b.addView(q);space(b,18)
        listOf("Traffic jam ate it.","I was protecting it from ants.","Must be Wi-Fi problem.","Sorry! Cha banai?").forEach { e-> b.addView(panel(e){profile.hearts++;Toast.makeText(this,"Bou is judging that excuse… ♥ +1",Toast.LENGTH_SHORT).show();q.text="BOU: ‘Hmm. Next question… why is the wet towel on the bed?’"});space(b,8)}
    }
    private fun excuse()=shell("EXCUSE ME, JAMAI!") { b->
        val lines=arrayOf("I was only checking the fridge light!","The rickshaw took a shortcut!","I thought YOU ordered the extra kebab!","My phone accidentally became silent!")
        val reaction=text("Bou: ‘Explain this!’",21,Color.WHITE,true);val streak=text("Excuse streak: 0",18,gold,true);var n=0;b.addView(reaction);b.addView(streak);space(b,20)
        b.addView(button("GENERATE LAME EXCUSE",70){n++;reaction.text="Jamai: “${lines.random()}”\nBou: ${listOf("😑","🤨","😤","😂").random()}  *pillow incoming*";streak.text="Excuse streak: $n"})
        b.addView(button("TAP JAMAI  👋",90){profile.taka+=3;Toast.makeText(this,"BONK! cartoon chaos +৳3",Toast.LENGTH_SHORT).show()})
    }
    private fun runner()=shell("ESCAPE FROM BOU") { b->
        val v=RunnerView();b.addView(v,LinearLayout.LayoutParams(-1,760));b.addView(text("Tap left/right side to dodge rickshaws, tea stalls and potholes. Collect Taka.",14,Color.LTGRAY,false));b.addView(button("RESET RUN",65){v.reset()})
    }
    inner class RunnerView:View(this){var x=.5f;var score=0;var obstacle=.25f;val p=Paint(1);init{setBackgroundColor(Color.rgb(28,42,58))}
        override fun onDraw(c:Canvas){super.onDraw(c);val w=width.toFloat();p.color=Color.DKGRAY;c.drawRect(w*.15f,0f,w*.85f,height.toFloat(),p);p.color=Color.WHITE;for(i in 0..10)c.drawRect(w*.495f,i*100f,w*.505f,i*100f+50,p);p.textAlign=Paint.Align.CENTER;p.textSize=48f;c.drawText("🏃",w*x,height*.80f,p);c.drawText("🛺",w*obstacle,height*.45f,p);p.textSize=30f;c.drawText("৳ $score",w*.5f,45f,p)}
        override fun onTouchEvent(e:android.view.MotionEvent):Boolean{if(e.action==1){x=if(e.x<width/2) max(.25f,x-.22f) else min(.75f,x+.22f);score+=10;profile.taka+=2;obstacle=listOf(.27f,.5f,.73f).random();invalidate()};return true};fun reset(){x=.5f;score=0;invalidate()}}
    private fun kombat()=shell("COUPLE KOMBAT") { b->
        var bh=100;var jh=100; val status=text("BOU ♥ $bh     JAMAI ♥ $jh",21,Color.WHITE,true);val log=text("Pick a power. First to zero loses the argument!",15,Color.LTGRAY,false);b.addView(status);b.addView(log);space(b,18)
        fun hit(fromBou:Boolean,name:String,dmg:Int){if(fromBou)jh=max(0,jh-dmg) else bh=max(0,bh-dmg);status.text="BOU ♥ $bh     JAMAI ♥ $jh";log.text="$name!  ${listOf("Dhaka crowd goes wild!","Neighbour closes the window.","Tea survives somehow.").random()}";if(bh==0||jh==0){profile.stars++;log.text+="\nMATCH OVER ★ +1"}}
        b.addView(text("BOU POWERS",14,gold,true));listOf("👠 Juta Express","🧹 Jharu Tornado","🛏 Balish Blast","⚡ Mosquito Bat Shock","🔥 Rag Max").forEach{n->b.addView(button(n,58){hit(true,n,Random.nextInt(8,18))})}
        b.addView(text("JAMAI POWERS",14,gold,true));listOf("🛡 Balish Shield","☕ Cha Break","🌹 Flower Distraction","💨 Panic Dash","💬 Lame Excuse","🙏 Ultimate Sorry").forEach{n->b.addView(button(n,58){hit(false,n,Random.nextInt(6,16))})}
        b.addView(button("REMATCH",65){kombat()})
    }
    private fun arcade()=shell("ARCADE") { b-> listOf("Mosquito Bat Mayhem","Rickshaw Reflex","Cha Catcher","Find The Missing Remote","Pillow Pop").forEach { n->b.addView(panel("🕹  $n\n30-second chaos challenge"){tapGame(false)});space(b,9)} }
    private fun coop()=shell("COUPLE CHAOS") { b-> val tasks=listOf("Get groceries home before rain","Save the rooftop laundry","Navigate Eid traffic","Catch the escaped shopping bag","Prepare guests’ cha before doorbell") ;tasks.forEachIndexed{i,t->b.addView(panel("${i+1}. $t\nTEAMWORK: TAP + CHOOSE"){profile.hearts+=2;Toast.makeText(this,"Couple Hearts +2",Toast.LENGTH_SHORT).show()});space(b,9)} }
    private fun profileScreen()=shell("OUR APARTMENT") { b->b.addView(text("🏠  Dhaka Apartment",28,Color.WHITE,true));b.addView(panel("PROFILE\n${profile.name}\nTap to rename"){editName()});b.addView(panel("WARDROBE\nBou • Jamai • colours • accessories"){Toast.makeText(this,"Wardrobe slots unlocked",Toast.LENGTH_SHORT).show()});b.addView(panel("DAILY CHAOS CHEST\nOpen for Taka / Stars / Hearts"){profile.taka+=150;profile.stars+=2;profile.hearts++;Toast.makeText(this,"৳150 ★2 ♥1",Toast.LENGTH_LONG).show()});b.addView(panel("ACHIEVEMENTS\nExcuse Artist • Dhaka Sprinter • Peace Treaty • Kombat Champion"){}) }
    private fun editName(){val e=EditText(this);e.setText(profile.name);AlertDialog.Builder(this).setTitle("Rename profile").setView(e).setPositiveButton("SAVE"){_,_->profile.name=e.text.toString().take(20).ifBlank{"Jamai No.1"};profileScreen()}.setNegativeButton("CANCEL",null).show()}
    private fun settings()=shell("SETTINGS") { b->b.addView(panel("🔊 MUSIC & SOUND\nEnergetic Dhaka comedy / metal battle hooks"){});b.addView(panel("📳 VIBRATION\nImpact feedback"){});b.addView(panel("ABOUT\nDon’t Angry Me! / Dhaka Couple Chaos\nDesigned as affectionate cartoon couple comedy.\nDeveloped by Yeamin Kabir"){}) }
    private fun text(s:String,size:Int,color:Int,bold:Boolean)=TextView(this).apply{text=s;textSize=size.toFloat();setTextColor(color);setPadding(12,10,12,10);if(bold)setTypeface(typeface,1)}
    private fun button(s:String,h:Int,click:()->Unit)=Button(this).apply{text=s;textSize=16f;isAllCaps=false;setTextColor(Color.WHITE);background=shape(Color.rgb(101,49,135),18);setOnClickListener{click()};minimumHeight=h}
    private fun panel(s:String,click:()->Unit)=TextView(this).apply{text=s;textSize=17f;setTextColor(Color.WHITE);setPadding(26,22,26,22);background=shape(card,24);setOnClickListener{click()};isClickable=true}
    private fun shape(c:Int,r:Int)=GradientDrawable().apply{setColor(c);cornerRadius=r.toFloat();setStroke(2,Color.rgb(72,55,95))}
    private fun space(b:LinearLayout,n:Int){b.addView(Space(this),LinearLayout.LayoutParams(1,n))}
}
KOTLIN

cat > .github/workflows/build.yml <<'EOF'
name: Build Don’t Angry Me APK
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
      - run: gradle :app:assembleDebug --stacktrace
      - uses: actions/upload-artifact@v4
        with:
          name: DontAngryMe-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOF

cat > README.md <<'EOF'
# Don't Angry Me! / Dhaka Couple Chaos
Fresh Android rebuild. Core modes are playable prototypes in one app: Bou Edition, Jamai Edition, Escape From Bou, Excuse Me Jamai, Couple Chaos, Arcade and Couple Kombat. Profile/apartment, currencies, daily chest and achievements are included.
EOF

# Validate Gradle files using downloaded wrapper if repo already had none: generate wrapper using installed Gradle when available.
if command -v gradle >/dev/null 2>&1; then
  gradle wrapper --gradle-version 8.9
fi

git add -A
git status --short
echo
echo 'Fresh project generated. Next: git commit -m "Fresh rebuild Don’t Angry Me" && git push origin main'
