import Toybox.Application;
import Toybox.Audio;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.System;

class ScheriaSound {
    const MUSIC=0;
    const EFFECTS=1;
    const MUTED=2;
    var mMode as Number=MUSIC;
    private var mVisible as Boolean=false;
    private var mMusic as AudioResource or Null;
    private var mCue as AudioResource or Null;
    private var mStartup as Timer.Timer;
    private var mStartedAt as Number=0;

    function initialize() {
        mStartup=new Timer.Timer();
    }

    function show() as Void {
        mVisible=true;
        if (mMode==MUSIC) { mStartup.start(method(:startMusic),1100,false); }
    }

    function hide() as Void {
        mVisible=false;
        stopPlayback();
    }

    function label() as String {
        if (mMode==MUSIC) { return "Sound: Music"; }
        if (mMode==EFFECTS) { return "Sound: Effects"; }
        return "Sound: Off";
    }

    function cycle() as Void {
        stopPlayback();
        mMode=(mMode+1)%3;
        if (mMode==MUSIC && mVisible) { mStartup.start(method(:startMusic),250,false); }
    }

    function startMusic() as Void {
        if (!mVisible || mMode!=MUSIC) { return; }
        if (mMusic==null) { mMusic=Application.loadResource(Rez.Audios.ScheriaTheme) as AudioResource; }
        var song=mMusic;
        if (song!=null) {
            Audio.Output.registerStateChangeHandler(method(:onPlayback));
            mStartedAt=System.getTimer();
            Audio.Output.play(song,0);
        }
    }

    function onPlayback(state as Audio.Output.PlaybackState) as Void {
        if (state==Audio.Output.PLAYBACK_STOPPED &&
            Audio.Output.getState()==Audio.Output.PLAYBACK_STOPPED &&
            System.getTimer()-mStartedAt>=12600) {
            startMusic();
        }
    }

    function panoramaReady() as Void {
        if (mVisible && mMode==EFFECTS) { mStartup.start(method(:playCue),100,false); }
    }

    function playCue() as Void {
        if (!mVisible || mMode!=EFFECTS || Audio.Output.getState()!=Audio.Output.PLAYBACK_STOPPED) { return; }
        if (mCue==null) { mCue=Application.loadResource(Rez.Audios.Arrival) as AudioResource; }
        var effect=mCue;
        if (effect!=null) { Audio.Output.play(effect,0); }
    }

    private function stopPlayback() as Void {
        mStartup.stop();
        Audio.Output.registerStateChangeHandler(null);
        Audio.Output.stop();
    }
}
