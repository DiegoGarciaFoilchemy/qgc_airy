import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls
import QGroundControl.Palette
import QGroundControl.ScreenTools

/// Status page for the Airy boat.
/// Shows the state and the value of the systems that report through MAVLink:
/// the two ultrasonic sensors, the motion sensor, the speed over ground,
/// the user input and the boat heave.
Item {
    id: root
    width: parent ? parent.width : 1280
    height: parent ? parent.height : 760
    property var vehicle: globals.activeVehicle

    QGCPalette { id: qgcPal; colorGroupEnabled: true }

    readonly property real _unitPx:     14

    /// Text scale for this page. _unitPx still sets the card sizes, so the text
    /// grows without moving the layout.
    readonly property real _fontScale:  1.15

    property real _outerMarginX:        _unitPx * 0.3
    property real _outerMarginY:        _unitPx * 0.2
    property real _columnGap:           _unitPx * 0.6
    property real _cardWidth:           _unitPx * 23
    property real _cardMinHeight:       _unitPx * 1
    property real _rowSpacing:          _unitPx * 0.3
    property real _titlePixelSize:      _unitPx * 1.3 * _fontScale
    property real _rowPixelSize:        _unitPx * 1.1 * _fontScale
    property real _rowInlineSpacing:    _unitPx * 0.6
    property real _contentMarginX:      _unitPx * 0.95
    property real _contentMarginY:      _unitPx * 0.4
    property real _cardCornerRadius:    _unitPx * 0.45
    property real _cardBottomPadding:   _unitPx * 2.
    property real _buttonWidth:         _unitPx * 10
    property real _buttonHeight:        _unitPx * 4.3

    /// State byte value that the firmware uses for a system that is not OK.
    readonly property int _stateNotOk: 255

    /// A message stream older than this is treated as not OK.
    readonly property real _staleMs: 3000

    readonly property color _okColor:   "#4caf50"
    readonly property color _badColor:  "#ff4d4d"
    readonly property color _idleColor: "#888888"

    /// True as soon as the vehicle reports any telemetry. Until then the page
    /// shows no values, because every fact still holds its default value.
    readonly property bool _telemetryLive: !!vehicle && vehicle.telemetryAvailable

    /// Incremented by the timer below. The status helpers read it, so every
    /// binding that uses them is re-evaluated on each tick. Without the tick the
    /// age of a message would never be checked again after the last value change.
    property int _tick: 0

    Timer {
        interval: 500
        running: true
        repeat: true
        onTriggered: root._tick++
    }

    function _factHasValue(fact) {
        return !!fact && fact.rawValue !== undefined && fact.rawValue !== null
    }

    function _statusIsBad(fact) {
        return _telemetryLive && _factHasValue(fact) && Number(fact.rawValue) === _stateNotOk
    }

    /// False when the last message of the card is older than _staleMs, and when
    /// no message has arrived since the application started.
    function _isLive(card, tick) {
        if (!_telemetryLive) {
            return false
        }

        var lastSeen = _factHasValue(card.lastSeenFact) ? Number(card.lastSeenFact.rawValue) : 0
        if (lastSeen <= 0) {
            return false
        }

        return (Date.now() - lastSeen) <= _staleMs
    }

    function _cardIsBad(card, tick) {
        return _telemetryLive && (!_isLive(card, tick) || _statusIsBad(card.statusFact))
    }

    function _statusText(card, tick) {
        if (!_telemetryLive || !_factHasValue(card.statusFact)) {
            return "-"
        }
        if (!_isLive(card, tick)) {
            return "NOT OK"
        }
        return _statusIsBad(card.statusFact) ? "NOT OK" : "OK"
    }

    function _statusColor(card, tick) {
        if (!_telemetryLive || !_factHasValue(card.statusFact)) {
            return _idleColor
        }
        return _cardIsBad(card, tick) ? _badColor : _okColor
    }

    function _valueText(entry, live) {
        if (!live || !_factHasValue(entry.fact)) {
            return "-"
        }

        var value = Number(entry.fact.rawValue)
        if (isNaN(value)) {
            return "-"
        }
        if (entry.decimals >= 0) {
            value = value.toFixed(entry.decimals)
        }

        return entry.unit ? value + " " + entry.unit : value
    }


    // Card definitions. Each card carries one status fact and a list of values.
    // The function reads the vehicle facts, so the binding that calls it is
    // re-evaluated when the active vehicle changes.
    function _buildCards() {
        return [
            {
                title:         "Ultrasonic Starboard",
                row:           0,
                column:        0,
                statusFact:    vehicle ? vehicle.uss1State : null,
                lastSeenFact:  vehicle ? vehicle.ussLastSeen : null,
                entries: [
                    { label: "Distance", fact: vehicle ? vehicle.uss1Distance : null, decimals: 2, unit: "m" }
                ]
            },
            {
                title:         "Ultrasonic Port",
                row:           0,
                column:        1,
                statusFact:    vehicle ? vehicle.uss2State : null,
                lastSeenFact:  vehicle ? vehicle.ussLastSeen : null,
                entries: [
                    { label: "Distance", fact: vehicle ? vehicle.uss2Distance : null, decimals: 2, unit: "m" }
                ]
            },
            {
                title:         "Motion Sensor",
                row:           0,
                column:        2,
                statusFact:    vehicle ? vehicle.attitudeState : null,
                lastSeenFact:  vehicle ? vehicle.attitudeLastSeen : null,
                entries: [
                    { label: "Pitch", fact: vehicle ? vehicle.pitch : null, decimals: 1, unit: "deg" },
                    { label: "Roll", fact: vehicle ? vehicle.roll : null, decimals: 1, unit: "deg" }
                ]
            },
            {
                title:         "Speed over Ground",
                row:           1,
                column:        0,
                statusFact:    vehicle ? vehicle.speedState : null,
                lastSeenFact:  vehicle ? vehicle.speedLastSeen : null,
                entries: [
                    { label: "SOG", fact: vehicle ? vehicle.sog : null, decimals: 1, unit: "knots" }
                ]
            },
            {
                title:         "Inputs",
                row:           1,
                column:        1,
                statusFact:    vehicle ? vehicle.joystickState : null,
                lastSeenFact:  vehicle ? vehicle.joystickLastSeen : null,
                entries: [
                    { label: "X", fact: vehicle ? vehicle.joystickX : null, decimals: 0, unit: "" },
                    { label: "Y", fact: vehicle ? vehicle.joystickY : null, decimals: 0, unit: "" }
                ]
            },
            {
                title:         "Boat Heave",
                row:           1,
                column:        2,
                statusFact:    vehicle ? vehicle.heaveState : null,
                lastSeenFact:  vehicle ? vehicle.heaveLastSeen : null,
                entries: [
                    { label: "Heave", fact: vehicle ? vehicle.bowHeight : null, decimals: 2, unit: "m" }
                ]
            }
        ]
    }

    property var subsystemCards: _buildCards()


    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    // Flat control button, same look as the original Reboot buttons.
    component PanelButton: Rectangle {
        property string label: ""

        signal clicked()

        width: root._buttonWidth
        height: root._buttonHeight
        radius: 4
        color: "#2f2f2f"
        border.color: "#ffffff"
        border.width: 1
        opacity: enabled ? 1.0 : 0.45

        Text {
            anchors.centerIn: parent
            text: parent.label
            color: "white"
            font.pixelSize: 16 * root._fontScale
        }

        MouseArea {
            anchors.fill: parent
            onClicked: parent.clicked()
        }
    }

    // Control buttons, centred above the status grid.
    RowLayout {
        id: buttonRow
        anchors.top: parent.top
        anchors.topMargin: _unitPx * 1.2
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: _unitPx

        PanelButton {
            label: "Reboot FCU"
            enabled: !!vehicle
            onClicked: vehicle.rebootVehicle()
        }

        PanelButton {
            label: "Reboot HMI"
            onClicked: Qt.quit()
        }
    }

    // Card layout UI
    Flickable {
        id: flickable
        anchors {
            top: buttonRow.bottom
            topMargin: _unitPx * 1.5
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        contentWidth: width
        contentHeight: gridLayout.implicitHeight + _outerMarginY
        clip: true

        GridLayout {
            id: gridLayout
            x: Math.max(_outerMarginX, (flickable.width - implicitWidth) / 2)
            columns: 3
            columnSpacing: _columnGap
            rowSpacing: _outerMarginY

            Repeater {
                model: subsystemCards

                Item {
                    id: cardDelegate
                    property var card: modelData

                    Layout.row: card.row
                    Layout.column: card.column
                    Layout.preferredWidth: _cardWidth
                    Layout.preferredHeight: cardContentLayout.implicitHeight + _cardBottomPadding
                    Layout.minimumHeight: _cardMinHeight


                    Rectangle {
                        id: infoCard
                        anchors.fill: parent
                        color: qgcPal.window
                        border.color: _cardIsBad(card, _tick) ? _badColor : qgcPal.text
                        border.width: _cardIsBad(card, _tick) ? 2 : 1
                        radius: _cardCornerRadius

                        ColumnLayout {
                            id: cardContentLayout
                            anchors.fill: parent
                            anchors.leftMargin: _contentMarginX
                            anchors.rightMargin: _contentMarginX
                            anchors.topMargin: _contentMarginY
                            anchors.bottomMargin: _contentMarginY
                            spacing: _rowSpacing

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: _rowInlineSpacing * 2

                                Label {
                                    text: card.title
                                    font.bold: true
                                    font.pixelSize: _titlePixelSize
                                    color: qgcPal.text
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Label {
                                    text: _statusText(card, _tick)
                                    font.bold: true
                                    font.pixelSize: _titlePixelSize
                                    color: _statusColor(card, _tick)
                                    horizontalAlignment: Text.AlignRight
                                    Layout.alignment: Qt.AlignRight
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: _rowSpacing

                                Repeater {
                                    model: cardDelegate.card.entries

                                    RowLayout {
                                        property var entry: modelData
                                        property bool live: _isLive(cardDelegate.card, _tick)

                                        Layout.fillWidth: true
                                        spacing: _rowInlineSpacing

                                        Label {
                                            text: entry.label
                                            font.pixelSize: _rowPixelSize
                                            color: qgcPal.text
                                            Layout.fillWidth: true
                                        }

                                        Label {
                                            text: _valueText(entry, live)
                                            font.pixelSize: _rowPixelSize
                                            color: live ? qgcPal.text : _idleColor
                                            horizontalAlignment: Text.AlignRight
                                            Layout.alignment: Qt.AlignRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

