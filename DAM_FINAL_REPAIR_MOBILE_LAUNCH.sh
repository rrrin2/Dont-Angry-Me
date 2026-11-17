#!/usr/bin/env bash
set -euo pipefail

# Run only from repository root.
[ -f app/build.gradle.kts ] || { echo 'ERROR: Run from /workspaces/Dont-Angry-Me'; exit 1; }
[ -f app/src/main/java/com/yeaminkabir/dam/game/GameActivity.kt ] || { echo 'ERROR: Step 1-5 game code not found'; exit 1; }

mkdir -p app/src/main/res/values app/src/main/res/drawable app/src/main/res/mipmap-anydpi-v26 app/src/main/res/mipmap-hdpi app/src/main/res/mipmap-mdpi app/src/main/res/mipmap-xhdpi app/src/main/res/mipmap-xxhdpi app/src/main/res/mipmap-xxxhdpi

# 1) Replace manifest completely. This removes duplicate/invalid launchers left by earlier scripts.
cat > app/src/main/AndroidManifest.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:allowBackup="true"
        android:hardwareAccelerated="true"
        android:icon="@drawable/ic_launcher_dam"
        android:roundIcon="@drawable/ic_launcher_dam_round"
        android:label="Don't Angry Me!"
        android:supportsRtl="true"
        android:theme="@style/AppTheme">
        <activity
            android:name="com.yeaminkabir.dam.game.GameActivity"
            android:exported="true"
            android:screenOrientation="portrait">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
XML

# 2) Premium warm-dark theme and launch window.
cat > app/src/main/res/values/styles.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowFullscreen">true</item>
        <item name="android:windowActionModeOverlay">true</item>
        <item name="android:navigationBarColor">#071E25</item>
        <item name="android:windowLightNavigationBar">false</item>
        <item name="android:colorAccent">#FFC857</item>
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
</resources>
XML
cat > app/src/main/res/drawable/launch_background.xml <<'XML'
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="270" android:startColor="#F6AE63" android:endColor="#126B73" />
</shape>
XML

# 3) Purpose-designed launcher icon: coral heart + teal speech bubble + gold chaos spark.
cat > app/src/main/res/drawable/ic_launcher_dam.xml <<'XML'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#071E25" android:pathData="M10,8h88a10,10 0,0 1,10 10v72a10,10 0,0 1,-10 10h-88a10,10 0,0 1,-10 -10v-72a10,10 0,0 1,10 -10z"/>
    <path android:fillColor="#126B73" android:pathData="M18,20h72a9,9 0,0 1,9 9v44a9,9 0,0 1,-9 9h-29l-13,12 2,-12h-32a9,9 0,0 1,-9 -9v-44a9,9 0,0 1,9 -9z"/>
    <path android:fillColor="#EF535A" android:pathData="M54,72 C38,62 27,53 27,41 C27,30 41,26 54,39 C67,26 81,30 81,41 C81,53 70,62 54,72z"/>
    <path android:fillColor="#FFC857" android:pathData="M86,18l3,7 7,3 -7,3 -3,7 -3,-7 -7,-3 7,-3z"/>
    <path android:fillColor="#FFF6DF" android:pathData="M37,47h7v7h-7zM64,47h7v7h-7z"/>
</vector>
XML
cat > app/src/main/res/drawable/ic_launcher_dam_round.xml <<'XML'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#071E25" android:pathData="M54,4a50,50 0,1 0,0.01 0z"/>
    <path android:fillColor="#126B73" android:pathData="M24,25h60a9,9 0,0 1,9 9v34a9,9 0,0 1,-9 9h-24l-12,11 2,-11h-26a9,9 0,0 1,-9 -9v-34a9,9 0,0 1,9 -9z"/>
    <path android:fillColor="#EF535A" android:pathData="M54,69 C39,60 29,52 29,42 C29,32 42,29 54,40 C66,29 79,32 79,42 C79,52 69,60 54,69z"/>
    <path android:fillColor="#FFC857" android:pathData="M84,18l3,7 7,3 -7,3 -3,7 -3,-7 -7,-3 7,-3z"/>
</vector>
XML

# 4) Remove automatic background audio startup from Activity lifecycle. Audio can be started by gameplay/settings later.
# This avoids device-specific AudioTrack launch crashes while keeping SFX/gameplay intact.
python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/java/com/yeaminkabir/dam/game/GameActivity.kt')
s=p.read_text()
s=s.replace('AudioDirector.start(0);showHub()', 'showHub()')
s=s.replace('AudioDirector.start(if(i==3)1 else if(i==6)3 else 0);', '')
s=s.replace('override fun onDestroy(){AudioDirector.stop();super.onDestroy()}', 'override fun onDestroy(){try{AudioDirector.stop()}catch(_:Exception){};super.onDestroy()}')
p.write_text(s)
PY

# 5) Make SFX device-safe so an audio failure never closes the game.
python3 - <<'PY'
from pathlib import Path
p=Path('app/src/main/java/com/yeaminkabir/dam/game/core/Sfx.kt')
s=p.read_text()
if 'try{' not in s:
    s=s.replace('Thread{val a=', 'Thread{try{val a=')
    s=s.replace('a.release()}.start()', 'a.release()}catch(_:Throwable){} }.start()')
p.write_text(s)
PY

# 6) Final launcher/game sanity checks.
python3 - <<'PY'
from pathlib import Path
import re
m=Path('app/src/main/AndroidManifest.xml').read_text()
assert m.count('android.intent.action.MAIN') == 1, 'Manifest must have exactly one MAIN activity'
assert m.count('android.intent.category.LAUNCHER') == 1, 'Manifest must have exactly one LAUNCHER activity'
assert 'com.yeaminkabir.dam.game.GameActivity' in m
assert '@drawable/ic_launcher_dam' in m
activity=Path('app/src/main/java/com/yeaminkabir/dam/game/GameActivity.kt').read_text()
assert 'class GameActivity' in activity and 'showHub()' in activity
print('PASS: one launcher activity, icon configured, GameActivity present')
PY

# 7) Keep the proven GitHub Actions build flow.
mkdir -p .github/workflows
cat > .github/workflows/build.yml <<'YAML'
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
      - name: Clean and build APK
        run: gradle clean :app:assembleDebug --stacktrace
      - uses: actions/upload-artifact@v4
        with:
          name: Dont-Angry-Me-Mobile-Fixed-APK
          path: app/build/outputs/apk/debug/app-debug.apk
YAML

echo 'MOBILE REPAIR COMPLETE'
echo 'Launcher manifest rebuilt, designed icon installed, startup audio crash path removed, build workflow updated.'
