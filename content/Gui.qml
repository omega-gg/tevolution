//=================================================================================================
/*
    Copyright (C) 2020-2026 tevolution authors united with omega. <http://omega.gg/about>

    Author: Benjamin Arnaud. <http://bunjee.me> <bunjee@omega.gg>

    This file is part of tevolution.

    - GNU General Public License Usage:
    This file may be used under the terms of the GNU General Public License version 3 as published
    by the Free Software Foundation and appearing in the LICENSE.md file included in the packaging
    of this file. Please review the following information to ensure the GNU General Public License
    requirements will be met: https://www.gnu.org/licenses/gpl.html.

    - Private License Usage:
    tevolution licensees holding valid private licenses may use this file in accordance with the
    private license agreement provided with the Software or, alternatively, in accordance with the
    terms contained in written agreement between you and tevolution authors. For further
    information contact us at contact@omega.gg.
*/
//=================================================================================================

import QtQuick 1.0
import Sky     1.0

Item
{
    id: gui

    //---------------------------------------------------------------------------------------------
    // Properties
    //---------------------------------------------------------------------------------------------

    /* read */ property int step: pGetStep()

    property bool asynchronous: true

    /* read */ property variant server: core.server

    /* read */ property variant currentTab: core.tabs.currentTab

    property int size: (st.isTight) ? height / 3
                                    : Math.min(width, height) / 2

    // NOTE: Margins are 56 pixels on a 512 tag.
    property int sizeTag: size * 0.890625

    property variant tagImage: null

    // NOTE: This is useful to keep the tag visible during the opacity animation.
    property bool tagVisible: false

    //---------------------------------------------------------------------------------------------
    // Style

    /* read */ property int durationAnimation: st.duration_normal

    //---------------------------------------------------------------------------------------------
    // Private

//#!MOBILE
    // NOTE: The update button is only visible on the landing page.
    property bool pVersion: (step == 0 && online.version && online.version != sk.version)
//#END

    property int pSizeLoader: Math.max(st.dp3, height / 128)

    property bool pAudio: (player.outputActive == AbstractBackend.OutputAudio || player.isAudio
                           ||
                           player.hasOutput)

    property bool pCoverActive: (step > 1 && (player.isStopped || player.isStarting
                                              ||
                                              player.isResuming || pAudio))

    property string pCover: ""

    property int pStep: -1

    //---------------------------------------------------------------------------------------------
    // Settings
    //---------------------------------------------------------------------------------------------

    opacity: 0

    //---------------------------------------------------------------------------------------------
    // Animations
    //---------------------------------------------------------------------------------------------

    Behavior on opacity
    {
        PropertyAnimation
        {
            duration: st.duration_normal

            easing.type: st.easing
        }
    }

    //---------------------------------------------------------------------------------------------
    // Events
    //---------------------------------------------------------------------------------------------

    Component.onCompleted:
    {
        core.applyBackend(player);

        opacity = 1.0;

        core.generateSource();

        // NOTE: Updating screen savers right away.
        onActiveChanged();
    }

    onPCoverActiveChanged:
    {
        if (pStep < 2 || (pStep == 2 && step == 1))
        {
            behaviorOpacity.enabled = true;

            if (pCoverActive) cover.opacity = 1.0;
            else              cover.opacity = 0.0;

            behaviorOpacity.enabled = false;
        }
        else if (pCoverActive) cover.opacity = 1.0;
        else                   cover.opacity = 0.0;

        pStep = step;
    }

    //---------------------------------------------------------------------------------------------
    // Connections
    //---------------------------------------------------------------------------------------------

    Connections
    {
        target: sk

        /* QML_CONNECTION */ function onPlaybackUpdated(status)
        {
            if      (status == Sk.Play)     player.play            ();
            else if (status == Sk.Pause)    player.pause           ();
            else if (status == Sk.Previous) player.setPreviousTrack();
            else if (status == Sk.Next)     player.setNextTrack    ();
            else                            player.stop            ();
        }

        /* QML_CONNECTION */ function onPlaybackSeek(msec) { player.seek(msec) }
    }

    Connections
    {
        target: server

        /* QML_CONNECTION */ function onConnectedChanged()
        {
//#DESKTOP
            if (server.isConnected) pActivate();
//#END
            pHidePlayback();
        }
    }

    //---------------------------------------------------------------------------------------------
    // Functions
    //---------------------------------------------------------------------------------------------

    function toggleFullScreen()
    {
        if (window.fullScreen == false)
        {
            // NOTE android: We call this before applying fullScreen otherwise the cutout edges are
            //               glitching.
            sk.requestLandscape(true);

            window.fullScreen = true;

            if (player.isPlaying == false) return;

            window.idle = true;
        }
        else pRestoreFullScreen();
    }

    //---------------------------------------------------------------------------------------------
    // Events

    function onMessageReceived(message) {}

    function onBeforeClose() {}

    function onActiveChanged()
    {
        // NOTE: When active we want to avoid screen savers at all time.
        if (window.isActive)
        {
            sk.screenDimEnabled   = false;
            sk.screenSaverEnabled = false;
        }
        else
        {
            sk.screenDimEnabled   = true;
            sk.screenSaverEnabled = true;
        }
    }

    function onIdleChanged()
    {
        if (window.idle) sk.cursorVisible = false;
        else             sk.cursorVisible = true;
    }

    //---------------------------------------------------------------------------------------------
    // Keys

    function onKeyPressed(event)
    {
        if (event.key == Qt.Key_Escape)
        {
            event.accepted = true;

            pClose();
        }
        else if (event.key == Qt.Key_Q && event.modifiers == Qt.ControlModifier)
        {
            event.accepted = true;

            window.close();
        }
        else if (event.key == Qt.Key_Return || event.key == Qt.Key_Enter)
        {
            event.accepted = true;

            toggleFullScreen()
        }
//#!DEPLOY
        else if (event.key == Qt.Key_F10)
        {
            event.accepted = true;

            pTakeShotC();
        }
        else if (event.key == Qt.Key_F11)
        {
            event.accepted = true;

            pTakeShotB();
        }
        else if (event.key == Qt.Key_F12)
        {
            event.accepted = true;

            pTakeShotA();
        }
//#END
    }

    function onKeyReleased(event) {}

    //---------------------------------------------------------------------------------------------

    function keyPressed(event) {}

    function keyReleased(event) {}

    //---------------------------------------------------------------------------------------------
    // Private

//#DESKTOP
    function pActivate()
    {
        if (window.isActive) return;

        window.activate();
    }
//#END

    function pClose()
    {
        window.close();
    }

    function pRestoreFullScreen()
    {
        sk.requestLandscape(false);

        window.fullScreen = false;
//#!MAC+!MOBILE
        // FIXME macOS: We can't go from full screen to normal window right away.
        //              This could be related to the animation.
        window.maximized = false;
//#END
    }

    // NOTE: The playback goes on in the background with its controls.
    function pUpdatePlayback()
    {
        if (player.hasStarted == false) return;

        // NOTE: We update the title as well, the track might have loaded since.
        sk.showPlayback(st.getTabTitle(currentTab.title, currentTab.state, currentTab.source),
                        currentTab.author, currentTab.cover);

        sk.updatePlayback(player.isPlaying, player.currentTime, player.duration);
    }

    function pHidePlayback()
    {
        if (player.hasStarted) return;

        // NOTE: The playback stays while a device is connected, android forbids starting it
        //       again from the background.
        if (server.isConnected)
        {
            sk.updatePlayback(false, -1, -1);
        }
        else sk.hidePlayback();
    }

    function pGetStep()
    {
        if (player.hasStarted)
        {
            return 3;
        }
        else if (server.isConnected)
        {
            if (player.source) return 2;
            else               return 1;
        }
        else return 0;
    }

    function pGetCover()
    {
        var cover = currentTab.cover;

        // NOTE: We want to avoid a blank cover when the track is loading.
        if (currentTab.isLoading && cover == "")
        {
            return pCover;
        }
        else return cover;
    }

//#!DEPLOY
    //---------------------------------------------------------------------------------------------
    // Dev

    function pTakeShotA() // Desktop
    {
        window.clearHover();

        window.hoverEnabled = false;

        var width = 1920;

        window.width  = width;
        window.height = width * 0.5625; // 16:9 ratio

        st.ratio = 2.0;

        // NOTE desktop: We want to avoid the black bars on the cover.
        cover.fillMode = AbstractBackend.PreserveAspectCrop;

        var path = "../dist/screens";

        pLoadShotA();

        pSaveShotA(path + "/tevolutionA.png");

        pLoadShotB();

        pSaveShotA(path + "/tevolutionB.png");

        pLoadShotC();

        pSaveShotA(path + "/tevolutionC.png");

        pLoadShotD();

        pSaveShotA(path + "/tevolutionD.png");

        window.compressShots(path);

        window.close();
    }

    function pTakeShotB() // iOS
    {
        window.clearHover();

        window.hoverEnabled = false;

        window.borderSize = 0;

        var path = "../dist/pictures/iOS";

        pLoadShotA();

        pSaveShotC(path + "/A");

        pLoadShotB();

        pSaveShotC(path + "/B");

        pLoadShotC();

        pSaveShotC(path + "/C");

        pLoadShotD();

        pSaveShotC(path + "/D");

        window.compressShots(path);

        window.close();
    }

    function pTakeShotC() // Android
    {
        window.clearHover();

        window.hoverEnabled = false;

        window.borderSize = 0;

        st.ratio = 1.0;

        window.width  = 1024;
        window.height = 500;

        var path = "../dist/pictures/android";

        pLoadShotA();

        pSaveShotB(path + "/tevolution.jpg", 90);

        st.ratio = 3.497;

        window.width  = 2560;
        window.height = 1440;

        pSaveShotB(path + "/tevolutionMobileA.jpg", -1);

        pLoadShotB();

        pSaveShotB(path + "/tevolutionMobileB.jpg", -1);

        pLoadShotC();

        pSaveShotB(path + "/tevolutionMobileC.jpg", -1);

        pLoadShotD();

        pSaveShotB(path + "/tevolutionMobileD.jpg", -1);

        window.compressShots(path);

        window.close();
    }

    //---------------------------------------------------------------------------------------------

    function pLoadShotA()
    {
        core.generateSourceTag("https://omega.gg/tevolution");

        loaderConnect.item.codeNumber.text = "123 123 123 123";

        // NOTE: Wait for the VideoTag to load.
        sk.wait(2000);
    }

    function pLoadShotB()
    {
        step = 1;

        flag.running = false;
    }

    function pLoadShotC()
    {
        step = 2;

        core.sendMessage("https://www.youtube.com/watch?v=n5vjV4hwRxo");

        // NOTE: Wait for the source to load.
        sk.wait(2000);

        itemLoading.running = false;

        itemLoading.opacity = 1.0;
    }

    function pLoadShotD()
    {
        itemLoading.visible = false;

        player.videoTag = true;
    }

    //---------------------------------------------------------------------------------------------

    function pSaveShotA(path)
    {
        sk.wait(1000);

        window.saveShot(path);
    }

    function pSaveShotB(path, quality)
    {
        sk.wait(1000);

        window.saveShot(path, 0, 0, -1, -1, "jpg", quality);
    }

    function pSaveShotC(path)
    {
        st.ratio = 3.0;

        window.width  = 2688;
        window.height = 1242;

        pSaveShotB(path + "A.jpg", -1);

        window.width  = 2208;
        window.height = 1242;

        pSaveShotB(path + "B.jpg", -1);

        st.ratio = 2.0;

        window.width  = 2732;
        window.height = 2048;

        pSaveShotB(path + "C.jpg", -1);
    }
//#END

    //---------------------------------------------------------------------------------------------
    // Children
    //---------------------------------------------------------------------------------------------

//#DESKTOP
    ViewDrag
    {
        anchors.fill: parent

        dragEnabled: (window.fullScreen == false)

        cursor: Qt.PointingHandCursor

        onDoubleClicked:
        {
//#MAC
            // FIXME macOS: Setting fullscreen from the double click event seems to skip the mouse
            //              release event. So we wait a bit.
            sk.wait(200);
//#END

            toggleFullScreen();
        }
    }
//#END

    Rectangle
    {
        anchors.fill: parent

        visible: (opacity != 0.0)

        opacity: (step > 1) ? 1.0 : 0.0

        color: "black"

        Behavior on opacity
        {
            PropertyAnimation
            {
                duration: durationAnimation

                easing.type: st.easing
            }
        }
    }

    Player
    {
        id: player

        anchors.fill: parent

        visible: (hasStarted && pCoverActive == false)

        server: gui.server

        tabs: core.tabs

        onClearCache: core.clearCache()

        // NOTE: The playback controls take the time after a seek.
        onStateLoadChanged: pUpdatePlayback()

        onDurationChanged: pUpdatePlayback()

        onIsPlayingChanged:
        {
//#DESKTOP
            if (isPlaying) pActivate();

//#END
            pUpdatePlayback();
        }

        onHasStartedChanged:
        {
            if (hasStarted) pUpdatePlayback();
            else            pHidePlayback  ();
        }

//#DESKTOP
        onSourceChanged:
        {
            pActivate();

            pUpdatePlayback();
        }
//#ELSE
        onSourceChanged: pUpdatePlayback()
//#END
    }

    // FIXME: When resuming the player gets black right before starting.
    //        So we make sure we have the cover in the foreground.
    ImageScale
    {
        id: cover

        anchors.fill: player

        visible: (opacity != 0.0)
        opacity: 0.0

        source: pGetCover()

        fillMode: player.fillMode

        cache: false

        // NOTE: When we switch from playback to the cover we want to avoid blinking on the
        //       previous cover.
        onVisibleChanged:
        {
            if (visible)
            {
                if (pCover) loadSource(pCover);

                asynchronous = gui.asynchronous;
            }
            else
            {
                // NOTE: Backuping the old cover to avoid setting it to 'pixmap' in clearPixmap.
                var cover = pCover;

                clearPixmap();

                pCover = cover;

                // NOTE: Disabling asynchronous so we can load the cover as fast as possible before
                //       it gets visible.
                asynchronous = false;
            }
        }

        onSourceChanged: pCover = source

        Behavior on opacity
        {
            id: behaviorOpacity

            enabled: false

            PropertyAnimation
            {
                duration: durationAnimation

                easing.type: st.easing
            }
        }
    }

    Noise
    {
        id: noise

        anchors.fill: parent

        visible: (opacity != 0.0)

        opacity: (step == 0) ? 0.6 : 0.0

        interval: st.noise_interval

//#QT_NEW
        fillMode: Noise.PreserveAspectCrop
//#END

        color: st.noise_color

        Behavior on opacity
        {
            PropertyAnimation
            {
                duration: durationAnimation

                easing.type: st.easing
            }
        }
    }

    AnimatedLoader
    {
        id: flag

        anchors.fill: parent

        opacity: (step == 1) ? 1.0 : 0.0

        durationAnimation: gui.durationAnimation
    }

    Loader
    {
//#!DEPLOY
        id: loaderConnect
//#END

        anchors.fill: parent

        source: (step < 2 || tagVisible) ? "PageConnect.qml" : ""

//#QT_NEW
        asynchronous: true
//#END
    }

    Loader
    {
        anchors.fill: parent

        source: (step > 1 && player.videoTag) ? "PageTag.qml" : ""

//#QT_NEW
        asynchronous: true
//#END
    }

    Subtitle
    {
        player: player

        function onUpdateMargin()
        {
            margin = applySize(player, cover);
        }
    }

    AnimatedLoader
    {
//#!DEPLOY
        id: itemLoading
//#END

        anchors.left  : parent.left
        anchors.right : parent.right
        anchors.bottom: parent.bottom

//#QT_6:ANDROID
        // NOTE Qt6: We want the loading bar to appear above the OS controls.
        anchors.bottomMargin: gui.SafeArea.margins.bottom
//#END

        height: pSizeLoader

        opacity: (player.isPlaying && player.isLoading) ? 0.8 : 0.0
    }

    ButtonTouchIcon
    {
        margins: st.dp8

//#MOBILE
            // NOTE mobile: Updates are handled by the stores.
            visible: false
//#ELIF WINDOWS
            // NOTE windows/uwp: Updates are handled by the store.
            visible: (sk.isUwp == false && pVersion)
//#ELSE
            visible: pVersion
//#END

        highlighted: isFocused

        icon: st.icon_download

        onClicked:
        {
            // NOTE: We add a two step click to avoid updating by mistake.
            if (isFocused == false)
            {
                setFocus();

                return;
            }

            if (core.updateVersion())
            {
                window.close();

                return;
            }

            Qt.openUrlExternally("https://omega.gg/tevolution/get");
        }
    }

//#DESKTOP
    ButtonsWindow
    {
        anchors.top  : parent.top
        anchors.right: parent.right

        visible: (window.isEntered && window.idle == false)

//#QT_NEW
        buttonMinimize.margins: st.dp10
        buttonMaximize.margins: st.dp10
        buttonClose   .margins: st.dp6
//#END

        buttonMinimize.visible: (st.isTight == false)
        buttonMaximize.visible: buttonMinimize.visible
    }
//#END
}
