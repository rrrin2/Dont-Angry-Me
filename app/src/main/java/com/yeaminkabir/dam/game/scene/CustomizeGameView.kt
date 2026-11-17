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
