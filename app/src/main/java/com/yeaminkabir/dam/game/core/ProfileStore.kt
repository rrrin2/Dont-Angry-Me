package com.yeaminkabir.dam.game.core
import android.content.Context
class ProfileStore(ctx:Context){private val p=ctx.getSharedPreferences("dam_profile",0);var name=p.getString("name","Player")?:"Player";var level=p.getInt("level",1);var xp=p.getInt("xp",0);var chest=p.getInt("chest",0);var totalRuns=p.getInt("runs",0);var kombatWins=p.getInt("kw",0);fun addXp(n:Int){xp+=n;while(xp>=level*100){xp-=level*100;level++};save()};fun save(){p.edit().putString("name",name).putInt("level",level).putInt("xp",xp).putInt("chest",chest).putInt("runs",totalRuns).putInt("kw",kombatWins).apply()}}
