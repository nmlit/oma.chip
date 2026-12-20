import QtQuick
import qs.Commons
import qs.Ui

BarWidget {
  id: root

  readonly property string pluginId: "oma.chip"
  moduleName: pluginId

  readonly property var chip: bar && bar.shell ? bar.shell.serviceFor(pluginId) : null
  readonly property bool playing: chip ? chip.playing : false
  readonly property string tooltip: !playing ? "Ericade"
    : (chip.nowPlaying !== "" ? chip.nowPlaying : "Ericade – hämtar låt…")

  visible: chip !== null
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    slotSize: Style.bar.iconSlot
    tooltipText: root.tooltip
    // Baren läser texten när pekaren kommer in; visa ny låt direkt om den byts
    // medan man hovrar.
    onTooltipTextChanged: if (tooltipHovered && root.bar) root.bar.showTooltip(button, tooltipText)
    onTooltipHoveredChanged: if (root.chip) root.chip.hovered = tooltipHovered
    iconComponent: Component {
      Image {
        source: Qt.resolvedUrl(root.playing ? "icon-red.png" : "icon-white.png")
        width: Style.bar.iconCanvas
        height: Style.bar.iconCanvas
        sourceSize.width: Style.bar.iconCanvas * 3
        sourceSize.height: Style.bar.iconCanvas * 3
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
      }
    }
    onPressed: function(b) {
      if (b === Qt.LeftButton && root.chip) root.chip.toggle()
    }
  }
}
