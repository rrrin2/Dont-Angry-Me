package com.yeaminkabir.dam.game.core
import android.graphics.*
class Actor(var x:Float,var y:Float,var color:Int,var label:String){var vx=0f;var vy=0f;var hp=100;var scale=1f;var flash=0f
 fun step(dt:Float,w:Float,h:Float){x=(x+vx*dt).coerceIn(70f,w-70f);y=(y+vy*dt).coerceIn(140f,h-100f);flash=(flash-dt).coerceAtLeast(0f)}
 fun draw(c:Canvas,p:Paint){p.color=if(flash>0)Color.WHITE else color;c.drawCircle(x,y-42*scale,27*scale,p);c.drawRoundRect(x-34*scale,y-15*scale,x+34*scale,y+68*scale,26f,26f,p);p.color=Color.WHITE;p.textSize=24f;p.textAlign=Paint.Align.CENTER;c.drawText(label,x,y+108,p)} }
