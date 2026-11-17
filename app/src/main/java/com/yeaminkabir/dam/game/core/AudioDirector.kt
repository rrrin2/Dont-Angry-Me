package com.yeaminkabir.dam.game.core
import android.media.*
import kotlin.math.*
object AudioDirector{private var track:AudioTrack?=null;private var worker:Thread?=null;@Volatile private var running=false;var musicOn=true;var sfxOn=true
 fun start(theme:Int=0){stop();if(!musicOn)return;running=true;worker=Thread{val sr=8000;val buf=ShortArray(800);val roots=arrayOf(intArrayOf(220,277,330),intArrayOf(196,247,294),intArrayOf(165,220,247),intArrayOf(147,196,247));var phase=0.0;val a=AudioTrack.Builder().setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()).setAudioFormat(AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(sr).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()).setBufferSizeInBytes(buf.size*4).setTransferMode(AudioTrack.MODE_STREAM).build();track=a;a.play();var beat=0;while(running){val f=roots[theme%roots.size][beat%3];for(i in buf.indices){phase+=2*Math.PI*f/sr;val pulse=if(i%400<35)1800 else 0;buf[i]=(sin(phase)*850+pulse).toInt().toShort()};a.write(buf,0,buf.size);beat++};a.stop();a.release()}.apply{start()}}
 fun stop(){running=false;try{worker?.join(80)}catch(_:Exception){};worker=null;track=null}
}
