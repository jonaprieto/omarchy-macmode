pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jonaprieto.macmode"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  property string profile: ""
  property string action: "status"
  readonly property bool mac: profile === "mac-en" || profile === "mac-es"
  readonly property bool spanish: profile === "mac-es" || profile === "omarchy-es"

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  function request(value) {
    if (control.running) {
      if (value === "status") refresh.restart()
      return
    }
    action = value
    control.running = true
  }
  Component.onCompleted: request("status")
  Timer { id: refresh; interval: 180; onTriggered: root.request("status") }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "activelayout" || event.name === "configreloaded") refresh.restart()
    }
  }
  Process {
    id: control
    command: ["python3", Quickshell.env("HOME") + "/.config/omarchy/plugins/jonaprieto.macmode/control.py", root.action]
    stdout: StdioCollector {
      onStreamFinished: {
        const value = text.trim()
        root.profile = ["mac-en","mac-es","omarchy-en","omarchy-es"].includes(value) ? value : ""
      }
    }
  }
  property bool opened: false
  function close() { opened = false }

  Timer { id: wheelPause; interval: 250 }
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰌌 " + (root.profile === "" ? "?" : root.spanish ? "ES" : "EN") + (root.mac ? " ⌘" : "")
    tooltipText: root.opened ? "" : strings.t(root.profile === "" ? "error" : "hint")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.opened = !root.opened
      if (mouseButton === Qt.RightButton) root.request("language")
    }
    onWheelMoved: function(delta) {
      if (!delta) return
      if (!wheelPause.running) root.request("language")
      wheelPause.restart()
    }
  }

  component Heading: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    font.bold: true
  }
  component Options: Row {
    id: choices
    required property bool mode
    width: parent.width
    spacing: Style.space(6)
    Repeater {
      model: choices.mode ? ["Omarchy", "⌘ Mac"] : ["English", "Español"]
      Button {
        required property string modelData
        required property int index
        width: (choices.width - choices.spacing) / 2
        bordered: true
        foreground: Commons.Color.popups.text
        selected: root.profile !== "" && (index === 1) === (choices.mode ? root.mac : root.spanish)
        text: modelData + (selected ? " ✓" : "")
        onClicked: {
          if (choices.mode) root.request(index ? "mac" : "omarchy")
          else root.request(index ? "es" : "en")
        }
      }
    }
  }
  PopupCard {
    id: popup
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: popup.fittedContentWidth(Style.space(350))
    contentHeight: popup.fittedContentHeight(body.implicitHeight)
    Column {
      id: body
      width: parent.width
      spacing: Style.space(9)
      Heading { text: strings.t("mode") }
      Options { mode: true }
      Heading { text: strings.t("language") }
      Options { mode: false }
      Heading {
        visible: root.mac
        text: strings.t("mapping") + "\n" + strings.t("hold")
        font.bold: false
        width: parent.width
        wrapMode: Text.Wrap
      }
      Row {
        id: keys
        width: parent.width
        spacing: Style.space(3)
        Repeater {
          model: root.mac ? ["Ctrl","⌥","⌘","","⌘","AltGr","Fn","Ctrl"] : ["Ctrl","Super","Alt","","AltGr","<>","Fn","Ctrl"]
          Rectangle {
            required property string modelData
            required property int index
            width: (keys.width - 7 * keys.spacing) * [0.13,0.15,0.10,0.11,0.15,0.15,0.08,0.13][index]
            height: Style.space(26)
            radius: Style.space(4)
            color: "transparent"
            border.color: modelData === "⌘" ? Commons.Color.accent : Qt.alpha(Commons.Color.popups.text, 0.35)
            Heading {
              anchors.centerIn: parent
              text: parent.modelData
              font.pixelSize: Style.font.body * 0.82
              font.bold: parent.modelData === "⌘"
            }
          }
        }
      }
    }
  }
}
