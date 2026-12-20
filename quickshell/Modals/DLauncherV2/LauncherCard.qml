import QtQuick
import qs.Common

// The surface the launcher lays its category rows and its results on, styled like a grouped list.
Rectangle {
    id: card

    color: Theme.foregroundColor(Theme.cardSurface, Theme.isFloatingWindow(card))
    border.width: Theme.layerOutlineWidth
    border.color: Theme.outlineMedium
    radius: Theme.groupedListOuterRadius
}
