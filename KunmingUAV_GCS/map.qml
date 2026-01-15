import QtQuick 2.12
import QtQuick.Window 2.12
import QtLocation 5.12
import QtPositioning 5.12

Rectangle {
    id: root
    color: "#050505"
    clip: true

    property bool isOnlineMode: false
    property double centerLat: 25.04
    property double centerLon: 102.73
    property double pixelsPerDegree: 200000.0

    function getDroneRotation() {
        var parts = droneBridge.distance.split(', ');
        if (parts.length > 1) return parseFloat(parts[1].replace("°", ""));
        return 0;
    }

    ListModel { id: waypointsModel }
    PositionSource { id: myPositionSource; active: true; updateInterval: 1000 }
    Plugin { id: mapPlugin; name: "osm" }

    // --- 在线地图 ---
    Map {
        id: onlineMap
        anchors.fill: parent
        visible: root.isOnlineMode; enabled: root.isOnlineMode
        plugin: mapPlugin
        center: QtPositioning.coordinate(root.centerLat, root.centerLon)
        zoomLevel: 14; gesture.enabled: true

        MapQuickItem {
            coordinate: QtPositioning.coordinate(
                droneBridge.latitude === 0 ? root.centerLat : droneBridge.latitude,
                droneBridge.longitude === 0 ? root.centerLon : droneBridge.longitude
            )
            z: 999; anchorPoint.x: 30; anchorPoint.y: 30
            sourceItem: Item {
                width: 60; height: 60
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; transformOrigin: Item.Center
                    rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            var ctx = getContext("2d"); ctx.reset();
                            ctx.fillStyle = "#FF3333"; ctx.shadowBlur = 5; ctx.shadowColor = "black";
                            ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.closePath();
                            ctx.fill(); ctx.strokeStyle = "white"; ctx.lineWidth = 2; ctx.stroke();
                        }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                    }
                }
            }
        }
    }

    // --- 离线地图 ---
    Item {
        id: offlineGroup
        anchors.fill: parent
        visible: !root.isOnlineMode; enabled: !root.isOnlineMode; clip: true

        Item {
            id: mapContainer
            width: mapImage.paintedWidth > 0 ? mapImage.paintedWidth : root.width
            height: mapImage.paintedHeight > 0 ? mapImage.paintedHeight : root.height
            x: (root.width - width * scale) / 2
            y: (root.height - height * scale) / 2
            transformOrigin: Item.TopLeft

            Image {
                id: mapImage
                // 请确保路径正确，如果不显示请检查路径
                source: "file:///D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png"
                fillMode: Image.PreserveAspectFit
                onStatusChanged: if (status === Image.Ready) root.fitMapToScreen()
            }

            Item {
                width: 60; height: 60; z: 100; scale: 1 / mapContainer.scale
                x: (droneBridge.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 30
                y: (centerLat - droneBridge.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 30
                Item {
                    anchors.centerIn: parent; width: 60; height: 60
                    rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            var ctx = getContext("2d"); ctx.reset();
                            ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40);
                            ctx.lineTo(5, 50); ctx.closePath();
                            ctx.fill(); ctx.strokeStyle = "white"; ctx.lineWidth = 2; ctx.stroke();
                        }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            drag.target: mapContainer
            drag.maximumX: 0; drag.maximumY: 0
            drag.minimumX: root.width - (mapContainer.width * mapContainer.scale)
            drag.minimumY: root.height - (mapContainer.height * mapContainer.scale)
            onWheel: {
                if (!root.isOnlineMode) {
                    var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85;
                    var oldScale = mapContainer.scale;
                    var minS = Math.max(root.width / mapContainer.width, root.height / mapContainer.height);
                    var newScale = Math.min(Math.max(oldScale * zoomFactor, minS), 50.0);
                    var mouseX = wheel.x - mapContainer.x;
                    var mouseY = wheel.y - mapContainer.y;
                    var nextX = wheel.x - mouseX * (newScale / oldScale);
                    var nextY = wheel.y - mouseY * (newScale / oldScale);
                    if (nextX > 0) nextX = 0; if (nextY > 0) nextY = 0;
                    var minX = root.width - mapContainer.width * newScale;
                    var minY = root.height - mapContainer.height * newScale;
                    if (nextX < minX) nextX = minX; if (nextY < minY) nextY = minY;
                    mapContainer.scale = newScale; mapContainer.x = nextX; mapContainer.y = nextY;
                }
            }
            onDoubleClicked: root.fitMapToScreen()
        }
    }

    function fitMapToScreen() {
        if (mapImage.paintedWidth <= 0) return;
        var s = Math.max(root.width / mapImage.paintedWidth, root.height / mapImage.paintedHeight);
        mapContainer.scale = s;
        mapContainer.x = (root.width - mapImage.paintedWidth * s) / 2;
        mapContainer.y = (root.height - mapImage.paintedHeight * s) / 2;
    }

    onWidthChanged: if(!root.isOnlineMode) fitMapToScreen()
    onHeightChanged: if(!root.isOnlineMode) fitMapToScreen()

    // --- 1. 水平航向仪 (HSI) [修改位置：左下角] ---
    Rectangle {
        id: headingIndicator
        z: 1000
        width: 140; height: 140

        // 靠左下角
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 20

        color: "#CC111111"
        radius: width / 2
        border.color: "white"
        border.width: 1

        // 静态刻度盘
        Canvas {
            id: compassDial
            anchors.fill: parent
            anchors.margins: 5
            rotation: 0

            onPaint: {
                var ctx = getContext("2d"); ctx.reset();
                var cx = width / 2; var cy = height / 2;
                var r = width / 2 - 5;
                ctx.strokeStyle = "white"; ctx.fillStyle = "white";
                ctx.font = "10px Arial"; ctx.textAlign = "center";

                for (var i = 0; i < 360; i += 10) {
                    var angle = (i - 90) * Math.PI / 180;
                    ctx.beginPath();
                    var lineLen = (i % 30 === 0) ? 12 : 6;
                    ctx.moveTo(cx + Math.cos(angle) * (r - lineLen), cy + Math.sin(angle) * (r - lineLen));
                    ctx.lineTo(cx + Math.cos(angle) * r, cy + Math.sin(angle) * r);
                    ctx.stroke();

                    if (i % 90 === 0) {
                        var label = i === 0 ? "N" : i === 90 ? "E" : i === 180 ? "S" : "W";
                        ctx.fillText(label, cx + Math.cos(angle) * (r - 22), cy + Math.sin(angle) * (r - 22) + 4);
                    }
                }
            }
        }

        // 动态飞机图标
        Item {
            anchors.centerIn: parent
            width: 40; height: 40
            rotation: root.getDroneRotation()

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d"); ctx.reset();
                    ctx.fillStyle = "#00FF00";
                    ctx.beginPath();
                    ctx.moveTo(20, 5); ctx.lineTo(35, 35); ctx.lineTo(20, 28); ctx.lineTo(5, 35);
                    ctx.closePath();
                    ctx.fill();
                    ctx.strokeStyle = "white"; ctx.lineWidth = 1; ctx.stroke();
                }
                Connections {
                    target: droneBridge
                    onDataChanged: parent.requestPaint()
                }
            }
        }

        // 顶部对齐红线
        Rectangle {
            width: 2; height: 10; color: "red"
            anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter
        }
    }

    // --- 2. 数据文字栏 [修改位置：紧贴航向仪右侧] ---
    Column {
        z: 999

        // 锚定在航向仪的右边
        anchors.left: headingIndicator.right
        anchors.bottom: parent.bottom
        anchors.margins: 20

        spacing: 5

        Text { text: "飞行高度: " + droneBridge.altitude + "m"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "Home点: " + droneBridge.distance; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "水平速度: " + droneBridge.horizontalSpeed.toFixed(1) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "垂直速度: " + droneBridge.verticalSpeed.toFixed(1) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
    }

    // --- 模式切换按钮 (右上角) ---
    Rectangle {
        z: 999; width: 140; height: 35;
        anchors.right: parent.right; anchors.top: parent.top;
        anchors.topMargin: 70; anchors.rightMargin: 20;
        radius: 6; color: "white"; border.color: "#ccc"

        Text { anchors.centerIn: parent; text: root.isOnlineMode ? "在线模式" : "离线模式"; font.bold: true }
        MouseArea { anchors.fill: parent; onClicked: { root.isOnlineMode = !root.isOnlineMode; if (!root.isOnlineMode) root.fitMapToScreen() } }
    }
}
