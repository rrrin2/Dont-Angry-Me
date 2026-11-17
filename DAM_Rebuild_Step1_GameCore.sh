#!/usr/bin/env bash
set -euo pipefail
ROOT="${PWD}"
mkdir -p app/src/main/java/com/yeaminkabir/dam/game/{core,model,scene,ui}
mkdir -p app/src/main/res/{values,drawable,raw}
cat > app/src/main/java/com/yeaminkabir/dam/game/core/GameState.kt <<'K'
package com.yeaminkabir.dam.game.core
import android.content.Context
class GameState(ctx:Context){ private val p=ctx.getSharedPreferences("dam",0); var taka=p.getInt("taka",750);var stars=p.getInt("stars",5);var hearts=p.getInt("hearts",5);var rag=p.getInt("rag",10);var suspicion=p.getInt("sus",8); fun save(){p.edit().putInt("taka",taka).putInt("stars",stars).putInt("hearts",hearts).putInt("rag",rag).putInt("sus",suspicion).apply()} }
K
cat > app/src/main/java/com/yeaminkabir/dam/game/core/Actor.kt <<'K'
package com.yeaminkabir.dam.game.core
import android.graphics.*
class Actor(var x:Float,var y:Float,var color:Int,var label:String){var vx=0f;var vy=0f;var hp=100;var scale=1f;var flash=0f
 fun step(dt:Float,w:Float,h:Float){x=(x+vx*dt).coerceIn(70f,w-70f);y=(y+vy*dt).coerceIn(140f,h-100f);flash=(flash-dt).coerceAtLeast(0f)}
 fun draw(c:Canvas,p:Paint){p.color=if(flash>0)Color.WHITE else color;c.drawCircle(x,y-42*scale,27*scale,p);c.drawRoundRect(x-34*scale,y-15*scale,x+34*scale,y+68*scale,26f,26f,p);p.color=Color.WHITE;p.textSize=24f;p.textAlign=Paint.Align.CENTER;c.drawText(label,x,y+108,p)} }
K
cat > app/src/main/java/com/yeaminkabir/dam/game/core/GameView.kt <<'K'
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
K
cat > app/src/main/java/com/yeaminkabir/dam/game/core/Sfx.kt <<'K'
package com.yeaminkabir.dam.game.core
import android.media.*;import kotlin.math.*
object Sfx{ fun beep(freq:Int=440,ms:Int=90){val sr=8000;val n=sr*ms/1000;val b=ByteArray(n*2);for(i in 0 until n){val v=(sin(2*Math.PI*i*freq/sr)*7000).toInt().toShort();b[i*2]=(v.toInt() and 255).toByte();b[i*2+1]=(v.toInt() shr 8).toByte()};Thread{val a=AudioTrack.Builder().setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(sr).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()).setBufferSizeInBytes(b.size).setTransferMode(AudioTrack.MODE_STATIC).build();a.write(b,0,b.size);a.play();Thread.sleep((ms+30).toLong());a.release()}.start()} }
K
cat > /mnt/data/DAM_STEP1_READY.txt <<E
Step 1 core generated for real-time Canvas architecture at $ROOT
E
