package com.yeaminkabir.dam.game.core
import android.content.Context
class GameState(ctx:Context){ private val p=ctx.getSharedPreferences("dam",0); var taka=p.getInt("taka",750);var stars=p.getInt("stars",5);var hearts=p.getInt("hearts",5);var rag=p.getInt("rag",10);var suspicion=p.getInt("sus",8); fun save(){p.edit().putInt("taka",taka).putInt("stars",stars).putInt("hearts",hearts).putInt("rag",rag).putInt("sus",suspicion).apply()} }
