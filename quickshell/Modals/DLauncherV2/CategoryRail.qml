pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services
import qs.DCommon.Widgets

// App categories as one card of rows beside the results, in place of the section header dropdown.
Item {
    id: root

    property var controller: null
    // Clicking a category keeps typing in the search field.
    property Item focusReturnTarget: null

    readonly property var categories: controller?.appCategories ?? []
    // No category picked means all apps.
    readonly property string current: controller?.appCategory || I18n.tr("All")
    readonly property real padding: Theme.spacingXS

    LauncherCard {
        id: card

        // The card runs the full height of the results area; its rows scroll inside it.
        anchors.fill: parent

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: root.padding
            clip: true
            model: root.categories
            boundsBehavior: Flickable.StopAtBounds

            delegate: DNavListItem {
                required property string modelData
                required property int index

                width: list.width
                focusPolicy: Qt.NoFocus
                // Rows share the card's surface; only the picked category gets its own.
                surfaceColor: "transparent"
                border.width: 0
                iconName: AppSearchService.getCategoryIcon(modelData)
                title: modelData
                isSelected: modelData === root.current
                firstInGroup: index === 0
                lastInGroup: index === root.categories.length - 1
                onClicked: {
                    root.controller?.setAppCategory(modelData);
                    root.focusReturnTarget?.forceActiveFocus();
                }
            }
        }
    }
}
