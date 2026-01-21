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
    property bool isRouteSettingsOpen: false

    // =========================================================
    //           0. 核心坐标与显示状态
    // =========================================================

    // 模拟飞行时的实时数据缓存
    property double simHorizontalSpeed: 0.0
    property double simVerticalSpeed: 0.0

    // 飞机显示的坐标绑定
    property var currentDisplayPoint: QtPositioning.coordinate(
        isMissionRunning ? simLat : (droneBridge.latitude === 0 ? centerLat : droneBridge.latitude),
        isMissionRunning ? simLon : (droneBridge.longitude === 0 ? centerLon : droneBridge.longitude),
        isMissionRunning ? simAlt : droneBridge.altitude
    )

    // 获取旋转角度
    function getDroneRotation() {
        if (isMissionRunning) return simHeading;
        var parts = droneBridge.distance.split(', ');
        if (parts.length > 1) return parseFloat(parts[1].replace("°", ""));
        return 0;
    }

    // 获取 Home 点距离 (根据模式切换源)
    function getDisplayDistance() {
        if (isMissionRunning) {
            var home = getCurrentHome();
            if (!home) return "0.0m";
            return currentDisplayPoint.distanceTo(home).toFixed(1) + "m";
        } else {
            return droneBridge.distance;
        }
    }

    // =========================================================
    //           1. 状态管理与辅助函数
    // =========================================================
    property int selectedIndex: -1

    function getCoordinateByIndex(idx) {
        if (idx === -2) return getCurrentHome();
        if (idx >= 0) {
            var m = getCurrentModel();
            if (idx < m.count) {
                var item = m.get(idx);
                var alt = item.alt === undefined ? 0 : item.alt;
                return QtPositioning.coordinate(item.lat, item.lon, alt);
            }
        }
        return null;
    }

    function selectPoint(index) {
        if (isMissionRunning) return;
        selectedIndex = index;
        isRoutePlannerOpen = true;
        isRouteSettingsOpen = false;
        updateRefList();

        var coord = getCoordinateByIndex(index);
        if (coord) {
            inputLat.text = coord.latitude.toFixed(6);
            inputLon.text = coord.longitude.toFixed(6);
            inputAlt.text = isNaN(coord.altitude) ? "0.0" : coord.altitude.toFixed(1);
        }
    }

    ListModel { id: refPointModel }
    function updateRefList() {
        refPointModel.clear();
        var home = getCurrentHome();
        if (selectedIndex !== -2 && home) {
            refPointModel.append({ "name": "Home 点", "idx": -2 });
        }
        var model = getCurrentModel();
        for (var i = 0; i < model.count; i++) {
            if (i !== selectedIndex) {
                refPointModel.append({ "name": "航点 " + (i + 1), "idx": i });
            }
        }
        if (refPointModel.count > 0) refPointCombo.currentIndex = 0;
    }

    // =========================================================
    //           2. 任务执行模拟逻辑 (最终完善版)
    // =========================================================
    property bool isMissionRunning: false
    property double simLat: 0
    property double simLon: 0
    property double simAlt: 0
    property double simHeading: 0

    property int currentWpIndex: -1
    property int waitCounter: 0
    property var missionWaypoints: []

    // 状态标记
    property bool isRTHMode: false
    property bool isPaused: false

    Timer {
        id: missionTimer
        interval: 30; repeat: true; running: false
        onTriggered: processMissionStep()
    }

    // --- 开始 / 继续 任务 ---
    function startMission() {
        var home = getCurrentHome();
        if (!home) {
            // 防空保护：无Home点则以屏幕中心为Home
            var defaultHome = QtPositioning.coordinate(centerLat, centerLon, 0);
            setHomePoint(defaultHome);
            home = getCurrentHome();
        }

        // 无论开始还是继续，都更新航点列表防止参数变动
        missionWaypoints = [];
        var model = getCurrentModel();
        for(var i=0; i<model.count; i++){
            var item = model.get(i);
            var ptAlt = (item.alt !== undefined && item.alt !== 0) ? item.alt : parseFloat(settingRouteAlt.text);
            missionWaypoints.push({ lat: item.lat, lon: item.lon, alt: ptAlt });
        }

        if (isPaused) {
            // 【情况 A：暂停后继续】
            console.log("Resuming mission to next waypoint...");

            // 1. 从当前实际位置继续 (支持暂停后手动飞了一段再继续)
            var curr = root.currentDisplayPoint;
            simLat = curr.latitude;
            simLon = curr.longitude;
            simAlt = curr.altitude;
            simHeading = root.getDroneRotation();

            // 2. 关键：不重置 currentWpIndex，继续飞向暂停前的目标
            isPaused = false;

        } else {
            // 【情况 B：全新开始】
            console.log("Starting fresh mission from Home...");

            // 1. 强制回到 Home 点 (满足要求：从H点出发)
            simLat = home.latitude;
            simLon = home.longitude;
            simAlt = 0; // 地面起飞
            simHeading = 0;

            // 2. 重置索引到起飞阶段
            currentWpIndex = -1;
            waitCounter = 0;
        }

        // 公共初始化
        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;
        isRTHMode = false;

        isMissionRunning = true;
        missionTimer.start();
    }

    // --- 暂停任务 ---
    function pauseMission() {
        if (!isMissionRunning) return;

        missionTimer.stop();
        isMissionRunning = false;
        isRTHMode = false;

        // 标记为暂停状态，以便下次点击执行时判定为"继续"
        isPaused = true;

        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;

        // 同步坐标给后端，确保切换到手动控制时位置不跳变
        droneBridge.setSimPosition(simLat, simLon, simAlt);
    }

    // --- 停止任务 (完全复位) ---
    function stopMission() {
        isMissionRunning = false;
        isRTHMode = false;
        // 停止意味着放弃当前进度，清除暂停标记
        isPaused = false;

        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;
        missionTimer.stop();
        droneBridge.setSimPosition(simLat, simLon, simAlt);
    }

    // --- 一键返航 ---
    function triggerRTH() {
        var home = getCurrentHome();
        if (!home) return;

        // 获取当前位置作为起点
        var curr = root.currentDisplayPoint;
        simLat = curr.latitude;
        simLon = curr.longitude;
        simAlt = curr.altitude;

        // 覆盖一切状态进入返航
        missionWaypoints = []; // 清空航点，利用越界逻辑触发返航
        currentWpIndex = 0;
        checkAutoReturn.checked = true;

        isRTHMode = true;
        isPaused = false; // 返航不是暂停
        isMissionRunning = true;

        waitCounter = 0;
        missionTimer.start();
    }

    // ---------------------- 模拟核心循环 ----------------------
    function processMissionStep() {
        var hSpeed = parseFloat(settingHSpeed.text);
        var vSpeed = parseFloat(settingVSpeed.text);
        var routeAlt = parseFloat(settingRouteAlt.text);
        var returnAlt = parseFloat(settingReturnAlt.text);
        var hoverTime = parseFloat(settingHover.text) * 1000;
        var autoReturn = checkAutoReturn.checked;

        var dt = missionTimer.interval / 1000.0;

        // --- 阶段 1: 起飞 ---
        if (currentWpIndex === -1) {
            simHorizontalSpeed = 0;
            simVerticalSpeed = vSpeed;

            if (simAlt < routeAlt) {
                simAlt += vSpeed * dt;
                if (simAlt >= routeAlt) simAlt = routeAlt;
            } else {
                currentWpIndex = 0;
            }
            return;
        }

        // --- 阶段 2: 巡航 ---
        if (currentWpIndex >= 0 && currentWpIndex < missionWaypoints.length) {
            var target = missionWaypoints[currentWpIndex];
            var currentPos = QtPositioning.coordinate(simLat, simLon);
            var targetPos = QtPositioning.coordinate(target.lat, target.lon);

            var dist = currentPos.distanceTo(targetPos);
            var azi = currentPos.azimuthTo(targetPos);
            simHeading = azi;

            if (dist > hSpeed * dt) {
                simHorizontalSpeed = hSpeed;
                var newPos = currentPos.atDistanceAndAzimuth(hSpeed * dt, azi);
                simLat = newPos.latitude;
                simLon = newPos.longitude;

                if (Math.abs(simAlt - target.alt) > 0.1) {
                    var dir = target.alt > simAlt ? 1 : -1;
                    simVerticalSpeed = dir * vSpeed;
                    simAlt += dir * vSpeed * dt;
                } else {
                    simVerticalSpeed = 0;
                }
            } else {
                // 到达航点
                simLat = target.lat;
                simLon = target.lon;
                simAlt = target.alt;
                simHorizontalSpeed = 0;
                simVerticalSpeed = 0;

                waitCounter += missionTimer.interval;
                if (waitCounter >= hoverTime) {
                    waitCounter = 0;
                    currentWpIndex++;
                }
            }
            return;
        }

        // --- 阶段 3: 任务结束/返航 (RTH 模式直接进这里) ---
        if (currentWpIndex >= missionWaypoints.length) {
            if (autoReturn) {
                // 3.1 爬升至返航高度
                if (simAlt < returnAlt) {
                    simHorizontalSpeed = 0;
                    simVerticalSpeed = vSpeed;
                    simAlt += vSpeed * dt;
                    if (simAlt > returnAlt) simAlt = returnAlt;
                }
                // 3.2 飞回 Home
                else {
                    var home = getCurrentHome();
                    var curr = QtPositioning.coordinate(simLat, simLon);
                    var distH = curr.distanceTo(home);
                    if (distH > 1.0) {
                        var aziH = curr.azimuthTo(home);
                        simHeading = aziH;
                    }

                    if (distH > hSpeed * dt) {
                        simHorizontalSpeed = hSpeed;
                        simVerticalSpeed = 0;
                        var nextH = curr.atDistanceAndAzimuth(hSpeed * dt, simHeading);
                        simLat = nextH.latitude;
                        simLon = nextH.longitude;
                    } else {
                        // 3.3 降落
                        simLat = home.latitude;
                        simLon = home.longitude;
                        simHorizontalSpeed = 0;
                        simVerticalSpeed = -vSpeed;

                        simAlt -= vSpeed * dt;
                        if (simAlt <= 0) {
                            simAlt = 0;
                            stopMission();
                        }
                    }
                }
            } else {
                // 原地降落
                simHorizontalSpeed = 0;
                simVerticalSpeed = -vSpeed;
                simAlt -= vSpeed * dt;
                if (simAlt <= 0) {
                    simAlt = 0;
                    stopMission();
                }
            }
        }
    }

    // =========================================================
    //           3. 数据模型
    // =========================================================
    property var onlineHome: null
    property var onlinePath: []
    ListModel { id: onlineRouteModel }

    property var offlineHome: null
    property var offlinePath: []
    ListModel { id: offlineRouteModel }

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
        if (isOnlineMode) root.onlinePath = path
        else {
            root.offlinePath = path
            offlineRouteCanvas.requestPaint()
        }
    }

    function reindexWaypoints() {
        var model = getCurrentModel();
        for (var i = 0; i < model.count; i++) {
            model.setProperty(i, "indexLabel", String(i + 1));
        }
    }

    function deleteSelectedPoint() {
        if (selectedIndex >= 0) {
            var model = getCurrentModel();
            if (selectedIndex < model.count) {
                model.remove(selectedIndex);
                reindexWaypoints();
                updatePath();
                selectedIndex = -1;
                updateRefList();
            }
        }
    }

    function addWaypoint(coord) {
        var model = getCurrentModel()
        var index = model.count + 1
        model.append({
            "lat": coord.latitude,
            "lon": coord.longitude,
            "alt": 30.0,
            "indexLabel": String(index)
        })
        updatePath()
    }

    function updateWaypointCoordinate(index, lat, lon) {
        var model = getCurrentModel()
        if (index >= 0 && index < model.count) {
            model.setProperty(index, "lat", lat)
            model.setProperty(index, "lon", lon)
            updatePath()
        }
    }

    function updatePointData(index, lat, lon, alt) {
        if (index === -2) {
            var newHome = QtPositioning.coordinate(lat, lon, alt);
            setHomePoint(newHome);
        } else if (index >= 0) {
            var model = getCurrentModel();
            if (index < model.count) {
                model.setProperty(index, "lat", lat);
                model.setProperty(index, "lon", lon);
                model.setProperty(index, "alt", alt);
                updatePath();
            }
        }
    }

    function deleteLastWaypoint() {
        var model = getCurrentModel()
        if (model.count > 0) {
            if (selectedIndex === model.count - 1) selectedIndex = -1;
            model.remove(model.count - 1)
            updatePath()
        }
    }

    function setHomePoint(coord) {
        if (isNaN(coord.altitude)) coord.altitude = 0;
        if (isOnlineMode) root.onlineHome = coord
        else root.offlineHome = coord
        updatePath()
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
        contextMenu.x = x; contextMenu.y = y
        contextMenu.targetCoordinate = coord; contextMenu.visible = true
    }

    function toggleRoutePlanner() {
        isRoutePlannerOpen = !isRoutePlannerOpen;
        if(isRoutePlannerOpen) isRouteSettingsOpen = false;
    }
    function toggleRouteSettings() {
        isRouteSettingsOpen = !isRouteSettingsOpen;
        if(isRouteSettingsOpen) isRoutePlannerOpen = false;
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
    //               PART 4: 地图显示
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

        MapItemView {
            model: onlineRouteModel
            delegate: MapQuickItem {
                coordinate: QtPositioning.coordinate(model.lat, model.lon)
                anchorPoint.x: 15; anchorPoint.y: 15; z: 2000
                sourceItem: Rectangle {
                    width: 30; height: 30; radius: 15
                    color: (root.selectedIndex === index) ? "#FF4500" : "#007BFF"
                    border.color: "white"; border.width: 2
                    Text { anchors.centerIn: parent; text: indexLabel; color: "white"; font.bold: true; font.pixelSize: 14 }
                    Text {
                        anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                        text: model.alt + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10
                        visible: root.selectedIndex === index
                    }
                    MouseArea {
                        anchors.fill: parent; preventStealing: true
                        drag.target: parent; drag.axis: Drag.XAndYAxis
                        onClicked: root.selectPoint(index)
                        onPositionChanged: {
                            if (drag.active) {
                                var mapPos = onlineMap.mapFromItem(parent, mouse.x, mouse.y)
                                var newCoord = onlineMap.toCoordinate(mapPos)
                                if (newCoord.isValid) {
                                    root.updateWaypointCoordinate(index, newCoord.latitude, newCoord.longitude)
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

        MapQuickItem {
            visible: root.onlineHome !== null
            coordinate: root.onlineHome ? root.onlineHome : QtPositioning.coordinate(0,0)
            anchorPoint.x: 20; anchorPoint.y: 40; z: 2001
            sourceItem: Item {
                width: 40; height: 40
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        ctx.fillStyle = (root.selectedIndex === -2) ? "#FF4500" : "#FFD700";
                        ctx.beginPath(); ctx.arc(20, 20, 18, 2.5, 6.9, false); ctx.lineTo(20, 40); ctx.fill(); ctx.stroke(); ctx.fillStyle="black"; ctx.font="bold 16px Arial"; ctx.textAlign="center";
                        ctx.fillText("H", 20, 26);
                    }
                    Connections { target: root; onSelectedIndexChanged: parent.requestPaint() }
                }
                Text {
                    anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    text: (root.onlineHome ? root.onlineHome.altitude.toFixed(0) : "0") + "m";
                    color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10
                    visible: root.selectedIndex === -2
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
                                newCoord.altitude = root.onlineHome.altitude;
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

        MapQuickItem {
            coordinate: root.currentDisplayPoint
            z: 1000; anchorPoint.x: 30; anchorPoint.y: 30
            sourceItem: Item {
                width: 60; height: 60
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; transformOrigin: Item.Center; rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                        Connections { target: missionTimer; onTriggered: parent.requestPaint() }
                    }
                }
            }
        }
    }

    Item {
        id: offlineGroup
        anchors.fill: parent; visible: !root.isOnlineMode; clip: true
        Rectangle { anchors.fill: parent; color: "black" }

        MouseArea {
            id: offlineController
            anchors.fill: parent; z: 0; acceptedButtons: Qt.LeftButton | Qt.RightButton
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

        Item {
            id: mapContainer
            width: mapImage.paintedWidth > 0 ? mapImage.paintedWidth : 1
            height: mapImage.paintedHeight > 0 ? mapImage.paintedHeight : 1
            transformOrigin: Item.TopLeft; z: 1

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
                        Text {
                            anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                            text: model.alt + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10
                            visible: root.selectedIndex === index
                        }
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
                Text {
                    anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter
                    text: (root.offlineHome ? root.offlineHome.altitude.toFixed(0) : "0") + "m";
                    color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10
                    visible: root.selectedIndex === -2
                }
                MouseArea {
                    anchors.fill: parent; preventStealing: true
                    onClicked: root.selectPoint(-2)
                    onPositionChanged: {
                        var pointInMap = mapContainer.mapFromItem(offlineHomeItem, mouse.x, mouse.y)
                        var calcLon = (pointInMap.x - mapContainer.width/2) / pixelsPerDegree + centerLon
                        var calcLat = centerLat - (pointInMap.y - mapContainer.height/2) / pixelsPerDegree
                        var newCoord = QtPositioning.coordinate(calcLat, calcLon, root.offlineHome.altitude)
                        root.setHomePoint(newCoord)
                        if (root.selectedIndex === -2) {
                            inputLat.text = newCoord.latitude.toFixed(6)
                            inputLon.text = newCoord.longitude.toFixed(6)
                        }
                    }
                }
            }

            Item {
                width: 60; height: 60; z: 50
                scale: 1 / mapContainer.scale
                x: (root.currentDisplayPoint.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 30
                y: (centerLat - root.currentDisplayPoint.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 30
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; rotation: root.getDroneRotation()
                    Canvas {
                        anchors.fill: parent
                        onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); }
                        Connections { target: droneBridge; onDataChanged: parent.requestPaint() }
                        Connections { target: missionTimer; onTriggered: parent.requestPaint() }
                    }
                }
            }
        }
    }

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

    // HUD & Indicators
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
                Connections { target: missionTimer; onTriggered: parent.requestPaint() }
            }
        }
        Rectangle { width: 2; height: 10; color: "red"; anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter }
    }

    Column {
        z: 999; anchors.left: headingIndicator.right; anchors.bottom: parent.bottom; anchors.margins: 20; spacing: 5
        Text {
            text: "飞行高度: " + root.currentDisplayPoint.altitude.toFixed(1) + "m";
            color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "Home点距离: " + root.getDisplayDistance();
            color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "水平速度: " + (isMissionRunning ? root.simHorizontalSpeed.toFixed(1) : droneBridge.horizontalSpeed.toFixed(1)) + "m/s";
            color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black"
        }
        Text {
            text: "垂直速度: " + (isMissionRunning ? root.simVerticalSpeed.toFixed(1) : droneBridge.verticalSpeed.toFixed(1)) + "m/s";
            color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black"
        }
        Text {
            visible: isMissionRunning
            text: isRTHMode ? "🚀 返航中..." : "⚡ 任务执行中: WP " + (currentWpIndex + 1);
            color: "#00FF00"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black"
        }
    }

    Rectangle {
        id: modeSwitchBtn; z: 999; width: 140; height: 35
        anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 70; anchors.rightMargin: 20
        radius: 6; color: "white"; border.color: "#ccc"
        Text { anchors.centerIn: parent; text: root.isOnlineMode ? "在线模式" : "离线模式"; font.bold: true }
        MouseArea { anchors.fill: parent; onClicked: { root.isOnlineMode = !root.isOnlineMode; if (!root.isOnlineMode) root.fitMapToScreen(); root.updatePath() } }
    }

    // =========================================================
    //               PART 5: 面板 UI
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

        Column {
            anchors.fill: parent; anchors.topMargin: 45; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 15

            Text {
                text: root.selectedIndex === -1 ? "未选中点" :
                      (root.selectedIndex === -2 ? "编辑 Home 点" : "编辑 航点 " + (root.selectedIndex + 1))
                color: "white"; font.pixelSize: 18; font.bold: true
            }
            Rectangle { height: 1; width: parent.width; color: "#555" }

            Text {
                visible: root.selectedIndex === -1
                text: "请在地图上点击选择要编辑的点。"
                color: "#888"; wrapMode: Text.WordWrap; width: parent.width; font.pixelSize: 14
            }

            Column {
                visible: root.selectedIndex !== -1
                width: parent.width; spacing: 10

                Text { text: "1. 绝对坐标修改"; color: "#4CAF50"; font.bold: true; font.pixelSize: 14 }

                Column {
                    width: parent.width; spacing: 5
                    Text { text: "纬度 (Lat):"; color: "#ccc"; font.pixelSize: 12 }
                    TextField { id: inputLat; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } }
                }
                Column {
                    width: parent.width; spacing: 5
                    Text { text: "经度 (Lon):"; color: "#ccc"; font.pixelSize: 12 }
                    TextField { id: inputLon; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } }
                }
                Column {
                    width: parent.width; spacing: 5
                    Text { text: "高度 (Alt) 米:"; color: "#ccc"; font.pixelSize: 12 }
                    TextField { id: inputAlt; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } }
                }
                Button {
                    text: "直接更新坐标"; width: parent.width; height: 35
                    background: Rectangle { color: parent.down?"#004400":"#006400"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: {
                        var lat = parseFloat(inputLat.text);
                        var lon = parseFloat(inputLon.text);
                        var alt = parseFloat(inputAlt.text);
                        if(!isNaN(lat) && !isNaN(lon) && !isNaN(alt)) {
                            root.updatePointData(root.selectedIndex, lat, lon, alt);
                        }
                    }
                }
            }
            Rectangle { visible: root.selectedIndex !== -1; height: 1; width: parent.width; color: "#555"; anchors.margins: 5 }

            // 相对定位区域
            Column {
                visible: root.selectedIndex !== -1
                width: parent.width; spacing: 10
                Text { text: "2. 相对定位修改 (2D)"; color: "#FF9800"; font.bold: true; font.pixelSize: 14 }

                Column {
                    width: parent.width; spacing: 5
                    Text { text: "基准点 (Reference):"; color: "#ccc"; font.pixelSize: 12 }
                    ComboBox { id: refPointCombo; width: parent.width; height: 30; textRole: "name"; model: refPointModel }
                }
                Row {
                    width: parent.width; spacing: 10
                    Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "方位角 (°):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: inputAngle; width: parent.width; height: 30; placeholderText: "0~360"; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
                    Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "距离 (m):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: inputDist; width: parent.width; height: 30; placeholderText: "米"; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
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
                            var newCoord = refCoord.atDistanceAndAzimuth(dist, angle);
                            inputLat.text = newCoord.latitude.toFixed(6);
                            inputLon.text = newCoord.longitude.toFixed(6);
                            var currentAlt = parseFloat(inputAlt.text); if(isNaN(currentAlt)) currentAlt = 30;
                            root.updatePointData(root.selectedIndex, newCoord.latitude, newCoord.longitude, currentAlt);
                        }
                    }
                }
            }

            Rectangle { visible: root.selectedIndex >= 0; height: 1; width: parent.width; color: "#555"; anchors.margins: 5 }
            Button {
                visible: root.selectedIndex >= 0
                text: "🗑️ 删除此点 (Delete)"; width: parent.width; height: 40
                background: Rectangle { color: parent.down?"#8B0000":"#CC0000"; radius: 4 }
                contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: root.deleteSelectedPoint()
            }
        }
    }

    Rectangle {
        id: routeSettingsPanel; z: 2001; width: 250
        anchors.top: modeSwitchBtn.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 50
        radius: 10; color: "#222"
        x: isRouteSettingsOpen ? parent.width - width - 10 : parent.width
        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        Rectangle { width: 1; height: parent.height; anchors.left: parent.left; color: "#444" }
        Rectangle {
            width: 30; height: 30; anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 5; color: "transparent"
            Text { text: "》"; color: "white"; font.bold: true; anchors.centerIn: parent }
            MouseArea { anchors.fill: parent; onClicked: root.isRouteSettingsOpen = false }
        }

        Column {
            anchors.fill: parent; anchors.topMargin: 45; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 15

            Text { text: "🚀 航线参数设置"; color: "white"; font.pixelSize: 18; font.bold: true }
            Rectangle { height: 1; width: parent.width; color: "#555" }

            Row {
                width: parent.width; spacing: 10
                Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "水平速度 (m/s):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingHSpeed; text: "10.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
                Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "垂直速度 (m/s):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingVSpeed; text: "3.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            }
            Column { width: parent.width; spacing: 5; Text { text: "航线高度 (Takeoff Alt) 米:"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingRouteAlt; text: "50.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            Column { width: parent.width; spacing: 5; Text { text: "返航高度 (Return Alt) 米:"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingReturnAlt; text: "60.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            Column { width: parent.width; spacing: 5; Text { text: "航点悬停时间 (秒):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingHover; text: "2.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }

            Row {
                width: parent.width; spacing: 10
                CheckBox { id: checkAutoReturn; checked: true; text: "" }
                Text { text: "任务完成后自动返航"; color: "white"; anchors.verticalCenter: parent.verticalCenter }
            }

            Rectangle { height: 1; width: parent.width; color: "#555"; anchors.margins: 10 }

            // 1. 执行 / 继续 / 停止
            Button {
                visible: !isRTHMode
                // 文字逻辑更新：如果是暂停状态，显示"继续"
                text: isMissionRunning ? "⏹ 停止任务 (Reset)" : (isPaused ? "▶️ 继续任务 (Resume)" : "▶️ 开始任务 (Start)")

                width: parent.width; height: 40
                background: Rectangle {
                    color: isMissionRunning ? "#8B0000" : "#006400"
                    radius: 4; border.color: "white"; border.width: 1
                }
                contentItem: Text {
                    text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
                onClicked: {
                    if (isMissionRunning) stopMission();
                    else startMission();
                }
            }

            // 2. 暂停 (仅在运行中且非返航时显示)
            Button {
                visible: isMissionRunning && !isRTHMode
                text: "⏸ 暂停任务 (手动控制)";
                width: parent.width; height: 40
                background: Rectangle {
                    color: "#CC9900";
                    radius: 4; border.color: "white"; border.width: 1
                }
                contentItem: Text {
                    text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
                onClicked: root.pauseMission()
            }

            // 3. 一键返航 (始终显示，高优先级)
            Button {
                text: isRTHMode ? "🚀 正在返航中..." : "🏠 一键返航 (RTH)";
                width: parent.width; height: 40
                enabled: !isRTHMode // 返航中不可点击
                background: Rectangle {
                    color: isRTHMode ? "#00008B" : "#0044CC"
                    radius: 4; border.color: "white"; border.width: 1
                }
                contentItem: Text {
                    text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
                onClicked: root.triggerRTH()
            }

            Text {
                text: isRTHMode ? "飞向 Home 点降落..." : (isMissionRunning ? "任务执行中..." : "点击执行开始模拟飞行");
                color: "#888"; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12
            }
        }
    }
}
