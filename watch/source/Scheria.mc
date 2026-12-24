import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.System;

class ScheriaApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new ScheriaView();
        return [view, new ScheriaInput(view)];
    }
}

class ScheriaView extends WatchUi.View {
    const PAN_SIDE=160;
    const WALK_SPEED=6.9f;
    const FIND_RADIUS=6.0f;
    const HUD_OFF=0;
    const HUD_HINT=1;
    const HUD_FOUND=2;
    const HUD_ENDING=3;
    var mHud as Number=HUD_OFF;
    var mFound as Number=0;
    private var mPlace as Number=0;
    private var mNearest as Number=0;
    private var mHudTimer as Timer.Timer;
    private var mPanels as Array<BufferedBitmap> or Null;
    var mPanSector as Number=-1;
    var mPanReady as Boolean=false;
    private var mSound as ScheriaSound;
    var mMenuOpen as Boolean=false;
    var mMenuRow as Number=0;
    private var mMenuLabels as Array<String> = ["Resume","Island map","Sound","Quit Scheria"];
    var mPanX as Number=0;
    private var mPanGoal as Number=0;
    private var mPanYaw as Float=0.0f;
    private var mPanMoving as Boolean=false;
    private var mPanStartMs as Number=0;
    private var mPanFirstFrame as Boolean=false;
    private var mPanDragFrames as Number=0;
    private var mPanDragTotalMs as Number=0;
    private var mPanDragMaxMs as Number=0;
    private var mPanDragReport as Boolean=false;
    private var mPanDragging as Boolean=false;
    private var mPanDragX as Number=0;
    private var mPanDragColumn as Number=0;
    private var mPanTimer as Timer.Timer;
    const SAND = 0xc2a47e;
    const STONE = 0xb58e68;
    const DARK_STONE = 0x8a6858;
    var mPlayerX as Float = IslandData.ROUTE_X[0].toFloat();
    var mPlayerZ as Float = IslandData.ROUTE_Z[0].toFloat();
    var mHeading as Float = .16f;
    var mRebuilds as Number = 0;
    var mHeldX as Float = 0.0f;
    var mHeldY as Float = 0.0f;
    var mHeldZ as Float = 0.0f;
    var mHeldCos as Float = 1.0f;
    var mHeldSin as Float = 0.0f;
    private var mDestinationX as Float = 0.0f;
    private var mDestinationZ as Float = 0.0f;
    private var mWalking as Boolean = false;
    private var mWalkMs as Number = 0;
    private var mBuffers as Array<BufferedBitmap> or Null;
    private var mFront as Number = 0;
    private var mReady as Boolean = false;
    private var mWidth as Number = 0;
    private var mHeight as Number = 0;
    private var mRenderTimer as Timer.Timer;
    private var mRenderRow as Number = -2;
    private var mColumn as Number = 0;
    private var mRow as Number = 0;
    var mMap as Boolean = false;
    var mTerrainDraws as Number = 0;
    var mShadowDraws as Number = 0;
    private var mRidge as BitmapResource;
    private var mSky as BitmapResource;
    private var mOlive as BitmapResource;
    private var mPoplar as BitmapResource;
    private var mBoat as BitmapResource;
    private var mSilverDog as BitmapResource;
    private var mGoldDog as BitmapResource;
    private var mShip as BitmapResource;
    private var mRigging as BitmapResource;
    private var mAthena as BitmapResource;
    private var mRock as BitmapResource;
    private var mReeds as BitmapResource;
    private var mWell as BitmapResource;
    private var mNausicaa as BitmapResource;
    private var mHero as Array<BitmapResource>;

    private var mCamX as Float = 0.0f;
    private var mCamY as Float = 0.0f;
    private var mCamZ as Float = 0.0f;
    private var mCos as Float = 1.0f;
    private var mSin as Float = 0.0f;
    private var mHalf as Float = 1.0f;
    private var mHorizon as Float = 1.0f;
    private var mFocus as Float = 1.0f;
    private var mPoints as Array<[Numeric, Numeric]> = [[0,0],[0,0],[0,0],[0,0]];
    private var mPlayerShadow as Array<[Numeric, Numeric]> = [[0,0],[0,0],[0,0],[0,0],[0,0],[0,0]];
    private var mClipDepths as Array<Float> = [0.0f,0.0f,0.0f,0.0f];
    private var mClipSides as Array<Float> = [0.0f,0.0f,0.0f,0.0f];
    private var mClipHeights as Array<Float> = [0.0f,0.0f,0.0f,0.0f];
    private var mTileRadius as Float = 2.0f;
    private var mClip3 as Array<[Numeric, Numeric]>;
    private var mClip4 as Array<[Numeric, Numeric]>;
    private var mClip5 as Array<[Numeric, Numeric]> = [[0,0],[0,0],[0,0],[0,0],[0,0]];
    private var mLand as Array<Number> = [0x708a51,0x748e55,0x6f8950,0x779257];

    function initialize() {
        View.initialize();
        mClip3=[mClip5[0],mClip5[1],mClip5[2]];
        mClip4=[mClip5[0],mClip5[1],mClip5[2],mClip5[3]];
        mRenderTimer = new Timer.Timer();
        mHudTimer = new Timer.Timer();
        var found=Application.Storage.getValue("found");
        if (found instanceof Number && foundCount(found)<IslandData.STOPS.size()) { mFound=found; }
        mPanTimer = new Timer.Timer();
        mSound=new ScheriaSound();
        mRidge=WatchUi.loadResource(Rez.Drawables.Ridge) as BitmapResource;
        mSky=WatchUi.loadResource(Rez.Drawables.Sky) as BitmapResource;
        mOlive=WatchUi.loadResource(Rez.Drawables.Olive) as BitmapResource;
        mPoplar=WatchUi.loadResource(Rez.Drawables.Poplar) as BitmapResource;
        mBoat=WatchUi.loadResource(Rez.Drawables.Boat) as BitmapResource;
        mSilverDog=WatchUi.loadResource(Rez.Drawables.SilverDog) as BitmapResource;
        mGoldDog=WatchUi.loadResource(Rez.Drawables.GoldDog) as BitmapResource;
        mShip=WatchUi.loadResource(Rez.Drawables.BeachedShip) as BitmapResource;
        mRigging=WatchUi.loadResource(Rez.Drawables.Rigging) as BitmapResource;
        mAthena=WatchUi.loadResource(Rez.Drawables.Athena) as BitmapResource;
        mRock=WatchUi.loadResource(Rez.Drawables.Rock) as BitmapResource;
        mReeds=WatchUi.loadResource(Rez.Drawables.Reeds) as BitmapResource;
        mWell=WatchUi.loadResource(Rez.Drawables.Well) as BitmapResource;
        mNausicaa=WatchUi.loadResource(Rez.Drawables.Nausicaa) as BitmapResource;
        mHero = [
            WatchUi.loadResource(Rez.Drawables.Hero0) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero1) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero2) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero3) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero4) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero5) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero6) as BitmapResource,
            WatchUi.loadResource(Rez.Drawables.Hero7) as BitmapResource
        ];
    }

    function onLayout(dc as Dc) as Void {
        if (mBuffers != null) { return; }
        mWidth = dc.getWidth();
        mHeight = dc.getHeight();
        var width = mWidth/2;
        var height = mHeight/2;
        mBuffers = [
            Graphics.createBufferedBitmap({:width=>width,:height=>height}).get() as BufferedBitmap,
            Graphics.createBufferedBitmap({:width=>width,:height=>height}).get() as BufferedBitmap
        ];
    }

    function onShow() as Void {
        mSound.show();
        if (!mReady) { System.println("#SC launch pano-audio-check"); recenter(); }
        if (mHud!=HUD_OFF) { showHud(mHud); }
    }

    function onHide() as Void {
        mSound.hide();
        stopWalking();
        mHudTimer.stop();
        mPanTimer.stop();
        mPanMoving=false;
        if (mPanSector>=0 || mPanReady) { exitPanorama(); }
        mPanSector=-1;
        mRenderTimer.stop();
        mRenderRow = -2;
    }

    private function stopWalking() as Void {
        if (mWalking) {
            mWalking = false;
            hint();
        }
    }

    private function foundCount(found as Number) as Number {
        var count=0;
        for (var s=0;s<IslandData.STOPS.size();s++) { count+=(found>>s)&1; }
        return count;
    }

    private function showHud(hud as Number) as Void {
        mHud=hud;
        mHudTimer.stop();
        mHudTimer.start(method(:hudDone),hud==HUD_HINT ? 3000 : 7000,false);
        WatchUi.requestUpdate();
    }

    private function hint() as Void {
        if (mHud<=HUD_HINT) { showHud(HUD_HINT); }
    }

    function hudDone() as Void {
        if (mHud==HUD_FOUND && foundCount(mFound)==IslandData.STOPS.size()) { showHud(HUD_ENDING); return; }
        mHud=HUD_OFF;
        WatchUi.requestUpdate();
    }

    private function isFound(place as Number) as Boolean {
        return (mFound>>place)&1==1;
    }

    private function lookForPlaces() as Void {
        var closest=100000.0f;
        for (var s=0;s<IslandData.STOPS.size();s++) {
            var stop=IslandData.STOPS[s];
            var dx=IslandData.ROUTE_X[stop]-mPlayerX;
            var dz=IslandData.ROUTE_Z[stop]-mPlayerZ;
            var distance=dx*dx+dz*dz;
            if (distance<closest) { mNearest=s; closest=distance; }
        }
        if (closest>FIND_RADIUS*FIND_RADIUS || isFound(mNearest)) { return; }
        mPlace=mNearest;
        mFound|=1<<mPlace;
        Application.Storage.setValue("found",mFound);
        mSound.chime();
        if (Attention has :vibrate) { Attention.vibrate([new Attention.VibeProfile(60,200)]); }
        showHud(HUD_FOUND);
    }

    function dragPanorama(event as DragEvent) as Boolean {
        if (mMenuOpen) { return true; }
        if (!mPanReady) { return mPanSector>=0; }
        var kind=event.getType();
        var x=event.getCoordinates()[0];
        if (kind==DRAG_TYPE_START) {
            mPanTimer.stop();
            mPanMoving=false;
            mPanDragging=true;
            mPanDragX=x;
            mPanDragColumn=mPanX;
            mPanDragFrames=0;
            mPanDragTotalMs=0;
            mPanDragMaxMs=0;
            mPanDragReport=false;
        }
        if (!mPanDragging) { return true; }
        var next=mPanDragColumn+(mPanDragX-x)*PAN_SIDE/mWidth;
        if (next!=mPanX) {
            mPanX=next;
            mPanGoal=next;
            WatchUi.requestUpdate();
        }
        if (kind==DRAG_TYPE_STOP) {
            mPanDragging=false;
            mPanDragReport=next!=mPanDragColumn || mPanDragFrames>0;
            if (mPanDragReport) { WatchUi.requestUpdate(); }
        }
        return true;
    }

    function turn(direction as Number) as Void {
        if (mPanSector>=0) { return; }
        if (mPanReady) {
            mPanDragging=false;
            mPanGoal+=direction*64;
            if (!mPanMoving) {
                mPanMoving=true;
                mPanTimer.start(method(:panTick),50,true);
            }
            panTick();
            return;
        }
        stopWalking();
        mHeading += direction*.25f;
        hint();
        WatchUi.requestUpdate();
    }

    function toggleMap() as Void {
        if (mPanSector>=0) { return; }
        if (mPanReady) { exitPanorama(); }
        stopWalking();
        mMap = !mMap;
        WatchUi.requestUpdate();
    }

    function back() as Void {
        if (mMenuOpen) {
            mMenuOpen=false;
            WatchUi.requestUpdate();
        } else if (mPanSector>=0) {
            mRenderTimer.stop();
            mRenderRow=-2;
            mPanSector=-1;
            exitPanorama();
        } else if (mPanReady) {
            exitPanorama();
        } else if (mMap) {
            toggleMap();
        }
    }

    function openMenu() as Void {
        stopWalking();
        if (mPanReady || mPanSector>=0) { back(); }
        mMap=false;
        mMenuRow=0;
        mMenuOpen=true;
        WatchUi.requestUpdate();
    }

    function moveMenu(step as Number) as Void {
        mMenuRow=(mMenuRow+step+mMenuLabels.size())%mMenuLabels.size();
        WatchUi.requestUpdate();
    }

    function selectMenu(row as Number) as Void {
        if (row==3) { mSound.hide(); System.exit(); }
        if (row==2) { mSound.cycle(); WatchUi.requestUpdate(); return; }
        mMenuOpen=false;
        mMap=row==1;
        WatchUi.requestUpdate();
    }

    private function drawMenu(dc as Dc,w as Number,h as Number) as Void {
        dc.setColor(0xffedbf,0x1c3444);
        dc.clear();
        dc.drawText(w*.5f,h*.16f,Graphics.FONT_SMALL,"Scheria",Graphics.TEXT_JUSTIFY_CENTER);
        for (var row=0;row<mMenuLabels.size();row++) {
            var y=h*(.30f+row*.12f);
            dc.setColor(row==mMenuRow ? 0x516d72 : 0x2c4b59,Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(w*.22f,y,w*.56f,h*.10f,8);
            dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
            dc.drawText(w*.5f,y+h*.014f,Graphics.FONT_XTINY,row==2?mSound.label():mMenuLabels[row],Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    private function packedAt(x as Float,z as Float) as Number {
        return cell(Math.floor((x-IslandData.WEST)*.25f).toNumber(),
                    Math.floor((z-IslandData.SOUTH)*.25f).toNumber());
    }

    private function atCauseway(x as Float,z as Float) as Boolean {
        return x>=18.65f && x<=23.35f && z>=70.0f && z<=96.0f;
    }

    private function elevation(x as Float,z as Float) as Float {
        if (atCauseway(x,z)) { return .15f; }
        var col=Math.floor((x-IslandData.WEST)*.25f).toNumber();
        var row=Math.floor((z-IslandData.SOUTH)*.25f).toNumber();
        var packed=cell(col,row);
        if (packed==0) { return -.27f; }
        var shape=hillShape(col,row);
        if (shape==0) { return (packed/4)*.25f; }
        var u=(x-(IslandData.WEST+col*4))*.25f;
        var v=(z-(IslandData.SOUTH+row*4))*.25f;
        var a=shape&63;
        var b=(shape>>6)&63;
        var c=(shape>>12)&63;
        var d=(shape>>18)&63;
        return (u>=v ? a+(b-a)*u+(c-b)*v : a+(c-d)*u+(d-a)*v)*.25f;
    }

    private function canWalk(x as Float,z as Float) as Boolean {
        if (z>86.6f && z<87.3f && x>11.6f && x<30.4f && (x<19.45f || x>22.55f)) { return false; }
        return atCauseway(x,z) || packedAt(x,z)!=0;
    }

    function tap(x as Number,y as Number) as Void {
        if (mMenuOpen) {
            if (x>=mWidth*.22f && x<=mWidth*.78f && y>=mHeight*.30f && y<mHeight*.76f) {
                var row=Math.floor((y/mHeight.toFloat()-.30f)/.12f).toNumber();
                if (y<mHeight*(.40f+row*.12f)) { selectMenu(row); }
            }
            return;
        }
        if (mPanReady) { return; }
        if (mRenderRow>=-1) { return; }
        if (mMap) { toggleMap(); return; }
        if (y<mHeight*.22f) { openMenu(); return; }
        if (!mReady || y<=mHorizon*2.0f) { return; }
        var side = (x*.5f-mHalf)/mFocus;
        var down = (y*.5f-mHorizon)/mFocus;
        for (var depth=1.0f;depth<=39.0f;depth+=.35f) {
            var across=depth*side;
            var targetX=mHeldX+depth*mHeldSin+across*mHeldCos;
            var targetZ=mHeldZ+depth*mHeldCos-across*mHeldSin;
            if (mHeldY-depth*down>elevation(targetX,targetZ)) { continue; }
            if (!canWalk(targetX,targetZ)) { return; }
            var dx=targetX-mPlayerX;
            var dz=targetZ-mPlayerZ;
            if (dx*dx+dz*dz<.09f) { return; }
            mDestinationX=targetX;
            mDestinationZ=targetZ;
            mHeading=Math.atan2(dx,dz).toFloat();
            if (!mWalking) {
                mWalking=true;
                mWalkMs=System.getTimer();
                if (mHud==HUD_HINT) { mHud=HUD_OFF; mHudTimer.stop(); }
            }
            WatchUi.requestUpdate();
            return;
        }
    }

    private function walk() as Void {
        var now=System.getTimer();
        var stride=(now-mWalkMs)*.001f*WALK_SPEED;
        if (stride>.7f) { stride=.7f; }
        mWalkMs=now;
        var dx=mDestinationX-mPlayerX;
        var dz=mDestinationZ-mPlayerZ;
        var length=Math.sqrt(dx*dx+dz*dz).toFloat();
        var fraction=length>stride ? stride/length : 1.0f;
        var nx=mPlayerX+dx*fraction;
        var nz=mPlayerZ+dz*fraction;
        if (!canWalk(nx,nz)) { stopWalking(); return; }
        mPlayerX=nx;
        mPlayerZ=nz;
        lookForPlaces();
        if (fraction==1.0f) { stopWalking(); }
    }

    function panorama() as Void {
        if (mPanSector>=0) { return; }
        if (mPanReady) { exitPanorama(); return; }
        if (!mReady || mRenderRow>=-1) { return; }
        mPanStartMs=System.getTimer();
        mPanFirstFrame=true;
        stopWalking();
        mMap=false;
        if (mPanels==null) {
            mPanels=[
                Graphics.createBufferedBitmap({:width=>PAN_SIDE,:height=>PAN_SIDE}).get() as BufferedBitmap,
                Graphics.createBufferedBitmap({:width=>PAN_SIDE,:height=>PAN_SIDE}).get() as BufferedBitmap,
                Graphics.createBufferedBitmap({:width=>PAN_SIDE,:height=>PAN_SIDE}).get() as BufferedBitmap,
                Graphics.createBufferedBitmap({:width=>PAN_SIDE,:height=>PAN_SIDE}).get() as BufferedBitmap
            ];
        }
        mPanX=0;
        mPanGoal=0;
        mPanYaw=mHeading;
        mSin=Math.sin(mHeading).toFloat();
        mCos=Math.cos(mHeading).toFloat();
        mCamX=mPlayerX-mSin*5.5f;
        mCamZ=mPlayerZ-mCos*5.5f;
        mCamY=elevation(mPlayerX,mPlayerZ)+3.35f;
        var rear=elevation(mCamX,mCamZ)+1.8f;
        if (rear>mCamY) { mCamY=rear; }
        mColumn=Math.floor((mCamX-IslandData.WEST)*.25f).toNumber();
        mRow=Math.floor((mCamZ-IslandData.SOUTH)*.25f).toNumber();
        mHalf=PAN_SIDE*.5f;
        mHorizon=PAN_SIDE*.37f;
        mFocus=PAN_SIDE*.82f;
        mPanSector=0;
        preparePanel();
        mRenderTimer.start(method(:renderSlice),50,true);
        WatchUi.requestUpdate();
    }

    private function preparePanel() as Void {
        var yaw=mPanYaw+mPanSector*1.5707963f;
        mSin=Math.sin(yaw).toFloat();
        mCos=Math.cos(yaw).toFloat();
        mTileRadius=2.0f*(mSin.abs()+mCos.abs());
        mRenderRow=12;
    }

    private function exitPanorama() as Void {
        mPanTimer.stop();
        mPanMoving=false;
        mPanReady=false;
        mPanDragging=false;
        mHalf=mWidth*.25f;
        mHorizon=(mHeight/2)*.37f;
        mFocus=(mWidth/2)*.82f;
        WatchUi.requestUpdate();
    }

    function panTick() as Void {
        var remaining=mPanGoal-mPanX;
        var stride=remaining.abs();
        if (stride>16) { stride=16; }
        mPanX+=remaining<0 ? -stride : stride;
        if (mPanX==mPanGoal) {
            mPanTimer.stop();
            mPanMoving=false;
            mPanX=((mPanX%(PAN_SIDE*4))+(PAN_SIDE*4))%(PAN_SIDE*4);
            mPanGoal=mPanX;
        }
        WatchUi.requestUpdate();
    }

    private function drawPanorama(dc as Dc,w as Number,h as Number) as Void {
        var panels=mPanels;
        if (panels==null) { return; }
        var wrapped=((mPanX%(PAN_SIDE*4))+(PAN_SIDE*4))%(PAN_SIDE*4);
        var sector=wrapped/PAN_SIDE;
        var from=wrapped%PAN_SIDE;
        var first=PAN_SIDE-from;
        var edge=first*w/PAN_SIDE;
        dc.drawScaledBitmap(edge-w,0,w,h,panels[sector]);
        if (from>0) { dc.drawScaledBitmap(edge,0,w,h,panels[(sector+1)%4]); }
        dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
        dc.drawText(w*.5f,h*.11f,Graphics.FONT_XTINY,"Drag to look",Graphics.TEXT_JUSTIFY_CENTER);
    }

    function recenter() as Void {
        if (mPanSector>=0) { return; }
        if (mPanReady) { exitPanorama(); }
        var buffers=mBuffers;
        if (buffers==null || mRenderRow>=-1) { return; }
        stopWalking();
        hint();
        mMap=false;
        mCos=Math.cos(mHeading).toFloat();
        mSin=Math.sin(mHeading).toFloat();
        mTileRadius=2.0f*(mSin.abs()+mCos.abs());
        mCamX=mPlayerX-mSin*5.5f;
        mCamZ=mPlayerZ-mCos*5.5f;
        mCamY=elevation(mPlayerX,mPlayerZ)+3.35f;
        var behind=elevation(mCamX,mCamZ)+1.8f;
        if (behind>mCamY) { mCamY=behind; }
        var bitmap=buffers[1-mFront];
        mHalf=bitmap.getWidth()*.5f;
        mHorizon=bitmap.getHeight()*.37f;
        mFocus=bitmap.getWidth()*.82f;
        if (mReady && mCamX==mHeldX && mCamY==mHeldY && mCamZ==mHeldZ &&
            mSin==mHeldSin && mCos==mHeldCos) {
            WatchUi.requestUpdate();
            return;
        }
        mColumn=Math.floor((mCamX-IslandData.WEST)*.25f).toNumber();
        mRow=Math.floor((mCamZ-IslandData.SOUTH)*.25f).toNumber();
        mRenderRow=12;
        mTerrainDraws=0;
        mShadowDraws=0;
        mRenderTimer.start(method(:renderSlice),50,true);
        WatchUi.requestUpdate();
    }

    function renderSlice() as Void {
        var buffers=mBuffers;
        if (buffers==null) { return; }
        var panels=mPanels;
        var dc=mPanSector>=0 && panels!=null ? panels[mPanSector].getDc() : buffers[1-mFront].getDc();
        if (mRenderRow==12) {
            var w=dc.getWidth();
            var h=dc.getHeight();
            dc.drawScaledBitmap(0,0,w,h,mSky);
            drawSprite(dc,mRidge,-34.0f,-.2f,64.0f,9.5f);
            drawSprite(dc,mRidge,19.0f,-.2f,118.0f,7.5f);
            drawSprite(dc,mRidge,-3.0f,-.2f,83.0f,10.0f);
        }
        for (var i=0;i<2 && mRenderRow>=-1;i++) {
            for (var offset=14;offset>=0;offset--) {
                var across=offset%2==0 ? offset/2 : -(offset+1)/2;
                if (mCos.abs()>=mSin.abs()) {
                    tile(dc,mColumn+across,mRow+(mCos<0?-mRenderRow:mRenderRow));
                } else {
                    tile(dc,mColumn+(mSin<0?-mRenderRow:mRenderRow),mRow+across);
                }
            }
            mRenderRow--;
        }
        if (mRenderRow>=-1) { return; }
        var worldZ=mPlayerZ.toNumber();
        if (worldZ>=53 && worldZ<98) {
            drawCauseway(dc);
        }
        if (worldZ>=79 && worldZ<108) {
            drawMarket(dc);
        }
        sceneryShadows(dc,worldZ);
        landmarks(dc,worldZ);
        if (mPanSector>=0) {
            mPanSector++;
            if (mPanSector<4) { preparePanel(); return; }
            mPanSector=-1;
            mPanReady=true;
            mRenderTimer.stop();
            WatchUi.requestUpdate();
            return;
        }
        mFront=1-mFront;
        mHeldX=mCamX;
        mHeldY=mCamY;
        mHeldZ=mCamZ;
        mHeldCos=mCos;
        mHeldSin=mSin;
        mReady=true;
        if (mRebuilds==0) { lookForPlaces(); }
        mRebuilds++;
        mRenderTimer.stop();
        WatchUi.requestUpdate();
    }

    private function cell(col as Number,row as Number) as Number {
        if (col<0 || row<0 || col>=IslandData.WIDTH || row>=IslandData.HEIGHT) { return 0; }
        return IslandData.TILES[row*IslandData.WIDTH+col];
    }

    private function bounded(value as Float) as Float {
        return value < -1500.0f ? -1500.0f : value > 1500.0f ? 1500.0f : value;
    }

    private function project(slot as Number,x as Float,y as Float,z as Float) as Boolean {
        var offsetX = x-mCamX;
        var offsetZ = z-mCamZ;
        var depth = offsetX*mSin+offsetZ*mCos;
        var side = offsetX*mCos-offsetZ*mSin;
        var inverse = mFocus/(depth>0.65f ? depth : 0.65f);
        var point = mPoints[slot];
        if (mPanSector>=0) {
            var distance=Math.sqrt(side*side+depth*depth).toFloat();
            inverse=mFocus/(distance>.65f ? distance : .65f);
            point[0]=bounded(mHalf+Math.atan2(side,depth).toFloat()*PAN_SIDE*.6366198f);
        } else {
            point[0]=bounded(mHalf+side*inverse);
        }
        point[1]=bounded(mHorizon+(mCamY-y)*inverse);
        return depth>0.65f;
    }

    private function paint(dc as Dc,colour as Number) as Void {
        dc.setColor(colour,Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(mPoints);
    }

    private function fogColour(colour as Number,depth as Float) as Number {
        if (depth<=23.0f) { return colour; }
        var amount=((depth-23.0f)*1.85f).toNumber();
        if (amount>62) { amount=62; }
        var clear=100-amount;
        var red=(((colour>>16)&255)*clear+158*amount)/100;
        var green=(((colour>>8)&255)*clear+181*amount)/100;
        var blue=((colour&255)*clear+174*amount)/100;
        return (red<<16)|(green<<8)|blue;
    }

    private function place(point as [Numeric, Numeric],x as Float,y as Float) as Void {
        point[0]=x<-1500.0f ? -1500.0f : x>1500.0f ? 1500.0f : x;
        point[1]=y<-1500.0f ? -1500.0f : y>1500.0f ? 1500.0f : y;
    }

    private function clippedVertex(slot as Number,side as Float,y as Float,depth as Float) as Void {
        var inverse=mFocus/depth;
        var point=mClip5[slot];
        if (mPanSector>=0) {
            inverse=mFocus/Math.sqrt(side*side+depth*depth).toFloat();
            point[0]=bounded(mHalf+Math.atan2(side,depth).toFloat()*PAN_SIDE*.6366198f);
        } else {
            point[0]=bounded(mHalf+side*inverse);
        }
        point[1]=bounded(mHorizon+y*inverse);
    }

    private function terrainFace(dc as Dc,countAsTerrain as Boolean,colour as Number,
            x0 as Float,y0 as Float,z0 as Float,x1 as Float,y1 as Float,z1 as Float,
            x2 as Float,y2 as Float,z2 as Float,x3 as Float,y3 as Float,z3 as Float) as Void {
        var camX=mCamX;
        var camZ=mCamZ;
        var camY=mCamY;
        var sin=mSin;
        var cos=mCos;
        var dx=x0-camX;
        var dz=z0-camZ;
        var depth0=dx*sin+dz*cos;
        var side0=dx*cos-dz*sin;
        dx=x1-camX;
        dz=z1-camZ;
        var depth1=dx*sin+dz*cos;
        var side1=dx*cos-dz*sin;
        dx=x2-camX;
        dz=z2-camZ;
        var depth2=dx*sin+dz*cos;
        var side2=dx*cos-dz*sin;
        dx=x3-camX;
        dz=z3-camZ;
        var depth3=dx*sin+dz*cos;
        var side3=dx*cos-dz*sin;
        var near=.65f;
        if (mPanSector<0 && depth0>=near && depth1>=near && depth2>=near && depth3>=near) {
            var focus=mFocus;
            var half=mHalf;
            var horizon=mHorizon;
            var points=mClip4;
            var inverse=focus/depth0;
            place(points[0],half+side0*inverse,horizon+(camY-y0)*inverse);
            inverse=focus/depth1;
            place(points[1],half+side1*inverse,horizon+(camY-y1)*inverse);
            inverse=focus/depth2;
            place(points[2],half+side2*inverse,horizon+(camY-y2)*inverse);
            inverse=focus/depth3;
            place(points[3],half+side3*inverse,horizon+(camY-y3)*inverse);
            dc.setColor(colour,Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(points);
            if (countAsTerrain) { mTerrainDraws++; }
            return;
        }
        var depths=mClipDepths;
        var sides=mClipSides;
        var heights=mClipHeights;
        depths[0]=depth0; depths[1]=depth1; depths[2]=depth2; depths[3]=depth3;
        sides[0]=side0; sides[1]=side1; sides[2]=side2; sides[3]=side3;
        heights[0]=camY-y0; heights[1]=camY-y1; heights[2]=camY-y2; heights[3]=camY-y3;
        var count=0;
        var prev=3;
        var oldDepth=depth3;
        for (var i=0;i<4;i++) {
            var depth=depths[i];
            if ((oldDepth>=near)!=(depth>=near)) {
                var t=(near-oldDepth)/(depth-oldDepth);
                clippedVertex(count,sides[prev]+t*(sides[i]-sides[prev]),
                    heights[prev]+t*(heights[i]-heights[prev]),near);
                count++;
            }
            if (depth>=near) {
                clippedVertex(count,sides[i],heights[i],depth);
                count++;
            }
            prev=i;
            oldDepth=depth;
        }
        if (count<3) { return; }
        dc.setColor(colour,Graphics.COLOR_TRANSPARENT);
        if (count==3) { dc.fillPolygon(mClip3); }
        else if (count==4) { dc.fillPolygon(mClip4); }
        else { dc.fillPolygon(mClip5); }
        if (countAsTerrain) { mTerrainDraws++; }
    }

    private function hillShape(col as Number,row as Number) as Number {
        var x=col-IslandData.HILL_COL;
        var z=row-IslandData.HILL_ROW;
        if (x<0 || x>=IslandData.HILL_WIDTH || z<0 || z>=IslandData.HILL_HEIGHT) { return 0; }
        return IslandData.HILLS[z*IslandData.HILL_WIDTH+x];
    }

    private function tile(dc as Dc,col as Number,row as Number) as Void {
        var packed=cell(col,row);
        if (packed==0) { return; }
        var x=(IslandData.WEST+col*4).toFloat();
        var z=(IslandData.SOUTH+row*4).toFloat();
        var middleX=x+2.0f-mCamX;
        var middleZ=z+2.0f-mCamZ;
        var depth=middleX*mSin+middleZ*mCos;
        var side=middleX*mCos-middleZ*mSin;
        if (depth+mTileRadius<.65f || side.abs()-mTileRadius>(depth+mTileRadius)*(mPanSector>=0 ? 1.02f : .61f)) { return; }
        if (mPanSector>=0) { depth=Math.sqrt(middleX*middleX+middleZ*middleZ).toFloat(); }
        var height=(packed/4)*.25f;
        var material=packed%4;
        var shade=mLand[(col+row*3)%4];
        if (material==2) { shade=0xc5b598; }
        if (material==3) { shade=row%2==0 ? SAND : 0xb99a73; }
        var shadow=IslandData.SUN_SHADE[row*IslandData.WIDTH+col];
        if (shadow!=0) {
            var red=((shade>>16)&255)-shadow*6;
            var green=((shade>>8)&255)-shadow*5;
            var blue=(shade&255)-shadow*2;
            shade=(red<<16)|(green<<8)|blue;
        }
        var shape=hillShape(col,row);
        var h0=height; var h1=height; var h2=height; var h3=height;
        if (shape!=0) {
            h0=(shape&63)*.25f;
            h1=((shape>>6)&63)*.25f;
            h2=((shape>>12)&63)*.25f;
            h3=((shape>>18)&63)*.25f;
        }
        if (mCamY>h0 || mCamY>h1 || mCamY>h2 || mCamY>h3) {
            var colour=fogColour(shade,depth);
            if (h0+h2==h1+h3) {
                terrainFace(dc,true,colour,x,h0,z,x+4.0f,h1,z,x+4.0f,h2,z+4.0f,x,h3,z+4.0f);
            } else {
                terrainFace(dc,true,colour,x,h0,z,x+4.0f,h1,z,x+4.0f,h2,z+4.0f,x+4.0f,h2,z+4.0f);
                terrainFace(dc,true,colour,x,h0,z,x+4.0f,h2,z+4.0f,x,h3,z+4.0f,x,h3,z+4.0f);
            }
        }
        if (mCamZ<z || mCamZ>z+4.0f) {
            var near=mCamZ<z;
            var otherRow=near ? row-1 : row+1;
            var adjacent=cell(col,otherRow);
            var other=hillShape(col,otherRow);
            var lower=adjacent==0 ? -.27f : (adjacent/4)*.25f;
            var lowA=other==0 ? lower : ((other>>(near ? 18 : 0))&63)*.25f;
            var lowB=other==0 ? lower : ((other>>(near ? 12 : 6))&63)*.25f;
            var a=near ? h0 : h3;
            var b=near ? h1 : h2;
            var edge=near ? z : z+4.0f;
            if (a>lowA || b>lowB) {
                terrainFace(dc,true,fogColour(0x9a8b73,depth),x,a,edge,x+4.0f,b,edge,x+4.0f,lowB,edge,x,lowA,edge);
            }
        }
        if (mCamX<x || mCamX>x+4.0f) {
            var near=mCamX<x;
            var otherCol=near ? col-1 : col+1;
            var adjacent=cell(otherCol,row);
            var other=hillShape(otherCol,row);
            var lower=adjacent==0 ? -.27f : (adjacent/4)*.25f;
            var lowA=other==0 ? lower : ((other>>(near ? 6 : 0))&63)*.25f;
            var lowB=other==0 ? lower : ((other>>(near ? 12 : 18))&63)*.25f;
            var a=near ? h0 : h1;
            var b=near ? h3 : h2;
            var edge=near ? x : x+4.0f;
            if (a>lowA || b>lowB) {
                terrainFace(dc,true,fogColour(0x897d68,depth),edge,a,z,edge,b,z+4.0f,edge,lowB,z+4.0f,edge,lowA,z);
            }
        }
    }

    private function wall(dc as Dc,x as Float,y as Float,z as Float,w as Float,h as Float,colour as Number) as Void {
        if (mPanSector>=0) {
            var dx=x+w*.5f-mCamX;
            var dz=z-mCamZ;
            var shade=fogColour(colour,Math.sqrt(dx*dx+dz*dz).toFloat());
            for (var left=x;left<x+w-.002f;left+=2.0f) {
                var right=left+2.0f;
                if (right>x+w) { right=x+w; }
                terrainFace(dc,false,shade,left,y,z,right,y,z,right,y+h,z,left,y+h,z);
            }
            return;
        }
        if (projectUpright(x,z,x+w,z,y,y+h)) {
            var dx=x+w*.5f-mCamX;
            var dz=z-mCamZ;
            paint(dc,fogColour(colour,dx*mSin+dz*mCos));
        }
    }

    private function projectUpright(x0 as Float,z0 as Float,x1 as Float,z1 as Float,
            bottom as Float,top as Float) as Boolean {
        if (mPanSector>=0) {
            return project(0,x0,bottom,z0) && project(1,x1,bottom,z1) &&
                project(2,x1,top,z1) && project(3,x0,top,z0);
        }
        var sin=mSin;
        var cos=mCos;
        var camX=mCamX;
        var camZ=mCamZ;
        var dx0=x0-camX;
        var dz0=z0-camZ;
        var dx1=x1-camX;
        var dz1=z1-camZ;
        var depth0=dx0*sin+dz0*cos;
        var depth1=dx1*sin+dz1*cos;
        if (depth0<=.65f || depth1<=.65f) { return false; }
        var focus=mFocus;
        var half=mHalf;
        var horizon=mHorizon;
        var camY=mCamY;
        var scale0=focus/depth0;
        var scale1=focus/depth1;
        var left=half+(dx0*cos-dz0*sin)*scale0;
        var right=half+(dx1*cos-dz1*sin)*scale1;
        var low=camY-bottom;
        var high=camY-top;
        var points=mPoints;
        place(points[0],left,horizon+low*scale0);
        place(points[1],right,horizon+low*scale1);
        place(points[2],right,horizon+high*scale1);
        place(points[3],left,horizon+high*scale0);
        return true;
    }

    private function drawSprite(dc as Dc,sprite as BitmapResource,x as Float,y as Float,z as Float,span as Float) as Void {
        if (!project(0,x,y,z)) { return; }
        var dx=x-mCamX;
        var dz=z-mCamZ;
        var depth=dx*mSin+dz*mCos;
        if (depth<1.4f) { return; }
        var point=mPoints[0];
        if (mPanSector>=0) { depth=Math.sqrt(dx*dx+dz*dz).toFloat(); }
        var height=mFocus*span/depth;
        var width=height*sprite.getWidth()/sprite.getHeight();
        if (point[0]+width*.5f<0 || point[0]-width*.5f>mHalf*2 || point[1]-height>dc.getHeight()) { return; }
        dc.drawScaledBitmap(point[0]-width*.5f,point[1]-height*.97f,width,height,sprite);
    }

    private function box(dc as Dc,x as Float,y as Float,z as Float,w as Float,h as Float,d as Float,colour as Number,top as Number,side as Number) as Void {
        var dx=x+w*.5f-mCamX;
        var dz=z+d*.5f-mCamZ;
        var depth=mPanSector>=0 ? Math.sqrt(dx*dx+dz*dz).toFloat() : dx*mSin+dz*mCos;
        var facing=mCamZ<z+d*.5f ? z : z+d;
        wall(dc,x,y,facing,w,h,colour);
        var edge=mCamX<x+w*.5f ? x : x+w;
        var roof=y+h;
        if (projectUpright(edge,z,edge,z+d,y,roof)) { paint(dc,fogColour(side,depth)); }
        if (mCamY>roof && project(0,x,roof,z) && project(1,x+w,roof,z) &&
            project(2,x+w,roof,z+d) && project(3,x,roof,z+d)) {
            paint(dc,fogColour(top,depth));
        }
    }

    private function groundPatch(dc as Dc,x as Float,y as Float,z as Float,w as Float,d as Float,colour as Number) as Void {
        terrainFace(dc,false,colour,x,y,z,x+w,y,z,x+w,y,z+d,x,y,z+d);
    }

    private function drawCauseway(dc as Dc) as Void {
        dockStrip(dc,17.94f,-.25f,.63f,0x6a9a94);
        dockStrip(dc,23.47f,-.25f,.65f,0x6a9a94);
        dockStrip(dc,18.57f,.18f,4.9f,0xc5aa88);
        for(var row=0;row<8;row++) {
            var z=70.45f+row*2.04f;
            if (row%2==0) { groundPatch(dc,18.84f,.19f,z,4.28f,1.5f,0xcab08c); }
            groundPatch(dc,18.84f,.20f,z,4.28f,.055f,0xa99276);
            var x=row%2==0?20.36f:21.6f;
            groundPatch(dc,x,.20f,z,.044f,1.98f,0xbaa182);
        }
        dockStrip(dc,18.57f,.31f,.28f,0xe2cda5);
        dockStrip(dc,23.18f,.31f,.29f,0xe2cda5);
    }

    private function dockStrip(dc as Dc,x as Float,y as Float,w as Float,colour as Number) as Void {
        if (mPanSector>=0) {
            for(var z=86.0f;z>=70.0f;z-=2.0f) {
                var far=z==86.0f ? 87.0f : z+2.0f;
                terrainFace(dc,false,colour,x,y,z,x+w,y,z,x+w,y,far,x,y,far);
            }
            return;
        }
        var near=70.0f;
        var far=87.0f;
        if (mCos>.4f && mCamZ+.9f>near) { near=mCamZ+.9f; }
        if (mCos<-.4f && mCamZ-.9f<far) { far=mCamZ-.9f; }
        if (near>=far) { return; }
        var a=project(0,x,y,near);
        var b=project(1,x+w,y,near);
        var c=project(2,x+w,y,far);
        var d=project(3,x,y,far);
        if (a || b || c || d) { paint(dc,colour); }
    }

    private function drawMarket(dc as Dc) as Void {
        for (var row=0;row<4;row++) {
            var z=88.0f+row*2.0f;
            for (var col=0;col<6;col++) {
                var x=16.0f+col*2.0f;
                var y=col==2 || col==3 ? .27f : .02f;
                var stone=(row+col*2)%3==0 ? 0xb6a18a : (row+col)%2==0 ? 0xc1ad93 : 0xc9b79e;
                groundPatch(dc,x+.04f,y,z+.04f,1.92f,1.92f,stone);
            }
        }
    }

    private function templeRoof(dc as Dc) as Void {
        var ridge=26.48f;
        var front=91.82f;
        var back=95.61f;
        var west=mCamX<ridge;
        var eave=west ? 24.12f : 28.84f;
        terrainFace(dc,false,west ? 0x945744 : 0xb16a52,eave,4.04f,front,eave,4.04f,back,ridge,4.82f,back,ridge,4.82f,front);

        var gable=mCamZ<(front+back)*.5f ? front : back;
        terrainFace(dc,false,0xbc785f,24.12f,4.04f,gable,28.84f,4.04f,gable,ridge,4.82f,gable,ridge,4.82f,gable);
    }

    private function shadowColour(x as Float,z as Float) as Number {
        if (atCauseway(x,z)) { return 0x947e66; }
        var packed=packedAt(x,z);
        if (packed==0) { return 0x266a79; }
        return packed%4==1 ? 0x596b45 : 0x95836a;
    }

    private function shadowVertex(slot as Number,x as Float,y as Float,z as Float,live as Boolean) as Boolean {
        // Low sun direction, shared with the terrain shadow bake.
        var drop=y-elevation(x,z);
        if (drop<0.0f) { drop=0.0f; }
        var sx=x+drop*2.4f;
        var sz=z+drop*.92f;
        var ground=elevation(sx,sz);
        var reach=y-ground;
        if (reach<0.0f) { reach=0.0f; }
        sx=x+reach*2.4f;
        sz=z+reach*.92f;
        ground=elevation(sx,sz);
        if (!live) { return project(slot,sx,ground+.012f,sz); }
        var dx=sx-mHeldX;
        var dz=sz-mHeldZ;
        var depth=dx*mHeldSin+dz*mHeldCos;
        if (depth<.65f) { return false; }
        var scale=mFocus*2.0f/depth;
        var point=mPlayerShadow[slot];
        point[0]=bounded(mHalf*2.0f+scale*(dx*mHeldCos-dz*mHeldSin));
        point[1]=bounded(mHorizon*2.0f+scale*(mHeldY-ground));
        return true;
    }

    private function castUpright(dc as Dc,x as Float,base as Float,z as Float,
            height as Float,foot as Float,crown as Float) as Void {
        var sidelong=foot<1.0f;
        var sideX=sidelong ? .467f : 1.0f;
        var sideZ=sidelong ? -.884f : 0.0f;
        if (shadowVertex(0,x-foot*sideX,base,z-foot*sideZ,false) &&
            shadowVertex(1,x+foot*sideX,base,z+foot*sideZ,false) &&
            shadowVertex(2,x+crown*sideX,base+height,z+crown*sideZ,false) &&
            shadowVertex(3,x-crown*sideX,base+height,z-crown*sideZ,false)) {
            paint(dc,shadowColour(x+height*.38f,z+height*.21f));
            mShadowDraws++;
        }
    }

    private function castTree(dc as Dc,x as Float,z as Float,height as Float,crown as Float) as Void {
        var floor=elevation(x,z);
        castUpright(dc,x,floor,z,height*.82f,.095f,.105f);
        var low=floor+height*.53f;
        var high=floor+height*.93f;
        if (shadowVertex(0,x-crown*.43f,low,z+crown*.79f,false) &&
            shadowVertex(1,x+crown*.43f,low,z-crown*.79f,false) &&
            shadowVertex(2,x+crown*.28f,high,z-crown*.54f,false) &&
            shadowVertex(3,x-crown*.28f,high,z+crown*.54f,false)) {
            paint(dc,shadowColour(x+height*.60f,z+height*.31f));
            mShadowDraws++;
        }
    }

    private function sceneryShadows(dc as Dc,worldZ as Number) as Void {
        if (worldZ<34) {
            castUpright(dc,-13.8f,.03f,28.0f,.38f,1.7f,1.7f);
            castUpright(dc,-11.4f,elevation(-11.4f,29.3f),29.3f,1.65f,.17f,.19f);
            castTree(dc,-8.4f,31.0f,3.55f,.85f);
        }
        if (worldZ<19) {
            castTree(dc,-12.0f,11.0f,3.85f,.97f);
            castTree(dc,-10.1f,9.7f,3.6f,.86f);
        }
        if (worldZ>=21 && worldZ<75) {
            castTree(dc,4.0f,57.0f,4.1f,.38f);
            castTree(dc,-5.0f,56.0f,4.4f,.43f);
            castTree(dc,-7.0f,54.0f,4.5f,.42f);
            castTree(dc,2.0f,54.0f,4.2f,.42f);
            castUpright(dc,-.9f,elevation(-.9f,53.0f),53.0f,1.9f,.54f,.62f);
        }
        if (worldZ>=53 && worldZ<98) {
            castUpright(dc,15.45f,0.0f,87.0f,3.1f,3.85f,3.85f);
            castUpright(dc,26.55f,0.0f,87.0f,3.1f,3.85f,3.85f);
            castUpright(dc,21.6f,.18f,79.8f,1.58f,.16f,.20f);
            castUpright(dc,16.75f,.10f,75.2f,1.06f,1.41f,1.27f);
            castUpright(dc,26.15f,-.27f,83.2f,1.75f,.55f,.4f);
            castUpright(dc,13.0f,-.27f,78.0f,1.7f,.56f,.39f);
        }
        if (worldZ>=64 && worldZ<108) {
            castUpright(dc,26.35f,0.0f,93.4f,4.6f,2.15f,2.18f);
        }
        if (worldZ>=87) {
            castUpright(dc,21.0f,5.5f,118.0f,4.1f,6.6f,6.6f);
            castUpright(dc,18.25f,5.5f,115.4f,1.35f,.30f,.34f);
            castUpright(dc,23.7f,5.5f,115.5f,1.35f,.30f,.34f);
        }
    }

    private function landmarks(dc as Dc,worldZ as Number) as Void {
        if (worldZ<34) {
            box(dc,-15.5f,.03f,28.0f,3.4f,.38f,2.5f,STONE,0xd3bc94,DARK_STONE);
            box(dc,-15.2f,.40f,28.2f,2.8f,.04f,2.1f,0x3e8b91,0x68a9a4,0x397784);
            drawSprite(dc,mNausicaa,-11.4f,elevation(-11.4f,29.3f),29.3f,1.8f);
            drawSprite(dc,mOlive,-8.4f,elevation(-8.4f,31.0f),31.0f,4.0f);
        }
        if (worldZ<19) {
            drawSprite(dc,mOlive,-12.0f,elevation(-12.0f,11.0f),11.0f,4.2f);
            drawSprite(dc,mOlive,-10.1f,elevation(-10.1f,9.7f),9.7f,3.9f);
            drawSprite(dc,mRock,-14.7f,elevation(-14.7f,7.4f),7.4f,1.0f);
            drawSprite(dc,mRock,-18.3f,elevation(-18.3f,4.0f),4.0f,.67f);
            drawSprite(dc,mReeds,-19.5f,.0f,5.1f,1.15f);
            drawSprite(dc,mReeds,-18.8f,.0f,3.0f,.9f);
            drawSprite(dc,mRock,-13.9f,elevation(-13.9f,1.8f),1.8f,.69f);
        }
        if (worldZ>=21 && worldZ<75) {
            drawSprite(dc,mPoplar,4.0f,elevation(4.0f,57.0f),57.0f,4.4f);
            drawSprite(dc,mPoplar,-5.0f,elevation(-5.0f,56.0f),56.0f,4.7f);
            drawSprite(dc,mPoplar,-7.0f,elevation(-7.0f,54.0f),54.0f,4.8f);
            drawSprite(dc,mPoplar,2.0f,elevation(2.0f,54.0f),54.0f,4.5f);
            drawSprite(dc,mWell,-.9f,elevation(-.9f,53.0f),53.0f,2.2f);
            drawSprite(dc,mRock,-4.0f,elevation(-4.0f,51.0f),51.0f,.7f);
        }
        if (worldZ>=64 && worldZ<108) {
            for (var i=0;i<2;i++) {
                var roofX=13.9f+i*3.55f;
                var roofZ=92.0f+i*2.0f;
                var roofY=2.6f+i*.72f;
                box(dc,roofX,0.0f,roofZ,2.45f,roofY,2.2f,0xc8a884,0xd9ba93,0xa78167);
                box(dc,roofX-.1f,roofY,roofZ-.1f,2.65f,.28f,2.4f,0xa8644d,0xbe8060,0x834e46);
            }
            box(dc,24.05f,.02f,91.7f,4.9f,.33f,3.95f,0xb89e80,0xd4b995,0x927560);
            box(dc,24.7f,.35f,93.25f,3.6f,3.15f,2.2f,0xb49372,0xd7b896,0x977361);
            for (var col=0;col<3;col++) {
                box(dc,24.58f+col*1.78f,.35f,92.07f,.3f,3.15f,.36f,0xe1cbaa,0xefd8b3,0xb19780);
            }
            box(dc,24.18f,3.5f,91.88f,4.6f,.32f,3.73f,0xcfac83,0xe0bb8c,0x9e7d65);
            box(dc,24.12f,3.82f,91.82f,4.72f,.22f,3.79f,0x9e594a,0xba745a,0x7e493d);
            templeRoof(dc);
        }
        if (worldZ>=53 && worldZ<98) {
            box(dc,11.6f,0.0f,87.0f,7.7f,3.1f,.8f,STONE,0xd5b58a,DARK_STONE);
            box(dc,22.7f,0.0f,87.0f,7.7f,3.1f,.8f,STONE,0xd5b58a,DARK_STONE);
            box(dc,19.29f,2.75f,86.95f,3.42f,.35f,1.18f,0x765545,0xaa8562,0x665244);
            box(dc,18.95f,0.0f,86.55f,.44f,2.75f,1.64f,0xc7aa84,0xdfc097,0x967760);
            box(dc,22.62f,0.0f,86.55f,.44f,2.75f,1.64f,0xc7aa84,0xdfc097,0x967760);
            wall(dc,19.18f,3.09f,86.93f,3.65f,.11f,0xd4b48f);
            for(var course=1;course<=3;course++) {
                var y=course*.67f;
                wall(dc,11.6f,y,86.98f,7.32f,.045f,0x9f8065);
                wall(dc,23.08f,y,86.98f,7.32f,.045f,0x9f8065);
            }
            for (var j=0;j<10;j++) {
                var x=11.6f+j*1.98f;
                if (j!=4 && j!=5) { wall(dc,x,3.09f,87.0f,.79f,.45f,0xd1ab7a); }
            }
            wall(dc,11.6f,2.3f,86.98f,7.7f,.09f,0xc6a379);
            wall(dc,22.7f,2.3f,86.98f,7.7f,.09f,0xc6a379);
            drawSprite(dc,mBoat,26.15f,-.28f,83.2f,2.75f);
            drawSprite(dc,mBoat,13.0f,-.28f,78.0f,2.65f);
            drawSprite(dc,mRigging,23.9f,0.02f,77.5f,1.45f);
            drawSprite(dc,mShip,16.7f,.10f,75.2f,2.25f);
            drawSprite(dc,mAthena,21.6f,.18f,79.8f,1.75f);
        }
        if (worldZ>=87) {
            box(dc,14.4f,5.5f,118.0f,13.2f,3.9f,4.2f,0xa07857,0xcca77c,0x785947);
            wall(dc,19.30f,5.5f,117.96f,3.4f,2.88f,0xe2b066);
            wall(dc,20.94f,5.5f,117.94f,.13f,2.88f,0x84583d);
            wall(dc,19.64f,6.92f,117.93f,.28f,.27f,0xf0d29b);
            wall(dc,22.06f,6.92f,117.93f,.28f,.27f,0xf0d29b);
            for(var column=0;column<4;column++) {
                var post=14.9f+column*3.85f;
                box(dc,post,5.5f,117.1f,.8f,4.35f,.68f,0xdbc097,0xe4cba5,0xb69a78);
            }
            box(dc,14.0f,9.4f,116.95f,14.0f,.56f,1.0f,0x315f8c,0x7a9cae,0x294b70);
            wall(dc,14.0f,9.57f,116.92f,14.0f,.06f,0xbbc7c0);
            wall(dc,14.0f,9.31f,116.92f,14.0f,.085f,0xd5ae72);
            drawSprite(dc,mGoldDog,18.25f,5.5f,115.4f,1.76f);
            drawSprite(dc,mSilverDog,23.7f,5.5f,115.5f,1.76f);
            wall(dc,14.0f,9.86f,116.92f,14.0f,.14f,0xe4cba5);
        }
    }

    private function mapView(dc as Dc,w as Number,h as Number,x as Number,z as Number) as Void {
        dc.setColor(0x234b5b,0x234b5b);
        dc.clear();
        var size = w*.015f;
        var originX = (w-IslandData.WIDTH*size)*.5f;
        var originY = h*.77f;
        for(var row=0;row<IslandData.HEIGHT;row++) {
            var start = 0;
            var last = 0;
            for(var col=0;col<=IslandData.WIDTH;col++) {
                var tileCode = cell(col,row);
                var shade = tileCode==0 ? 0 : tileCode>=64 ? 3 : tileCode>=32 ? 2 : 1;
                if (shade==last) { continue; }
                if (last!=0) {
                    dc.setColor(last==3?0xc9b88f:last==2?0xa7a577:0x829875,Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(originX+start*size,originY-row*size,(col-start)*size,size+1);
                }
                start=col;
                last=shade;
            }
        }
        dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
        for(var i=0;i<IslandData.STOPS.size();i++) {
            dc.setColor(isFound(i) ? 0xffedbf : 0x4a5a4c,Graphics.COLOR_TRANSPARENT);
            var stop = IslandData.STOPS[i];
            var sx = originX+(IslandData.ROUTE_X[stop]-IslandData.WEST)*size*.25f;
            var sy = originY-(IslandData.ROUTE_Z[stop]-IslandData.SOUTH)*size*.25f;
            dc.fillCircle(sx,sy,w*.012f);
        }
        dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(originX+(x-IslandData.WEST)*size*.25f,originY-(z-IslandData.SOUTH)*size*.25f,w*.025f);
        dc.drawText(w*.5f,h*.07f,Graphics.FONT_XTINY,foundLabel(),Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(w*.5f,h*.81f,Graphics.FONT_XTINY,"Tap to return",Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawPlayerShadow(dc as Dc) as Void {
        var x=mPlayerX;
        var z=mPlayerZ;
        var y=elevation(x,z);
        var a=shadowVertex(0,x-.065f,y,z+.12f,true);
        var b=shadowVertex(1,x+.065f,y,z-.12f,true);
        var c=shadowVertex(2,x+.135f,y+1.06f,z-.255f,true);
        var d=shadowVertex(3,x+.078f,y+1.62f,z-.147f,true);
        var e=shadowVertex(4,x-.078f,y+1.62f,z+.147f,true);
        var f=shadowVertex(5,x-.135f,y+1.06f,z+.255f,true);
        if (a && b && c && d && e && f) {
            dc.setColor(shadowColour(x+.64f,z+.34f),Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(mPlayerShadow);
        }
    }

    private function drawPlayer(dc as Dc,w as Number) as Void {
        var dx=mPlayerX-mHeldX;
        var dz=mPlayerZ-mHeldZ;
        var depth=dx*mHeldSin+dz*mHeldCos;
        if (depth<.7f) { return; }
        var factor=mFocus*2.0f/depth;
        var x=mHalf*2.0f+factor*(dx*mHeldCos-dz*mHeldSin);
        var y=mHorizon*2.0f+factor*(mHeldY-elevation(mPlayerX,mPlayerZ));
        if (x<0 || x>w || y<0 || y>mHeight+30) { return; }
        var height=factor*1.9f;
        if (height>w*.22f) { height=w*.22f; }
        var angle=mHeading-Math.atan2(mHeldSin,mHeldCos);
        var direction=Math.floor(angle/.785398f+.5f).toNumber()%8;
        if (direction<0) { direction+=8; }
        var hero=mHero[direction];
        var width=height*hero.getWidth()/hero.getHeight();
        var gait=mWalking && (mWalkMs/110)%2==0 ? 2 : 0;
        drawPlayerShadow(dc);
        dc.drawScaledBitmap(x-width*.5f,y-height*.97f-gait,width,height,hero);
    }

    function onUpdate(dc as Dc) as Void {
        var w=dc.getWidth();
        var h=dc.getHeight();
        if (mMenuOpen) { drawMenu(dc,w,h); return; }
        if (mPanReady) {
            var started=System.getTimer();
            drawPanorama(dc,w,h);
            var done=System.getTimer();
            if (mPanFirstFrame) {
                mPanFirstFrame=false;
                mSound.chime();
                System.println("#SC panorama ms="+(done-mPanStartMs)+" sound="+mSound.mMode+
                    " x="+mPlayerX.format("%.1f")+" z="+mPlayerZ.format("%.1f"));
            }
            if (mPanDragging || mPanDragReport) {
                var time=done-started;
                mPanDragFrames++;
                mPanDragTotalMs+=time;
                if (time>mPanDragMaxMs) { mPanDragMaxMs=time; }
            }
            if (mPanDragReport) {
                mPanDragReport=false;
                System.println("#SC drag frames="+mPanDragFrames+" total_ms="+mPanDragTotalMs+
                    " max_ms="+mPanDragMaxMs+" sound="+mSound.mMode);
            }
            return;
        }
        if (mMap) {
            mapView(dc,w,h,mPlayerX.toNumber(),mPlayerZ.toNumber());
            return;
        }
        var buffers=mBuffers;
        if (!mReady || buffers==null) {
            dc.setColor(0xffedbf,0x234b5b);
            dc.clear();
            dc.drawText(w*.5f,h*.45f,Graphics.FONT_SMALL,"Scheria",Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        if (mWalking) { walk(); }
        dc.drawScaledBitmap(0,0,w,h,buffers[mFront]);
        if (mPanSector<0) { drawPlayer(dc,w); }
        drawHud(dc,w,h);
        if (mWalking) { WatchUi.requestUpdate(); }
    }

    private function foundLabel() as String {
        return foundCount(mFound)+" of "+IslandData.STOPS.size()+" found";
    }

    private function drawPointer(dc as Dc,x as Float,y as Float,towardX as Float,towardY as Float,size as Float) as Void {
        var backX=x-towardX*size;
        var backY=y-towardY*size;
        var wideX=towardY*size*.6f;
        var wideY=towardX*size*.6f;
        var leftX=backX-wideX;
        var leftY=backY+wideY;
        var rightX=backX+wideX;
        var rightY=backY-wideY;
        dc.setColor(0xf0c070,Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[x,y],[leftX,leftY],[rightX,rightY]]);
        dc.setColor(0x1c3444,Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawLine(x,y,leftX,leftY);
        dc.drawLine(leftX,leftY,rightX,rightY);
        dc.drawLine(rightX,rightY,x,y);
        dc.setPenWidth(1);
    }

    private function drawTarget(dc as Dc,w as Number,h as Number) as Void {
        var stop=IslandData.STOPS[mNearest];
        var x=IslandData.ROUTE_X[stop].toFloat();
        var z=IslandData.ROUTE_Z[stop].toFloat();
        var dx=x-mHeldX;
        var dz=z-mHeldZ;
        var depth=dx*mHeldSin+dz*mHeldCos;
        var side=dx*mHeldCos-dz*mHeldSin;
        var size=w*.055f;
        var rim=w*.5f-size;
        var awayX=side;
        var awayY=-depth;
        if (depth>=.7f) {
            var factor=mFocus*2.0f/depth;
            awayX=factor*side;
            awayY=mHorizon*2.0f+factor*(mHeldY-elevation(x,z))-h*.5f;
        }
        var away=Math.sqrt(awayX*awayX+awayY*awayY).toFloat();
        if (depth>=.7f && away<rim) {
            drawPointer(dc,w*.5f+awayX,h*.5f+awayY,0.0f,1.0f,size);
        } else {
            awayX/=away;
            awayY/=away;
            drawPointer(dc,w*.5f+awayX*rim,h*.5f+awayY*rim,awayX,awayY,size);
        }
    }

    private function drawHud(dc as Dc,w as Number,h as Number) as Void {
        var centre=Graphics.TEXT_JUSTIFY_CENTER;
        var found=isFound(mNearest);
        if (!found && mPanSector<0) { drawTarget(dc,w,h); }
        if (mHud>=HUD_FOUND) {
            var ending=mHud==HUD_ENDING;
            dc.setColor(0x1c3444,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0,0,w,h*.37f);
            dc.setColor(0xf0c070,Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0,0,w,h*.14f);
            dc.drawText(w*.5f,h*.147f,Graphics.FONT_XTINY,ending ? "Journey's end" : IslandData.LABELS[mPlace],centre);
            dc.setColor(0x1c3444,Graphics.COLOR_TRANSPARENT);
            dc.drawText(w*.5f,h*.065f,Graphics.FONT_XTINY,"FOUND · "+foundCount(mFound)+" of "+IslandData.STOPS.size(),centre);
            dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
            dc.drawText(w*.5f,h*.22f,Graphics.FONT_XTINY,ending ? "The Phaeacians ready a" : IslandData.TALES[mPlace*2],centre);
            dc.drawText(w*.5f,h*.29f,Graphics.FONT_XTINY,ending ? "ship to take you home." : IslandData.TALES[mPlace*2+1],centre);
            return;
        }
        var busy=mPanSector>=0 || mRenderRow>=-1;
        if (mHud==HUD_OFF && !busy) { return; }
        dc.setColor(0xffedbf,Graphics.COLOR_TRANSPARENT);
        var status="Menu";
        if (mPanSector>=0) { status="Building panorama"; }
        else if (busy) { status="Recentering"; }
        else {
            var dx=mPlayerX-Math.sin(mHeading)*5.5f-mHeldX;
            var dz=mPlayerZ-Math.cos(mHeading)*5.5f-mHeldZ;
            if (dx*dx+dz*dz>1.0f) { status="START: follow    Menu"; }
        }
        dc.drawText(w*.5f,h*.10f,Graphics.FONT_XTINY,IslandData.LABELS[mNearest],centre);
        if (!found) { dc.drawText(w*.5f,h*.174f,Graphics.FONT_XTINY,"Not found yet",centre); }
        dc.drawText(w*.5f,found ? h*.174f : h*.248f,Graphics.FONT_XTINY,status,centre);
    }
}

class ScheriaInput extends WatchUi.InputDelegate {
    private var mView as ScheriaView;
    function initialize(view as ScheriaView) { InputDelegate.initialize(); mView=view; }
    function onTap(evt as ClickEvent) as Boolean {
        var point=evt.getCoordinates();
        mView.tap(point[0],point[1]);
        return true;
    }
    function onKey(evt as KeyEvent) as Boolean {
        var key=evt.getKey();
        if (key==KEY_ESC) { mView.back(); return true; }
        if (mView.mMenuOpen) {
            if (key==KEY_UP) { mView.moveMenu(-1); }
            else if (key==KEY_DOWN) { mView.moveMenu(1); }
            else if (key==KEY_ENTER) { mView.selectMenu(mView.mMenuRow); }
            return true;
        }
        if (key==KEY_ENTER) { mView.recenter(); return true; }
        if (key==KEY_UP) {
            if (mView.mPanReady) { mView.turn(-1); }
            else { mView.panorama(); }
            return true;
        }
        if (key==KEY_DOWN && mView.mPanReady) { mView.turn(1); return true; }
        if (key==KEY_MENU) { mView.openMenu(); return true; }
        return false;
    }
    function onDrag(evt as DragEvent) as Boolean {
        return mView.dragPanorama(evt);
    }

    function onSwipe(evt as SwipeEvent) as Boolean {
        if (mView.mMenuOpen || mView.mPanReady) { return true; }
        var direction=evt.getDirection();
        if (direction==SWIPE_LEFT) { mView.turn(-1); return true; }
        if (direction==SWIPE_RIGHT) { mView.turn(1); return true; }
        if (direction==SWIPE_DOWN) { mView.panorama(); return true; }
        if (direction==SWIPE_UP) { mView.recenter(); return true; }
        return false;
    }
}
