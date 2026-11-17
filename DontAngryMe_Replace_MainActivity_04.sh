#!/usr/bin/env bash
set -euo pipefail
F='app/src/main/java/com/yeaminkabir/dontangryme/MainActivity.kt'
cat > "$F" <<'KOTLIN'
package com.yeaminkabir.dontangryme

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast

class MainActivity : Activity() {
    private lateinit var root: LinearLayout
    private var taka: Int = 1250
    private var stars: Int = 18
    private var hearts: Int = 7
    private val bg: Int = Color.rgb(18, 15, 34)
    private val card: Int = Color.rgb(36, 28, 55)
    private val gold: Int = Color.rgb(255, 176, 0)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showHome()
    }

    private fun screen(title: String, content: (LinearLayout) -> Unit) {
        root = LinearLayout(this)
        root.orientation = LinearLayout.VERTICAL
        root.setPadding(28, 24, 28, 20)
        root.setBackgroundColor(bg)

        val header = LinearLayout(this)
        header.gravity = Gravity.CENTER_VERTICAL
        if (title != "HOME") header.addView(makeButton("‹ BACK") { showHome() })
        val heading = makeText(if (title == "HOME") "DON'T ANGRY ME!" else title, 21, Color.WHITE)
        header.addView(heading, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        header.addView(makeText("৳$taka  ★$stars  ♥$hearts", 13, gold))
        root.addView(header)

        val scroll = ScrollView(this)
        val body = LinearLayout(this)
        body.orientation = LinearLayout.VERTICAL
        body.setPadding(0, 18, 0, 30)
        content(body)
        scroll.addView(body)
        root.addView(scroll, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
        setContentView(root)
    }

    private fun showHome() {
        screen("HOME") { body ->
            body.addView(makeText("DHAKA COUPLE CHAOS", 15, Color.rgb(255, 120, 90)))
            body.addView(makeText("Tap • Run • Choose • Teamwork • Kombat", 17, Color.LTGRAY))
            addCard(body, "🏠 OUR APARTMENT\nProfile • rewards • wardrobe • daily chest") { showApartment() }
            addCard(body, "👠 BOU EDITION\nTap and combo cartoon household chaos") { showTap("BOU EDITION") }
            addCard(body, "😅 JAMAI EDITION\nChoose excuses, apologise and survive") { showJamai() }
            addCard(body, "🏃 ESCAPE FROM BOU\nDhaka runner challenge") { showRunner() }
            addCard(body, "❓ EXCUSE ME, JAMAI!\nRandom questions and ridiculous excuses") { showExcuse() }
            addCard(body, "🤝 COUPLE CHAOS\nCo-op Dhaka problems") { showCoop() }
            addCard(body, "🕹 ARCADE\nQuick chaos mini-games") { showArcade() }
            addCard(body, "⚡ COUPLE KOMBAT\nBou powers vs Jamai powers") { showKombat() }
            addCard(body, "⚙ SETTINGS & ABOUT\nSound • vibration • credits") { showSettings() }
        }
    }

    private fun showTap(title: String) {
        screen(title) { body ->
            var score: Int = 0
            val scoreView = makeText("Chaos: 0", 24, gold)
            body.addView(scoreView)
            body.addView(makeText("Tap Jamai. Every tap earns Taka. Cartoon slapstick only.", 16, Color.LTGRAY))
            body.addView(makeButton("😰  TAP JAMAI") {
                score = score + 1
                taka = taka + 5
                scoreView.text = "Chaos: $score    +৳5"
            })
        }
    }

    private fun showJamai() {
        screen("JAMAI EDITION") { body ->
            val question = makeText("BOU: Who finished the biryani?", 21, Color.WHITE)
            body.addView(question)
            val answers = listOf("Traffic jam ate it.", "I protected it from ants.", "Must be a Wi-Fi problem.", "Sorry! Cha banai?")
            for (answer in answers) addCard(body, answer) {
                hearts = hearts + 1
                question.text = "BOU: Hmm... why is the wet towel on the bed?"
                Toast.makeText(this, "Couple Heart +1", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private fun showExcuse() {
        screen("EXCUSE ME, JAMAI!") { body ->
            val excuses = listOf("The rickshaw took a shortcut!", "My phone accidentally became silent!", "I was checking the fridge light!", "I thought YOU ordered the extra kebab!")
            val result = makeText("BOU: Explain this!", 20, Color.WHITE)
            body.addView(result)
            body.addView(makeButton("GENERATE LAME EXCUSE") { result.text = "JAMAI: ${excuses.random()}\nBOU: 🤨  Pillow incoming!" })
            body.addView(makeButton("👋 CARTOON BONK") { taka = taka + 3; Toast.makeText(this, "+৳3", Toast.LENGTH_SHORT).show() })
        }
    }

    private fun showRunner() {
        screen("ESCAPE FROM BOU") { body ->
            var lane: Int = 2
            var distance: Int = 0
            val state = makeText("Lane: CENTER    Distance: 0 m\n🏃     🛺     🕳", 22, Color.WHITE)
            body.addView(state)
            fun refresh() { state.text = "Lane: ${if (lane == 1) "LEFT" else if (lane == 2) "CENTER" else "RIGHT"}    Distance: $distance m\n🏃     🛺     🕳" }
            body.addView(makeButton("⬅ MOVE LEFT") { if (lane > 1) lane = lane - 1; distance = distance + 10; taka = taka + 2; refresh() })
            body.addView(makeButton("MOVE RIGHT ➡") { if (lane < 3) lane = lane + 1; distance = distance + 10; taka = taka + 2; refresh() })
            body.addView(makeText("Dodge Dhaka traffic, potholes and tea stalls. Runner visuals will be expanded after the stable build.", 15, Color.LTGRAY))
        }
    }

    private fun showKombat() {
        screen("COUPLE KOMBAT") { body ->
            var bouHp: Int = 100
            var jamaiHp: Int = 100
            val state = makeText("BOU ♥ 100     JAMAI ♥ 100", 21, Color.WHITE)
            body.addView(state)
            fun update() { state.text = "BOU ♥ $bouHp     JAMAI ♥ $jamaiHp" }
            val bouPowers = listOf("👠 Juta Express", "🧹 Jharu Tornado", "🛏 Balish Blast", "⚡ Mosquito Bat Shock", "🔥 Rag Max")
            body.addView(makeText("BOU POWERS", 16, gold))
            for (power in bouPowers) body.addView(makeButton(power) { jamaiHp = (jamaiHp - 12).coerceAtLeast(0); update() })
            val jamaiPowers = listOf("🛡 Balish Shield", "☕ Cha Break", "🌹 Flower Distraction", "💨 Panic Dash", "💬 Lame Excuse", "🙏 Ultimate Sorry")
            body.addView(makeText("JAMAI POWERS", 16, gold))
            for (power in jamaiPowers) body.addView(makeButton(power) { bouHp = (bouHp - 10).coerceAtLeast(0); update() })
            body.addView(makeButton("REMATCH") { showKombat() })
        }
    }

    private fun showCoop() {
        screen("COUPLE CHAOS") { body ->
            val tasks = listOf("Save rooftop laundry before rain", "Get groceries home through traffic", "Prepare cha before guests arrive", "Catch the escaped shopping bag")
            for (task in tasks) addCard(body, "🤝 $task\nTAP + CHOOSE challenge") { hearts = hearts + 2; Toast.makeText(this, "Couple Hearts +2", Toast.LENGTH_SHORT).show() }
        }
    }

    private fun showArcade() {
        screen("ARCADE") { body ->
            val games = listOf("Mosquito Bat Mayhem", "Rickshaw Reflex", "Cha Catcher", "Find The Missing Remote", "Pillow Pop")
            for (game in games) addCard(body, "🕹 $game\nQuick challenge") { showTap(game) }
        }
    }

    private fun showApartment() {
        screen("OUR APARTMENT") { body ->
            addCard(body, "🏠 DHAKA APARTMENT\nInteractive home hub") { }
            addCard(body, "👕 WARDROBE\nBou • Jamai • colours • accessories") { Toast.makeText(this, "Wardrobe ready", Toast.LENGTH_SHORT).show() }
            addCard(body, "🎁 DAILY CHAOS CHEST\nTap to open") { taka = taka + 150; stars = stars + 2; hearts = hearts + 1; Toast.makeText(this, "৳150 ★2 ♥1", Toast.LENGTH_LONG).show() }
            addCard(body, "🏆 ACHIEVEMENTS\nExcuse Artist • Dhaka Sprinter • Peace Treaty • Kombat Champion") { }
        }
    }

    private fun showSettings() {
        screen("SETTINGS") { body ->
            addCard(body, "🔊 MUSIC & SOUND\nDhaka comedy themes • metal Kombat direction") { }
            addCard(body, "📳 VIBRATION\nImpact feedback") { }
            addCard(body, "ABOUT\nDon't Angry Me! / Dhaka Couple Chaos\nAffectionate cartoon couple comedy\nDeveloped by Yeamin Kabir") { }
        }
    }

    private fun makeText(value: String, size: Int, color: Int): TextView {
        return TextView(this).apply { text = value; textSize = size.toFloat(); setTextColor(color); setPadding(16, 14, 16, 14) }
    }

    private fun makeButton(label: String, action: () -> Unit): Button {
        return Button(this).apply { text = label; isAllCaps = false; setTextColor(Color.WHITE); textSize = 16f; background = rounded(Color.rgb(101, 49, 135)); setOnClickListener { action() } }
    }

    private fun addCard(parent: LinearLayout, label: String, action: () -> Unit) {
        val view = makeText(label, 17, Color.WHITE)
        view.background = rounded(card)
        view.setOnClickListener { action() }
        parent.addView(view, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { setMargins(0, 8, 0, 8) })
    }

    private fun rounded(color: Int): GradientDrawable {
        return GradientDrawable().apply { setColor(color); cornerRadius = 22f; setStroke(2, Color.rgb(72, 55, 95)) }
    }
}
KOTLIN

git add "$F"
git commit -m "Replace MainActivity with clean compile-safe implementation"
git push origin main
