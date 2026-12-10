import QtQuick
import QtTest
import "../package/contents/ui"

TestCase {
    name: "PlasmaPlayerSelection"
    QtObject {
        id: original
    }
    QtObject {
        id: replacement
    }
    QtObject {
        id: other
    }
    ListModel {
        id: players
        dynamicRoles: true
    }
    PlasmaPlayerSelection {
        id: selection
        model: players
        selectedIndex: 0
    }

    function test_restartAndSelection() {
        players.append({
            container: original
        });
        players.append({
            container: original
        });
        tryCompare(selection, "player", original);
        players.clear();
        tryCompare(selection, "player", null);

        players.append({
            container: original
        });
        players.append({
            container: replacement
        });
        tryCompare(selection, "player", replacement);

        players.setProperty(0, "container", replacement);
        players.append({
            container: other
        });
        tryCompare(selection, "currentIndex", 0);
        players.setProperty(0, "container", other);
        tryCompare(selection, "player", other);
        selection.selectedIndex = 1;
        tryCompare(selection, "player", replacement);
    }
}
