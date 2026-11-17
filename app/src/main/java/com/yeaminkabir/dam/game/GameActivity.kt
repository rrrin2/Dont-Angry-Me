package com.yeaminkabir.dam.game
import android.app.*;import android.os.*;import com.yeaminkabir.dam.game.ui.*;import com.yeaminkabir.dam.game.scene.*
class GameActivity:Activity(){override fun onCreate(b:Bundle?){super.onCreate(b);showHub()};fun showHub(){setContentView(GameHubView(this){open(it)})};fun open(i:Int){when(i){0->setContentView(BouGameView(this){showHub()});1->setContentView(JamaiGameView(this){showHub()});2->setContentView(ExcuseGameView(this){showHub()});else->setContentView(ComingSoonView(this,i){showHub()})}};override fun onBackPressed(){showHub()}}
