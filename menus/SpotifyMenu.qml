import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../services"
import "../components"

// Now-playing panel for Spotify (MPRIS): album art, metadata, scrubber, transport, volume.
// The scrubber follows SpotifyService.position and seeks only once a drag ends.
DropdownPopup {
    id: root

    property bool _holding: false
    readonly property real artSize: Math.round(84 * Theme.fontScale)
    readonly property string artSource: SpotifyService.artUrl || (SpotifyService.player?.trackArtUrl ?? "")

    function _hold(on) {
        if (on === root._holding)
            return;
        root._holding = on;
        SpotifyService.setMenuOpen(on);
    }

    // Seconds -> "m:ss".
    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        const s = total % 60;
        return Math.floor(total / 60) + ":" + (s < 10 ? "0" : "") + s;
    }

    panelWidth: Math.round(320 * Theme.fontScale)
    centerX: true
    Component.onCompleted: if (root.isOpen) root._hold(true)
    onIsOpenChanged: root._hold(root.isOpen)
    Component.onDestruction: root._hold(false)

    // ── Spotify not running ─────────────────────────────────────
    ColumnLayout {
        visible: !SpotifyService.available
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        ThemedIcon {
            Layout.alignment: Qt.AlignHCenter
            name: "spotify"
            size: Theme.menuIconSize * 2
            color: Theme.textFaint
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: "Spotify is not running"
            dim: true
        }
    }

    // ── Now playing ─────────────────────────────────────────────
    ColumnLayout {
        visible: SpotifyService.available
        Layout.fillWidth: true
        spacing: Theme.menuSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.menuSpacing

            ClippingRectangle {
                Layout.preferredWidth: root.artSize
                Layout.preferredHeight: root.artSize
                radius: Theme.badgeRadius
                color: Theme.surface

                // Fallback tile while there is no (loaded) cover.
                ThemedIcon {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    name: "spotify"
                    size: Math.round(root.artSize * 0.45)
                    color: Theme.textFaint
                }
                Image {
                    id: art
                    anchors.fill: parent
                    visible: status === Image.Ready
                    source: (root.isOpen || root.visible) ? root.artSource : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    sourceSize.width: root.artSize * 2
                    sourceSize.height: root.artSize * 2
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: SpotifyService.title || "Unknown title"
                    font.pixelSize: Theme.menuFontSizeLarge
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: SpotifyService.artist ?? ""
                    dim: true
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: SpotifyService.album ?? ""
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }

        // ── Scrubber + elapsed / total ──────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            ThemedSlider {
                id: scrubber
                Layout.fillWidth: true
                from: 0
                to: Math.max(0, SpotifyService.length)
                value: SpotifyService.position
                enabled: SpotifyService.canSeek && SpotifyService.length > 0
                onReleased: v => SpotifyService.seek(v)
            }

            RowLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.fillWidth: true
                    text: root.formatTime(scrubber.shownValue)
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
                StyledText {
                    text: root.formatTime(SpotifyService.length)
                    dim: true
                    font.pixelSize: Theme.menuFontSizeSmall
                }
            }
        }

        // ── Transport controls ──────────────────────────────────
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.menuSpacing

            PillBadge {
                icon: "prev"
                square: true
                enabled: SpotifyService.canGoPrevious
                onClicked: SpotifyService.previous()
            }
            PillBadge {
                icon: SpotifyService.isPlaying ? "pause" : "play"
                square: true
                radius: width / 2
                fill: Theme.capsule
                fg: Theme.capsuleFg
                enabled: SpotifyService.canTogglePlaying
                onClicked: SpotifyService.togglePlaying()
            }
            PillBadge {
                icon: "next"
                square: true
                enabled: SpotifyService.canGoNext
                onClicked: SpotifyService.next()
            }
        }

        SliderRow {
            visible: SpotifyService.volumeSupported
            Layout.fillWidth: true
            label: "Volume"
            from: 0
            to: 1
            stepSize: 0.01
            value: SpotifyService.volume
            formatter: v => Math.round(v * 100) + "%"
            onMoved: v => SpotifyService.setVolume(v)
        }
    }
}
