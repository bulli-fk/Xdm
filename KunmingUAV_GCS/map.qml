import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.12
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
    property bool isRoutePlannerOpen: false

    // =========================================================
    //           0. 新增状态管理
    // =========================================================
    // -1: 无选中, -2: Home点, >=0: 航点索引
    property int selectedIndex: -1

    // 获取指定索引的坐标对象 (用于计算基准点)
    function getCoordinateByIndex(idx) {
        if (idx === -2) return getCurrentHome();
        if (idx >= 0) {
            var m = getCurrentModel();
            if (idx < m.count) {
                var item = m.get(idx);
                return QtPositioning.coordinate(item.lat, item.lon);
            }
        }
        return null;
    }

    // 选中点逻辑
    function selectPoint(index) {
        selectedIndex = index;
        isRoutePlannerOpen = true; // 自动打开面板
        updateRefList(); // 更新基准点列表
        // 刷新输入框显示
        var coord = getCoordinateByIndex(index);
        if (coord) {
            inputLat.text = coord.latitude.toFixed(6);
            inputLon.text = coord.longitude.toFixed(6);
        }
    }

    // 更新基准点下拉列表 (排除自己)
    ListModel { id: refPointModel }
    function updateRefList() {
        refPointModel.clear();
        var home = getCurrentHome();
        // 如果当前选中的不是Home，且Home存在，则Home可以作为基准点
        if (selectedIndex !== -2 && home) {
            refPointModel.append({ "name": "Home 点", "idx": -2 });
        }

        var model = getCurrentModel();
        for (var i = 0; i < model.count; i++) {
            // 排除自己
            if (i !== selectedIndex) {
                refPointModel.append({ "name": "航点 " + (i + 1), "idx": i });
            }
        }
        // 重置下拉框选择
        if (refPointModel.count > 0) refPointCombo.currentIndex = 0;
    }

    // =========================================================
    //           数据模型
    // =========================================================

    // 在线数据
    property var onlineHome: null
    property var onlinePath: []
    ListModel { id: onlineRouteModel }

    // 离线数据
    property var offlineHome: null
    property var offlinePath: []
    ListModel { id: offlineRouteModel }

    // =========================================================
    //               核心逻辑
    // =========================================================

    function getCurrentModel() { return isOnlineMode ? onlineRouteModel : offlineRouteModel }
    function getCurrentHome() { return isOnlineMode ? onlineHome : offlineHome }

    function updatePath() {
        var path = []
        var home = getCurrentHome()
        var model = getCurrentModel()

        if (home) path.push(home)

        for (var i = 0; i < model.count; i++) {
            var item = model.get(i)
            path.push(QtPositioning.coordinate(item.lat, item.lon))
        }

        if (isOnlineMode) {
            root.onlinePath = path
        } else {
            root.offlinePath = path
            offlineRouteCanvas.requestPaint()
        }
    }

    // 添加航点
    function addWaypoint(coord) {
        var model = getCurrentModel()
        var index = model.count + 1
        model.append({
            "lat": coord.latitude,
            "lon": coord.longitude,
            "indexLabel": String(index)
        })
        updatePath()
    }

    // 更新坐标
    function updateWaypointCoordinate(index, lat, lon) {
        var model = getCurrentModel()
        if (index >= 0 && index < model.count) {
            model.setProperty(index, "lat", lat)
            model.setProperty(index, "lon", lon)
            updatePath()
        }
    }

    function deleteLastWaypoint() {
        var model = getCurrentModel()
        if (model.count > 0) {
            // 如果删除的点正好是被选中的点，重置选中状态
            if (selectedIndex === model.count - 1) selectedIndex = -1;
            model.remove(model.count - 1)
            updatePath()
        }
    }

    function setHomePoint(coord) {
        if (isOnlineMode) root.onlineHome = coord
        else root.offlineHome = coord
        updatePath()
    }

    function handleHomePointLogic(coord) {
        var home = getCurrentHome()
        if (home) {
            if (isOnlineMode) onlineMap.center = home
            else centerOfflineMap(home)
        } else {
            setHomePoint(coord)
        }
    }

    function centerOfflineMap(coord) {
        var targetLocalX = (coord.longitude - root.centerLon) * root.pixelsPerDegree + (mapContainer.width / 2)
        var targetLocalY = (root.centerLat - coord.latitude) * root.pixelsPerDegree + (mapContainer.height / 2)
        var targetX = (root.width / 2) - (targetLocalX * mapContainer.scale)
        var targetY = (root.height / 2) - (targetLocalY * mapContainer.scale)
        mapContainer.x = targetX
        mapContainer.y = targetY
    }

    function fitMapToScreen() {
        if (mapImage.paintedWidth <= 0) return;
        var s = Math.max(root.width / mapImage.paintedWidth, root.height / mapImage.paintedHeight);
        mapContainer.scale = s;
        mapContainer.x = (root.width - mapImage.paintedWidth * s) / 2;
        mapContainer.y = (root.height - mapImage.paintedHeight * s) / 2;
    }

    function showContextMenu(x, y, coord) {
        contextMenu.x = x;
        contextMenu.y = y
        contextMenu.targetCoordinate = coord;
        contextMenu.visible = true
    }

    function toggleRoutePlanner() { isRoutePlannerOpen = !isRoutePlannerOpen }
    function getDroneRotation() {
        var parts = droneBridge.distance.split(', ');
        if (parts.length > 1) return parseFloat(parts[1].replace("°", ""));
        return 0;
    }

    PositionSource { id: myPositionSource; active: true; updateInterval: 1000 }
    Plugin { id: mapPlugin; name: "osm" }
    Component.onCompleted: fitMapToScreen()
    onWidthChanged: if(!root.isOnlineMode) fitMapToScreen()
    onHeightChanged: if(!root.isOnlineMode) fitMapToScreen()

    Component {
        id: menuBtnComp
        Rectangle {
            width: 130; height: 35; color: "transparent"
            anchors.horizontalCenter: parent.horizontalCenter
            property string textStr: ""; property var clickAction: null; property bool showLine: true
            Text { text: parent.textStr; color: "white"; font.bold: true; anchors.centerIn: parent }
            MouseArea {
                anchors.fill: parent; hoverEnabled: true
                onEntered: parent.color = "#44FFFFFF"; onExited: parent.color = "transparent"
                onClicked: { if (parent.clickAction) parent.clickAction(); contextMenu.visible = false }
            }
            Rectangle { width: parent.width; height: 1; color: "#444"; anchors.bottom: parent.bottom; visible: parent.showLine }
        }
    }

    // =========================================================
    //               PART 1: 在线地图
    // =========================================================
    Map {
        id: onlineMap
        anchors.fill: parent
        visible: root.isOnlineMode
        plugin: mapPlugin
        center: QtPositioning.coordinate(root.centerLat, root.centerLon)
        zoomLevel: 14; gesture.enabled: true

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: {
                var coord = onlineMap.toCoordinate(Qt.point(mouse.x, mouse.y))
                root.showContextMenu(mouse.x, mouse.y, coord)
            }
            onPressed: contextMenu.visible = false
        }

        MapPolyline { line.width: 3; line.color: "#00FF00"; path: root.onlinePath }

        // --- 1. 在线航点 ---
        MapItemView {
            model: onlineRouteModel
            delegate: MapQuickItem {
                coordinate: QtPositioning.coordinate(model.lat, model.lon)
                anchorPoint.x: 15; anchorPoint.y: 15
                z: 2000

                sourceItem: Rectangle {
                    width: 30; height: 30; radius: 15
                    // 选中时变为红色，未选中为蓝色
                    color: (root.selectedIndex === index) ? "#FF4500" : "#007BFF"
                    border.color: "white"; border.width: 2
                    Text { anchors.centerIn: parent; text: indexLabel; color: "white"; font.bold: true; font.pixelSize: 14 }

                    MouseArea {
                        anchors.fill: parent; preventStealing: true
                        drag.target: parent; drag.axis: Drag.XAndYAxis
                        // 点击事件：选中该点
                        onClicked: root.selectPoint(index)
                        onPositionChanged: {
                            if (drag.active) {
                                var mapPos = onlineMap.mapFromItem(parent, mouse.x, mouse.y)
                                var newCoord = onlineMap.toCoordinate(mapPos)
                                if (newCoord.isValid) {
                                    root.updateWaypointCoordinate(index, newCoord.latitude, newCoord.longitude)
                                    // 拖拽时如果正好是当前选中点，更新输入框
                                    if (root.selectedIndex === index) {
                                        inputLat.text = newCoord.latitude.toFixed(6)
                                        inputLon.text = newCoord.longitude.toFixed(6)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // --- 2. 在线 Home 点 (40x40) ---
        MapQuickItem {
            visible: root.onlineHome !== null
            coordinate: root.onlineHome ? root.onlineHome : QtPositioning.coordinate(0,0)
            anchorPoint.x: 20; anchorPoint.y: 40; z: 2001
            sourceItem: Item {
                width: 40; height: 40
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        // 选中时颜色变化
                        ctx.fillStyle = (root.selectedIndex === -2) ? "#FF4500" : "#FFD700";
                        ctx.beginPath(); ctx.arc(20, 20, 18, 2.5, 6.9, false); ctx.lineTo(20, 40); ctx.fill(); ctx.stroke(); ctx.fillStyle="black"; ctx.font="bold 16px Arial"; ctx.textAlign="center";
                        ctx.fillText("H", 20, 26);
                    }
                    // 监听选中状态改变以重绘颜色
                    Connections { target: root; onSelectedIndexChanged: parent.requestPaint() }
                }
                MouseArea {
                    anchors.fill: parent; preventStealing: true
                    drag.target: parent; drag.axis: Drag.XAndYAxis
                    onClicked: root.selectPoint(-2)
                    onPositionChanged: {
                        if (drag.active) {
                            var mapPos = onlineMap.mapFromItem(parent, mouse.x, mouse.y)
                            var newCoord = onlineMap.toCoordinate(mapPos)
                            if (newCoord.isValid) {
                                root.setHomePoint(newCoord)
                                if (root.selectedIndex === -2) {
                                    inputLat.text = newCoord.latitude.toFixed(6)
                                    inputLon.text = newCoord.longitude.toFixed(6)
                                }
                            }
                        }
                    }
                }
            }
        }

        // 3. 飞机
        MapQuickItem {
            coordinate: QtPositioning.coordinate(droneBridge.latitude===0?root.centerLat:droneBridge.latitude, droneBridge.longitude===0?root.centerLon:droneBridge.longitude)
            z: 1000; anchorPoint.x: 30; anchorPoint.y: 30
            sourceItem: Item {
                width: 60; height: 60
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; transformOrigin: Item.Center; rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                    }
                }
            }
        }
    }

    // =========================================================
    //               PART 2: 离线地图
    // =========================================================
    Item {
        id: offlineGroup
        anchors.fill: parent
        visible: !root.isOnlineMode
        clip: true
        Rectangle { anchors.fill: parent; color: "black" }

        // 1. 底层交互 (地图平移/缩放)
        MouseArea {
            id: offlineController
            anchors.fill: parent
            z: 0
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            drag.target: mapContainer; drag.axis: Drag.XAndYAxis
            drag.maximumX: 0; drag.maximumY: 0
            drag.minimumX: root.width - (mapContainer.width * mapContainer.scale)
            drag.minimumY: root.height - (mapContainer.height * mapContainer.scale)

            onClicked: {
                if (mouse.button === Qt.RightButton) {
                    var relX = (mouse.x - mapContainer.x) / mapContainer.scale
                    var relY = (mouse.y - mapContainer.y) / mapContainer.scale
                    var calcLon = (relX - mapContainer.width/2) / pixelsPerDegree + centerLon
                    var calcLat = centerLat - (relY - mapContainer.height/2) / pixelsPerDegree
                    root.showContextMenu(mouse.x, mouse.y, QtPositioning.coordinate(calcLat, calcLon))
                } else {
                    contextMenu.visible = false
                    // 点击空白处取消选中（可选）
                    // root.selectedIndex = -1;
                }
            }
            onWheel: {
                var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85
                var minScale = Math.max(root.width / mapImage.paintedWidth, root.height / mapImage.paintedHeight)
                if(isNaN(minScale)) minScale = 0.1
                var newScale = Math.min(Math.max(mapContainer.scale * zoomFactor, minScale), 50.0)

                var centerX = root.width / 2; var centerY = root.height / 2
                var nextX = centerX - (centerX - mapContainer.x) * (newScale / mapContainer.scale)
                var nextY = centerY - (centerY - mapContainer.y) * (newScale / mapContainer.scale)

                var minX = root.width - mapContainer.width * newScale
                var minY = root.height - mapContainer.height * newScale
                if (nextX > 0) nextX = 0; if (nextY > 0) nextY = 0
                if (nextX < minX) nextX = minX; if (nextY < minY) nextY = minY

                mapContainer.scale = newScale; mapContainer.x = nextX; mapContainer.y = nextY
            }
            onDoubleClicked: root.fitMapToScreen()
        }

        // 2. 内容层 (地图 & 元素)
        Item {
            id: mapContainer
            width: mapImage.paintedWidth > 0 ? mapImage.paintedWidth : 1
            height: mapImage.paintedHeight > 0 ? mapImage.paintedHeight : 1
            transformOrigin: Item.TopLeft
            z: 1

            Image {
                id: mapImage
                source: "file:///D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png"
                fillMode: Image.PreserveAspectFit
                onStatusChanged: if (status === Image.Ready) root.fitMapToScreen()
            }

            Canvas {
                id: offlineRouteCanvas
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d"); ctx.reset();
                    if (root.offlinePath.length < 2) return;
                    ctx.beginPath(); ctx.strokeStyle = "#00FF00"; ctx.lineWidth = 3 / mapContainer.scale;
                    for (var i = 0; i < root.offlinePath.length; i++) {
                        var coord = root.offlinePath[i];
                        var px = (coord.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2);
                        var py = (centerLat - coord.latitude) * pixelsPerDegree + (mapContainer.height / 2);
                        if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                    }
                    ctx.stroke();
                }
            }

            // 2.3 离线航点 (反向缩放)
            Repeater {
                model: offlineRouteModel
                Item {
                    id: wpItem
                    width: 30; height: 30; z: 100
                    x: (model.lon - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 15
                    y: (centerLat - model.lat) * pixelsPerDegree + (mapContainer.height / 2) - 15
                    scale: 1 / mapContainer.scale

                    Rectangle {
                        anchors.fill: parent; radius: 15;
                        color: (root.selectedIndex === index) ? "#FF4500" : "#007BFF"
                        border.color: "white"; border.width: 2
                        Text { anchors.centerIn: parent; text: indexLabel; color: "white"; font.bold: true }

                        MouseArea {
                            anchors.fill: parent; preventStealing: true
                            onClicked: root.selectPoint(index)
                            onPositionChanged: {
                                var pointInMap = mapContainer.mapFromItem(wpItem, mouse.x, mouse.y)
                                var calcLon = (pointInMap.x - mapContainer.width/2) / pixelsPerDegree + centerLon
                                var calcLat = centerLat - (pointInMap.y - mapContainer.height/2) / pixelsPerDegree
                                root.updateWaypointCoordinate(index, calcLat, calcLon)
                                if (root.selectedIndex === index) {
                                    inputLat.text = calcLat.toFixed(6)
                                    inputLon.text = calcLon.toFixed(6)
                                }
                            }
                        }
                    }
                }
            }

            // 2.4 离线 Home 点
            Item {
                id: offlineHomeItem
                visible: root.offlineHome !== null
                width: 40; height: 40; z: 101
                scale: 1 / mapContainer.scale
                x: root.offlineHome ? ((root.offlineHome.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 20) : 0
                y: root.offlineHome ? ((centerLat - root.offlineHome.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 40) : 0

                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        ctx.fillStyle = (root.selectedIndex === -2) ? "#FF4500" : "#FFD700";
                        ctx.beginPath();
                        ctx.arc(20, 20, 18, Math.PI * 0.8, Math.PI * 2.2, false);
                        ctx.lineTo(20, 40); ctx.closePath(); ctx.fill();
                        ctx.strokeStyle = "black"; ctx.lineWidth = 2; ctx.stroke();
                        ctx.fillStyle="black"; ctx.font="bold 16px Arial"; ctx.textAlign="center";
                        ctx.fillText("H", 20, 26);
                    }
                    Connections { target: root; onSelectedIndexChanged: parent.requestPaint() }
                }
                MouseArea {
                    anchors.fill: parent; preventStealing: true
                    onClicked: root.selectPoint(-2)
                    onPositionChanged: {
                        var pointInMap = mapContainer.mapFromItem(offlineHomeItem, mouse.x, mouse.y)
                        var calcLon = (pointInMap.x - mapContainer.width/2) / pixelsPerDegree + centerLon
                        var calcLat = centerLat - (pointInMap.y - mapContainer.height/2) / pixelsPerDegree
                        var newCoord = QtPositioning.coordinate(calcLat, calcLon)
                        root.setHomePoint(newCoord)
                        if (root.selectedIndex === -2) {
                            inputLat.text = newCoord.latitude.toFixed(6)
                            inputLon.text = newCoord.longitude.toFixed(6)
                        }
                    }
                }
            }

            // 2.5 飞机
            Item {
                width: 60; height: 60; z: 50
                scale: 1 / mapContainer.scale
                x: (droneBridge.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 30
                y: (centerLat - droneBridge.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 30
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                    }
                }
            }
        }
    }

    // ==========================================
    //               右键菜单
    // ==========================================
    Rectangle {
        id: contextMenu
        visible: false; z: 9999; width: 140; height: 110; color: "#CC222222"; radius: 8; border.color: "#666"
        property var targetCoordinate: null
        Column {
            anchors.centerIn: parent; width: parent.width; spacing: 0
            Loader {
                sourceComponent: menuBtnComp
                onLoaded: {
                    item.textStr = "🚩 设置 Home 点"
                    item.clickAction = function() { root.setHomePoint(contextMenu.targetCoordinate) }
                }
            }
            Loader { sourceComponent: menuBtnComp;
                onLoaded: { item.textStr = "➕ 添加航点"; item.clickAction = function() { root.addWaypoint(contextMenu.targetCoordinate) } } }
            Loader { sourceComponent: menuBtnComp;
                onLoaded: { item.textStr = "↩️ 撤销航点"; item.clickAction = function() { root.deleteLastWaypoint(); item.showLine = false } } }
        }
    }

    // HUD & Indicators (No Change)
    Rectangle {
        id: headingIndicator; z: 1000; width: 140; height: 140
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 20
        color: "#CC111111"; radius: width / 2; border.color: "white"; border.width: 1
        Canvas {
            anchors.fill: parent; anchors.margins: 5; rotation: 0
            onPaint: {
                var ctx = getContext("2d"); ctx.reset(); ctx.strokeStyle = "white"; ctx.fillStyle = "white"; ctx.font = "10px Arial"; ctx.textAlign = "center";
                var cx = width/2; var cy = height/2; var r = width/2 - 5;
                for(var i=0; i<360; i+=10){
                    var a = (i-90)*Math.PI/180;
                    ctx.beginPath(); var len = (i%30===0)?12:6;
                    ctx.moveTo(cx+Math.cos(a)*(r-len), cy+Math.sin(a)*(r-len)); ctx.lineTo(cx+Math.cos(a)*r, cy+Math.sin(a)*r); ctx.stroke();
                    if(i%90===0) { var l = i===0?"N":i===90?"E":i===180?"S":"W"; ctx.fillText(l, cx+Math.cos(a)*(r-22), cy+Math.sin(a)*(r-22)+4); }
                }
            }
        }
        Item {
            anchors.centerIn: parent; width: 40; height: 40; rotation: root.getDroneRotation()
            Canvas {
                anchors.fill: parent
                onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle="#00FF00"; ctx.beginPath(); ctx.moveTo(20,5); ctx.lineTo(35,35); ctx.lineTo(20,28); ctx.lineTo(5,35); ctx.fill(); ctx.stroke(); }
                Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
            }
        }
        Rectangle { width: 2; height: 10; color: "red"; anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter }
    }

    Column {
        z: 999; anchors.left: headingIndicator.right; anchors.bottom: parent.bottom; anchors.margins: 20; spacing: 5
        Text { text: "飞行高度: " + droneBridge.altitude + "m"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "Home点: " + droneBridge.distance; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "水平速度: " + droneBridge.horizontalSpeed.toFixed(1) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "垂直速度: " + droneBridge.verticalSpeed.toFixed(1) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
    }

    Rectangle {
        id: modeSwitchBtn; z: 999; width: 140; height: 35
        anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 70; anchors.rightMargin: 20
        radius: 6; color: "white"; border.color: "#ccc"
        Text { anchors.centerIn: parent; text: root.isOnlineMode ? "在线模式" : "离线模式"; font.bold: true }
        MouseArea { anchors.fill: parent; onClicked: { root.isOnlineMode = !root.isOnlineMode; if (!root.isOnlineMode) root.fitMapToScreen(); root.updatePath() } }
    }

    Rectangle {
        id: expandBtn; z: 1999; visible: !root.isRoutePlannerOpen
        width: 30; height: 30; anchors.right: parent.right; anchors.top: modeSwitchBtn.bottom; anchors.topMargin: 10
        color: "#222"; radius: 4
        Text { text: "《"; color: "white"; font.bold: true; anchors.centerIn: parent }
        MouseArea { anchors.fill: parent; onClicked: { root.isRoutePlannerOpen = true; root.updateRefList() } }
    }

    // =========================================================
    //               PART 3: 右侧编辑器 (重构版)
    // =========================================================
    Rectangle {
        id: routePlannerPanel; z: 2000; width: 250
        anchors.top: modeSwitchBtn.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 50
        radius: 10; color: "#222"
        x: isRoutePlannerOpen ? parent.width - width - 10 : parent.width
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        Rectangle { width: 1; height: parent.height; anchors.left: parent.left; color: "#444" }
        Rectangle {
            width: 30; height: 30; anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 5; color: "transparent"
            Text { text: "》"; color: "white"; font.bold: true; anchors.centerIn: parent }
            MouseArea { anchors.fill: parent; onClicked: root.isRoutePlannerOpen = false }
        }

        // 面板内容区
        Column {
            anchors.fill: parent; anchors.topMargin: 45; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 15

            // 1. 动态标题
            Text {
                text: root.selectedIndex === -1 ? "未选中点" :
                      (root.selectedIndex === -2 ? "编辑 Home 点" : "编辑 航点 " + (root.selectedIndex + 1))
                color: "white"; font.pixelSize: 18; font.bold: true
            }
            Rectangle { height: 1; width: parent.width; color: "#555" }

            // 如果未选中任何点，显示提示
            Text {
                visible: root.selectedIndex === -1
                text: "请在地图上点击选择要编辑的点（Home点或航点）。"
                color: "#888"; wrapMode: Text.WordWrap; width: parent.width; font.pixelSize: 14
            }

            // --- 绝对坐标编辑区 ---
            Column {
                visible: root.selectedIndex !== -1
                width: parent.width; spacing: 10

                Text { text: "1. 绝对坐标修改"; color: "#4CAF50"; font.bold: true; font.pixelSize: 14 }

                Column {
                    width: parent.width; spacing: 5
                    Text { text: "纬度 (Lat):"; color: "#ccc"; font.pixelSize: 12 }
                    TextField {
                        id: inputLat; width: parent.width; height: 30
                        selectByMouse: true; color: "black"
                        background: Rectangle{ color:"#EEE"; radius:4 }
                    }
                }
                Column {
                    width: parent.width; spacing: 5
                    Text { text: "经度 (Lon):"; color: "#ccc"; font.pixelSize: 12 }
                    TextField {
                        id: inputLon; width: parent.width; height: 30
                        selectByMouse: true; color: "black"
                        background: Rectangle{ color:"#EEE"; radius:4 }
                    }
                }
                Button {
                    text: "直接更新坐标"; width: parent.width; height: 35
                    background: Rectangle { color: parent.down?"#004400":"#006400"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: {
                        var lat = parseFloat(inputLat.text);
                        var lon = parseFloat(inputLon.text);
                        if(!isNaN(lat)&&!isNaN(lon)) {
                            if (root.selectedIndex === -2) root.setHomePoint(QtPositioning.coordinate(lat,lon));
                            else if (root.selectedIndex >= 0) root.updateWaypointCoordinate(root.selectedIndex, lat, lon);
                        }
                    }
                }
            }

            Rectangle { visible: root.selectedIndex !== -1; height: 1; width: parent.width; color: "#555"; anchors.margins: 5 }

            // --- 相对定位编辑区 ---
            Column {
                visible: root.selectedIndex !== -1
                width: parent.width; spacing: 10

                Text { text: "2. 相对定位修改"; color: "#FF9800"; font.bold: true; font.pixelSize: 14 }

                // 基准点选择
                Column {
                    width: parent.width; spacing: 5
                    Text { text: "基准点 (Reference):"; color: "#ccc"; font.pixelSize: 12 }
                    ComboBox {
                        id: refPointCombo
                        width: parent.width; height: 30
                        textRole: "name"
                        model: refPointModel
                    }
                }

                // 方位角和距离
                Row {
                    width: parent.width; spacing: 10
                    Column {
                        width: (parent.width - 10) / 2; spacing: 5
                        Text { text: "方位角 (°):"; color: "#ccc"; font.pixelSize: 12 }
                        TextField {
                            id: inputAngle; width: parent.width; height: 30
                            placeholderText: "0~360"; selectByMouse: true; color: "black"
                            background: Rectangle{ color:"#EEE"; radius:4 }
                        }
                    }
                    Column {
                        width: (parent.width - 10) / 2; spacing: 5
                        Text { text: "距离 (m):"; color: "#ccc"; font.pixelSize: 12 }
                        TextField {
                            id: inputDist; width: parent.width; height: 30
                            placeholderText: "米"; selectByMouse: true; color: "black"
                            background: Rectangle{ color:"#EEE"; radius:4 }
                        }
                    }
                }

                Button {
                    text: "计算并移动"; width: parent.width; height: 35
                    background: Rectangle { color: parent.down?"#8B4500":"#FF8C00"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: {
                        if (refPointCombo.currentIndex < 0) return;
                        var dist = parseFloat(inputDist.text);
                        var angle = parseFloat(inputAngle.text);
                        var refIdx = refPointModel.get(refPointCombo.currentIndex).idx;

                        var refCoord = root.getCoordinateByIndex(refIdx);

                        if (!isNaN(dist) && !isNaN(angle) && refCoord && refCoord.isValid) {
                            // 核心计算：从基准点出发，沿 angle 方向移动 dist 距离
                            var newCoord = refCoord.atDistanceAndAzimuth(dist, angle);

                            // 更新到输入框
                            inputLat.text = newCoord.latitude.toFixed(6);
                            inputLon.text = newCoord.longitude.toFixed(6);

                            // 应用更新
                            if (root.selectedIndex === -2) root.setHomePoint(newCoord);
                            else if (root.selectedIndex >= 0) root.updateWaypointCoordinate(root.selectedIndex, newCoord.latitude, newCoord.longitude);
                        }
                    }
                }
            }
        }
    }
}
