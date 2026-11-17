package com.yeaminkabir.dam.game.core
import android.content.Context;import android.graphics.*;import android.view.*;import kotlin.math.*
abstract class GameView(ctx:Context):View(ctx){protected val p=Paint(3);private var last=System.nanoTime();protected var W=1f;protected var H=1f
 init{isFocusable=true}
 override fun onDraw(c:Canvas){val n=System.nanoTime();val dt=((n-last)/1e9f).coerceAtMost(.033f);last=n;W=width.toFloat();H=height.toFloat();update(dt);render(c);postInvalidateOnAnimation()}
 abstract fun update(dt:Float);abstract fun render(c:Canvas)
 protected fun bg(c:Canvas,top:Int=Color.rgb(255,211,128),bottom:Int=Color.rgb(43,138,145)){p.shader=LinearGradient(0f,0f,0f,H,top,bottom,Shader.TileMode.CLAMP);c.drawRect(0f,0f,W,H,p);p.shader=null; // Dhaka skyline
 p.color=Color.argb(145,16,55,65);for(i in 0..9){val x=i*W/9;p.let{c.drawRect(x,H*.23f-(i%3)*35,x+W/7,H*.53f,it)}}
 p.color=Color.rgb(51,58,61);c.drawRect(0f,H*.68f,W,H,p);p.color=Color.rgb(245,203,64);for(i in 0..8)c.drawRect(i*W/8+20,H*.835f,i*W/8+70,H*.85f,p)}
 protected fun text(c:Canvas,s:String,x:Float,y:Float,size:Float=34f,color:Int=Color.WHITE,align:Paint.Align=Paint.Align.CENTER){p.shader=null;p.color=color;p.textSize=size;p.typeface=Typeface.DEFAULT_BOLD;p.textAlign=align;c.drawText(s,x,y,p)}
 protected fun button(c:Canvas,label:String,x:Float,y:Float,w:Float,h:Float,color:Int){p.color=color;c.drawRoundRect(x,y,x+w,y+h,30f,30f,p);text(c,label,x+w/2,y+h*.64f,27f)} }
