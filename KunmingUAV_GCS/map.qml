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

    ListModel { id: waypointsModel }

    // --- 定位组件 ---
    PositionSource {
        id: myPositionSource
        active: true; updateInterval: 1000
        onPositionChanged: {
            var coord = myPositionSource.position.coordinate;
            if (onlineMap.zoomLevel < 5 && root.isOnlineMode) {
                onlineMap.center = coord; onlineMap.zoomLevel = 15;
            }
        }
    }

    // --- 在线地图 ---
    Plugin {
        id: mapPlugin; name: "osm"
        PluginParameter { name: "osm.userAgent"; value: "KunmingGCS/1.0" }
        PluginParameter { name: "osm.mapping.cache.directory"; value: "osm_cache" }
    }

    Map {
        id: onlineMap
        anchors.fill: parent
        visible: root.isOnlineMode; enabled: root.isOnlineMode
        plugin: mapPlugin
        center: QtPositioning.coordinate(root.centerLat, root.centerLon)
        zoomLevel: 14; gesture.enabled: true

        // 你的位置 (蓝点)
        MapQuickItem {
            visible: myPositionSource.position.latitudeValid
            coordinate: myPositionSource.position.coordinate
            anchorPoint.x: 10; anchorPoint.y: 10
            sourceItem: Rectangle { width: 20; height: 20; radius: 10; color: "#007AFF"; border.width: 2; border.color: "white" }
        }

        // 🔴 在线模式无人机图标
        MapQuickItem {
            coordinate: QtPositioning.coordinate(
                droneBridge.latitude === 0 ? onlineMap.center.latitude : droneBridge.latitude,
                droneBridge.longitude === 0 ? onlineMap.center.longitude : droneBridge.longitude
            )
            z: 999; anchorPoint.x: 30; anchorPoint.y: 30
            sourceItem: Canvas {
                width: 60; height: 60
                // 绑定旋转角度（从 C++ 字符串中解析出角度数值）
                rotation: droneBridge.distance.split(', ')[1].replace("°", "")
                onPaint: {
                    var ctx = getContext("2d"); ctx.reset();
                    ctx.fillStyle = "#FF3333"; ctx.shadowBlur = 5; ctx.shadowColor = "black";
                    ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.closePath();
                    ctx.fill(); ctx.strokeStyle = "white"; ctx.lineWidth = 2; ctx.stroke();
                }
                // 监听 C++ 信号强制刷新
                Connections { target: droneBridge; onPositionChanged: sourceItem.requestPaint() }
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
            width: (visible && mapImage.paintedWidth > 0) ? mapImage.paintedWidth : root.width
            height: (visible && mapImage.paintedHeight > 0) ? mapImage.paintedHeight : root.height
            x: (root.width - width) / 2; y: (root.height - height) / 2
            transformOrigin: Item.TopLeft

            Image {
                id: mapImage
                source: "file:///D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png"
                fillMode: Image.PreserveAspectFit; mipmap: true
                onStatusChanged: if (status === Image.Ready && !root.isOnlineMode) root.fitMapToScreen()
            }

            // 离线航线绘制
            Canvas {
                id: routeCanvas
                anchors.fill: parent
                visible: offlineGroup.visible
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    if (waypointsModel.count < 2) return;
                    ctx.lineWidth = 4 / mapContainer.scale;
                    ctx.strokeStyle = "#00FF00";
                    ctx.beginPath();
                    ctx.moveTo(waypointsModel.get(0).x, waypointsModel.get(0).y);
                    for (var i = 1; i < waypointsModel.count; i++) {
                        ctx.lineTo(waypointsModel.get(i).x, waypointsModel.get(i).y);
                    }
                    ctx.stroke();
                }
            }
            onScaleChanged: if(offlineGroup.visible) routeCanvas.requestPaint()

            // 🔴 离线模式无人机图标
            Item {
                width: 60; height: 60; z: 100; scale: 1 / mapContainer.scale
                x: (droneBridge.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - width/2
                y: (centerLat - droneBridge.latitude) * pixelsPerDegree + (mapContainer.height / 2) - height/2

                // 绑定 C++ 的航向角
                rotation: droneBridge.distance.split(', ')[1].replace("°", "")

                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        ctx.fillStyle = "#FF3333";
                        ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.closePath();
                        ctx.fill(); ctx.strokeStyle = "white"; ctx.lineWidth = 2; ctx.stroke();
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: parent; enabled: offlineGroup.visible
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            drag.target: mapContainer
            drag.axis: Drag.XAndYAxis
            drag.maximumX: 0
            drag.maximumY: 0
            drag.minimumX: root.width - (mapContainer.width * mapContainer.scale)
            drag.minimumY: root.height - (mapContainer.height * mapContainer.scale)

            onClicked: {
                if (mouse.button === Qt.RightButton) {
                    var relX = (mouse.x - mapContainer.x) / mapContainer.scale;
                    var relY = (mouse.y - mapContainer.y) / mapContainer.scale;
                    waypointsModel.append({ "x": relX, "y": relY });
                    routeCanvas.requestPaint();
                }
            }

            onWheel: {
                if (!root.isOnlineMode) {
                    var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85;
                    var currentScale = mapContainer.scale;
                    var newScale = currentScale * zoomFactor;

                    var minS = Math.max(root.width / mapContainer.width, root.height / mapContainer.height);
                    if (newScale < minS) newScale = minS;
                    if (newScale > 50.0) newScale = 50.0;

                    var mouseX = wheel.x - mapContainer.x;
                    var mouseY = wheel.y - mapContainer.y;

                    var nextX = wheel.x - mouseX * (newScale / currentScale);
                    var nextY = wheel.y - mouseY * (newScale / currentScale);

                    if (nextX > 0) nextX = 0;
                    if (nextY > 0) nextY = 0;
                    var minX = root.width - mapContainer.width * newScale;
                    var minY = root.height - mapContainer.height * newScale;
                    if (nextX < minX) nextX = minX;
                    if (nextY < minY) nextY = minY;

                    mapContainer.scale = newScale;
                    mapContainer.x = nextX;
                    mapContainer.y = nextY;
                }
            }
            onDoubleClicked: root.fitMapToScreen()
        }
    }

    function fitMapToScreen() {
        if (mapContainer.width <= 0) return;
        var s = Math.max(root.width / mapContainer.width, root.height / mapContainer.height);
        mapContainer.scale = s;
        mapContainer.x = (root.width - mapContainer.width * s) / 2;
        mapContainer.y = (root.height - mapContainer.height * s) / 2;
    }

    onWidthChanged: if(!root.isOnlineMode) fitMapToScreen()
    onHeightChanged: if(!root.isOnlineMode) fitMapToScreen()

    // --- 切换按钮 ---
    Rectangle {
        z: 999; width: 140; height: 35
        anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 70; anchors.rightMargin: 20
        radius: 6; color: "white"; border.color: "#ccc"
        Row {
            anchors.centerIn: parent; spacing: 5
            Rectangle { width: 8; height: 8; radius: 4; color: root.isOnlineMode ? "#00FF00" : "#888"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.isOnlineMode ? "在线模式 (OSM)" : "离线模式 (SAT)"; font.bold: true; color: "#333"; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: { root.isOnlineMode = !root.isOnlineMode; if (!root.isOnlineMode) root.fitMapToScreen() }
        }
    }

    // --- HUD 数据悬浮窗 ---
    Column {
        id: flightInfoHUD
        z: 999
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 20
        spacing: 5

        Text {
            text: "飞行高度: " + droneBridge.altitude + "m"
            color: "white"; font.pixelSize: 16; font.family: "Microsoft YaHei"; font.bold: true
            style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "Home点: " + droneBridge.distance
            color: "white"; font.pixelSize: 16; font.family: "Microsoft YaHei"; font.bold: true
            style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "水平速度: " + droneBridge.horizontalSpeed + "m/s"
            color: "white"; font.pixelSize: 16; font.family: "Microsoft YaHei"; font.bold: true
            style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "垂直速度: " + droneBridge.verticalSpeed + "m/s"
            color: "white"; font.pixelSize: 16; font.family: "Microsoft YaHei"; font.bold: true
            style: Text.Outline; styleColor: "black"
        }
    }
}
