import QtQuick 2.12
import QtQuick.Window 2.12
import QtQuick.Controls 2.12
import QtLocation 5.12
import QtPositioning 5.12
import Qt.labs.settings 1.0

Rectangle {
    id: root
    color: "#050505"
    clip: true

    property bool isOnlineMode: false
    property double centerLat: 25.04
    property double centerLon: 102.73
    property double pixelsPerDegree: 200000.0

    // 面板状态控制
    property bool isRoutePlannerOpen: false
    property bool isRouteSettingsOpen: false

    // =========================================================
    //           C++ 调用的接口函数 (核心修复点)
    // =========================================================

    // 1. 切换航线规划面板
    function toggleRoutePlanner() {
        isRoutePlannerOpen = !isRoutePlannerOpen;
        if(isRoutePlannerOpen) {
            closeOtherPanels("planner");
        }
    }

    // 2. 切换航线设置面板
    function toggleRouteSettings() {
        isRouteSettingsOpen = !isRouteSettingsOpen;
        if(isRouteSettingsOpen) {
            closeOtherPanels("settings");
        }
    }

    // 3. 打开航线管理窗口
    function openRouteManager() {
        closeOtherPanels("manager");
        routeManagerDialog.visible = true;
        // 刷新列表
        routeManagerList.model = getUserRoutes();
    }

    // 辅助函数：互斥关闭其他面板
    function closeOtherPanels(current) {
        if (current !== "planner") isRoutePlannerOpen = false;
        if (current !== "settings") isRouteSettingsOpen = false;

        saveDialog.visible = false;
        overwriteDialog.visible = false;
        routeManagerDialog.visible = false;
    }

    // =========================================================
    //           0. 核心坐标与显示状态
    // =========================================================
    property double simHorizontalSpeed: 0.0
    property double simVerticalSpeed: 0.0

    // 飞机显示的坐标绑定
    property var currentDisplayPoint: QtPositioning.coordinate(
        isMissionRunning ? simLat : (droneBridge.latitude === 0 ? centerLat : droneBridge.latitude),
        isMissionRunning ? simLon : (droneBridge.longitude === 0 ? centerLon : droneBridge.longitude),
        isMissionRunning ? simAlt : droneBridge.altitude
    )

    function getDroneRotation() {
        if (isMissionRunning) return simHeading;
        var parts = droneBridge.distance.split(', ');
        if (parts.length > 1) return parseFloat(parts[1].replace("°", ""));
        return 0;
    }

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
    //           1. 航线存储系统 (多用户 + 覆盖保存)
    // =========================================================
    Settings {
        id: routeSettings
        property string savedRoutesJson: "[]"
    }

    // 记录当前加载的航线索引 (-1 表示新建)
    property int currentLoadedIndex: -1

    function getUserRoutes() {
        try {
            var allRoutes = JSON.parse(routeSettings.savedRoutesJson);
            var currentUser = droneBridge.currentUsername;
            var myRoutes = [];
            for (var i = 0; i < allRoutes.length; i++) {
                if (!allRoutes[i].username || allRoutes[i].username === currentUser) {
                    allRoutes[i].globalIndex = i; // 记录全局索引以便删除/覆盖
                    myRoutes.push(allRoutes[i]);
                }
            }
            return myRoutes;
        } catch (e) {
            return [];
        }
    }

    function buildCurrentRouteData(name) {
        var home = getCurrentHome();
        var model = getCurrentModel();
        var routeData = {
            "username": droneBridge.currentUsername,
            "name": name,
            "timestamp": new Date().toLocaleString(),
            "home": home ? {"lat": home.latitude, "lon": home.longitude, "alt": home.altitude} : null,
            "waypoints": []
        };
        for (var i = 0; i < model.count; i++) {
            var item = model.get(i);
            routeData.waypoints.push({ "lat": item.lat, "lon": item.lon, "alt": item.alt });
        }
        return routeData;
    }

    function saveNewRoute(name) {
        if (name.trim() === "") return;
        var routeData = buildCurrentRouteData(name);
        var allRoutes = [];
        try { allRoutes = JSON.parse(routeSettings.savedRoutesJson); } catch(e){}

        allRoutes.push(routeData);
        routeSettings.savedRoutesJson = JSON.stringify(allRoutes);
        currentLoadedIndex = allRoutes.length - 1; // 更新索引

        if (routeManagerDialog.visible) routeManagerList.model = getUserRoutes();
    }

    function overwriteRoute() {
        if (currentLoadedIndex === -1) return;
        var allRoutes = [];
        try { allRoutes = JSON.parse(routeSettings.savedRoutesJson); } catch(e){}

        if (currentLoadedIndex >= 0 && currentLoadedIndex < allRoutes.length) {
            var originalName = allRoutes[currentLoadedIndex].name;
            var newData = buildCurrentRouteData(originalName);
            allRoutes[currentLoadedIndex] = newData;
            routeSettings.savedRoutesJson = JSON.stringify(allRoutes);
            if (routeManagerDialog.visible) routeManagerList.model = getUserRoutes();
        }
    }

    function loadRouteAtIndex(listIndex) {
        var myRoutes = getUserRoutes();
        if (listIndex < 0 || listIndex >= myRoutes.length) return;

        var data = myRoutes[listIndex];
        currentLoadedIndex = data.globalIndex; // 记录全局索引

        var model = getCurrentModel();
        model.clear();

        if (data.home) {
            var h = QtPositioning.coordinate(data.home.lat, data.home.lon, data.home.alt);
            setHomePoint(h);
        } else {
            if (isOnlineMode) root.onlineHome = null;
            else root.offlineHome = null;
        }

        for (var i = 0; i < data.waypoints.length; i++) {
            var wp = data.waypoints[i];
            model.append({ "lat": wp.lat, "lon": wp.lon, "alt": wp.alt, "indexLabel": String(i + 1) });
        }
        updatePath();
    }

    function deleteRouteAtIndex(listIndex) {
        var myRoutes = getUserRoutes();
        if (listIndex < 0 || listIndex >= myRoutes.length) return;

        var globalIdx = myRoutes[listIndex].globalIndex;
        var allRoutes = [];
        try { allRoutes = JSON.parse(routeSettings.savedRoutesJson); } catch(e){}

        allRoutes.splice(globalIdx, 1);
        routeSettings.savedRoutesJson = JSON.stringify(allRoutes);

        if (currentLoadedIndex === globalIdx) currentLoadedIndex = -1;
        routeManagerList.model = getUserRoutes();
    }

    // =========================================================
    //           2. 基础逻辑与辅助函数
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
        // 选中点时打开规划面板
        isRoutePlannerOpen = true;
        closeOtherPanels("planner");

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
    //           3. 任务执行模拟逻辑
    // =========================================================
    property bool isMissionRunning: false
    property double simLat: 0
    property double simLon: 0
    property double simAlt: 0
    property double simHeading: 0

    property int currentWpIndex: -1
    property int waitCounter: 0
    property var missionWaypoints: []
    property bool isRTHMode: false
    property bool isPaused: false

    Timer {
        id: missionTimer
        interval: 30; repeat: true; running: false
        onTriggered: processMissionStep()
    }

    function startMission() {
        var home = getCurrentHome();
        if (!home) {
            var defaultHome = QtPositioning.coordinate(centerLat, centerLon, 0);
            setHomePoint(defaultHome);
            home = getCurrentHome();
        }

        missionWaypoints = [];
        var model = getCurrentModel();
        for(var i=0; i<model.count; i++){
            var item = model.get(i);
            var ptAlt = (item.alt !== undefined && item.alt !== 0) ? item.alt : parseFloat(settingRouteAlt.text);
            missionWaypoints.push({ lat: item.lat, lon: item.lon, alt: ptAlt });
        }

        if (isPaused) {
            var curr = root.currentDisplayPoint;
            simLat = curr.latitude;
            simLon = curr.longitude;
            simAlt = curr.altitude;
            simHeading = root.getDroneRotation();
            isPaused = false;
        } else {
            simLat = home.latitude;
            simLon = home.longitude;
            simAlt = 0;
            simHeading = 0;
            currentWpIndex = -1;
            waitCounter = 0;
        }

        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;
        isRTHMode = false;
        isMissionRunning = true;
        missionTimer.start();
    }

    function pauseMission() {
        if (!isMissionRunning) return;
        missionTimer.stop();
        isMissionRunning = false;
        isRTHMode = false;
        isPaused = true;
        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;
        droneBridge.setSimPosition(simLat, simLon, simAlt);
    }

    function stopMission() {
        isMissionRunning = false;
        isRTHMode = false;
        isPaused = false;
        simHorizontalSpeed = 0;
        simVerticalSpeed = 0;
        missionTimer.stop();
        droneBridge.setSimPosition(simLat, simLon, simAlt);
    }

    function triggerRTH() {
        var home = getCurrentHome();
        if (!home) return;
        var curr = root.currentDisplayPoint;
        simLat = curr.latitude;
        simLon = curr.longitude;
        simAlt = curr.altitude;

        missionWaypoints = [];
        currentWpIndex = 0;
        checkAutoReturn.checked = true;
        isRTHMode = true;
        isPaused = false;
        isMissionRunning = true;
        waitCounter = 0;
        missionTimer.start();
    }

    function processMissionStep() {
        var hSpeed = parseFloat(settingHSpeed.text);
        var vSpeed = parseFloat(settingVSpeed.text);
        var routeAlt = parseFloat(settingRouteAlt.text);
        var returnAlt = parseFloat(settingReturnAlt.text);
        var hoverTime = parseFloat(settingHover.text) * 1000;
        var autoReturn = checkAutoReturn.checked;
        var dt = missionTimer.interval / 1000.0;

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

        if (currentWpIndex >= missionWaypoints.length) {
            if (autoReturn) {
                if (simAlt < returnAlt) {
                    simHorizontalSpeed = 0;
                    simVerticalSpeed = vSpeed;
                    simAlt += vSpeed * dt;
                    if (simAlt > returnAlt) simAlt = returnAlt;
                } else {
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
    //           4. 数据模型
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
        model.append({ "lat": coord.latitude, "lon": coord.longitude, "alt": 30.0, "indexLabel": String(index) })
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
    //               PART 5: 地图组件
    // =========================================================
    Map {
        id: onlineMap
        anchors.fill: parent; visible: root.isOnlineMode; plugin: mapPlugin; center: QtPositioning.coordinate(root.centerLat, root.centerLon); zoomLevel: 14; gesture.enabled: true
        MouseArea {
            anchors.fill: parent; acceptedButtons: Qt.RightButton
            onClicked: { var coord = onlineMap.toCoordinate(Qt.point(mouse.x, mouse.y)); root.showContextMenu(mouse.x, mouse.y, coord) }
            onPressed: contextMenu.visible = false
        }
        MapPolyline { line.width: 3; line.color: "#00FF00"; path: root.onlinePath }
        MapItemView {
            model: onlineRouteModel
            delegate: MapQuickItem {
                coordinate: QtPositioning.coordinate(model.lat, model.lon); anchorPoint.x: 15; anchorPoint.y: 15; z: 2000
                sourceItem: Rectangle {
                    width: 30; height: 30; radius: 15; color: (root.selectedIndex === index) ? "#FF4500" : "#007BFF"; border.color: "white"; border.width: 2
                    Text { anchors.centerIn: parent; text: indexLabel; color: "white"; font.bold: true; font.pixelSize: 14 }
                    Text { anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: model.alt + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10; visible: root.selectedIndex === index }
                    MouseArea {
                        anchors.fill: parent; preventStealing: true; drag.target: parent; drag.axis: Drag.XAndYAxis
                        onClicked: root.selectPoint(index)
                        onPositionChanged: { if (drag.active) { var mapPos = onlineMap.mapFromItem(parent, mouse.x, mouse.y); var newCoord = onlineMap.toCoordinate(mapPos); if (newCoord.isValid) { root.updateWaypointCoordinate(index, newCoord.latitude, newCoord.longitude); if (root.selectedIndex === index) { inputLat.text = newCoord.latitude.toFixed(6); inputLon.text = newCoord.longitude.toFixed(6) } } } }
                    }
                }
            }
        }
        MapQuickItem {
            visible: root.onlineHome !== null; coordinate: root.onlineHome ? root.onlineHome : QtPositioning.coordinate(0,0); anchorPoint.x: 20; anchorPoint.y: 40; z: 2001
            sourceItem: Item {
                width: 40; height: 40
                Canvas { anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = (root.selectedIndex === -2) ? "#FF4500" : "#FFD700"; ctx.beginPath(); ctx.arc(20, 20, 18, 2.5, 6.9, false); ctx.lineTo(20, 40); ctx.fill(); ctx.stroke(); ctx.fillStyle="black"; ctx.font="bold 16px Arial"; ctx.textAlign="center"; ctx.fillText("H", 20, 26); } Connections { target: root; onSelectedIndexChanged: parent.requestPaint() } }
                Text { anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: (root.onlineHome ? root.onlineHome.altitude.toFixed(0) : "0") + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10; visible: root.selectedIndex === -2 }
                MouseArea {
                    anchors.fill: parent; preventStealing: true; drag.target: parent; drag.axis: Drag.XAndYAxis
                    onClicked: root.selectPoint(-2)
                    onPositionChanged: { if (drag.active) { var mapPos = onlineMap.mapFromItem(parent, mouse.x, mouse.y); var newCoord = onlineMap.toCoordinate(mapPos); if (newCoord.isValid) { newCoord.altitude = root.onlineHome.altitude; root.setHomePoint(newCoord); if (root.selectedIndex === -2) { inputLat.text = newCoord.latitude.toFixed(6); inputLon.text = newCoord.longitude.toFixed(6) } } } }
                }
            }
        }
        MapQuickItem {
            coordinate: root.currentDisplayPoint; z: 1000; anchorPoint.x: 30; anchorPoint.y: 30
            sourceItem: Item {
                width: 60; height: 60
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; transformOrigin: Item.Center; rotation: root.getDroneRotation()
                    Canvas { anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); } Connections { target: droneBridge; onDataChanged: parent.requestPaint() } Connections { target: missionTimer; onTriggered: parent.requestPaint() } }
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
            drag.minimumX: root.width - (mapContainer.width * mapContainer.scale); drag.minimumY: root.height - (mapContainer.height * mapContainer.scale)
            onClicked: { if (mouse.button === Qt.RightButton) { var relX = (mouse.x - mapContainer.x) / mapContainer.scale; var relY = (mouse.y - mapContainer.y) / mapContainer.scale; var calcLon = (relX - mapContainer.width/2) / pixelsPerDegree + centerLon; var calcLat = centerLat - (relY - mapContainer.height/2) / pixelsPerDegree; root.showContextMenu(mouse.x, mouse.y, QtPositioning.coordinate(calcLat, calcLon)) } else { contextMenu.visible = false } }
            onWheel: { var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85; var minScale = Math.max(root.width / mapImage.paintedWidth, root.height / mapImage.paintedHeight); if(isNaN(minScale)) minScale = 0.1; var newScale = Math.min(Math.max(mapContainer.scale * zoomFactor, minScale), 50.0); var centerX = root.width / 2; var centerY = root.height / 2; var nextX = centerX - (centerX - mapContainer.x) * (newScale / mapContainer.scale); var nextY = centerY - (centerY - mapContainer.y) * (newScale / mapContainer.scale); var minX = root.width - mapContainer.width * newScale; var minY = root.height - mapContainer.height * newScale; if (nextX > 0) nextX = 0; if (nextY > 0) nextY = 0; if (nextX < minX) nextX = minX; if (nextY < minY) nextY = minY; mapContainer.scale = newScale; mapContainer.x = nextX; mapContainer.y = nextY }
            onDoubleClicked: root.fitMapToScreen()
        }
        Item {
            id: mapContainer; width: mapImage.paintedWidth > 0 ? mapImage.paintedWidth : 1; height: mapImage.paintedHeight > 0 ? mapImage.paintedHeight : 1; transformOrigin: Item.TopLeft; z: 1
            Image { id: mapImage; source: "file:///D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png"; fillMode: Image.PreserveAspectFit; onStatusChanged: if (status === Image.Ready) root.fitMapToScreen() }
            Canvas {
                id: offlineRouteCanvas; anchors.fill: parent
                onPaint: { var ctx = getContext("2d"); ctx.reset(); if (root.offlinePath.length < 2) return; ctx.beginPath(); ctx.strokeStyle = "#00FF00"; ctx.lineWidth = 3 / mapContainer.scale; for (var i = 0; i < root.offlinePath.length; i++) { var coord = root.offlinePath[i]; var px = (coord.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2); var py = (centerLat - coord.latitude) * pixelsPerDegree + (mapContainer.height / 2); if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py); } ctx.stroke(); }
            }
            Repeater {
                model: offlineRouteModel
                Item {
                    id: wpItem; width: 30; height: 30; z: 100; x: (model.lon - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 15; y: (centerLat - model.lat) * pixelsPerDegree + (mapContainer.height / 2) - 15; scale: 1 / mapContainer.scale
                    Rectangle {
                        anchors.fill: parent; radius: 15; color: (root.selectedIndex === index) ? "#FF4500" : "#007BFF"; border.color: "white"; border.width: 2
                        Text { anchors.centerIn: parent; text: indexLabel; color: "white"; font.bold: true }
                        Text { anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: model.alt + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10; visible: root.selectedIndex === index }
                        MouseArea {
                            anchors.fill: parent; preventStealing: true; onClicked: root.selectPoint(index)
                            onPositionChanged: { var pointInMap = mapContainer.mapFromItem(wpItem, mouse.x, mouse.y); var calcLon = (pointInMap.x - mapContainer.width/2) / pixelsPerDegree + centerLon; var calcLat = centerLat - (pointInMap.y - mapContainer.height/2) / pixelsPerDegree; root.updateWaypointCoordinate(index, calcLat, calcLon); if (root.selectedIndex === index) { inputLat.text = calcLat.toFixed(6); inputLon.text = calcLon.toFixed(6) } }
                        }
                    }
                }
            }
            Item {
                id: offlineHomeItem; visible: root.offlineHome !== null; width: 40; height: 40; z: 101; scale: 1 / mapContainer.scale; x: root.offlineHome ? ((root.offlineHome.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 20) : 0; y: root.offlineHome ? ((centerLat - root.offlineHome.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 40) : 0
                Canvas { anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = (root.selectedIndex === -2) ? "#FF4500" : "#FFD700"; ctx.beginPath(); ctx.arc(20, 20, 18, Math.PI * 0.8, Math.PI * 2.2, false); ctx.lineTo(20, 40); ctx.closePath(); ctx.fill(); ctx.strokeStyle = "black"; ctx.lineWidth = 2; ctx.stroke(); ctx.fillStyle="black"; ctx.font="bold 16px Arial"; ctx.textAlign="center"; ctx.fillText("H", 20, 26); } Connections { target: root; onSelectedIndexChanged: parent.requestPaint() } }
                Text { anchors.top: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; text: (root.offlineHome ? root.offlineHome.altitude.toFixed(0) : "0") + "m"; color: "white"; style: Text.Outline; styleColor: "black"; font.pixelSize: 10; visible: root.selectedIndex === -2 }
                MouseArea {
                    anchors.fill: parent; preventStealing: true; onClicked: root.selectPoint(-2)
                    onPositionChanged: { var pointInMap = mapContainer.mapFromItem(offlineHomeItem, mouse.x, mouse.y); var calcLon = (pointInMap.x - mapContainer.width/2) / pixelsPerDegree + centerLon; var calcLat = centerLat - (pointInMap.y - mapContainer.height/2) / pixelsPerDegree; var newCoord = QtPositioning.coordinate(calcLat, calcLon, root.offlineHome.altitude); root.setHomePoint(newCoord); if (root.selectedIndex === -2) { inputLat.text = newCoord.latitude.toFixed(6); inputLon.text = newCoord.longitude.toFixed(6) } }
                }
            }
            Item {
                width: 60; height: 60; z: 50; scale: 1 / mapContainer.scale; x: (root.currentDisplayPoint.longitude - centerLon) * pixelsPerDegree + (mapContainer.width / 2) - 30; y: (centerLat - root.currentDisplayPoint.latitude) * pixelsPerDegree + (mapContainer.height / 2) - 30
                Item {
                    anchors.centerIn: parent; width: 60; height: 60; rotation: root.getDroneRotation()
                    Canvas { anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle = "#FF3333"; ctx.beginPath(); ctx.moveTo(30, 5); ctx.lineTo(55, 50); ctx.lineTo(30, 40); ctx.lineTo(5, 50); ctx.fill(); ctx.stroke(); } Connections { target: droneBridge; onDataChanged: parent.requestPaint() } Connections { target: missionTimer; onTriggered: parent.requestPaint() } }
                }
            }
        }
    }

    Rectangle {
        id: contextMenu; visible: false; z: 9999; width: 140; height: 110; color: "#CC222222"; radius: 8; border.color: "#666"
        property var targetCoordinate: null
        Column {
            anchors.centerIn: parent; width: parent.width; spacing: 0
            Loader { sourceComponent: menuBtnComp; onLoaded: { item.textStr = "🚩 设置 Home 点"; item.clickAction = function() { root.setHomePoint(contextMenu.targetCoordinate) } } }
            Loader { sourceComponent: menuBtnComp; onLoaded: { item.textStr = "➕ 添加航点"; item.clickAction = function() { root.addWaypoint(contextMenu.targetCoordinate) } } }
            Loader { sourceComponent: menuBtnComp; onLoaded: { item.textStr = "↩️ 撤销航点"; item.clickAction = function() { root.deleteLastWaypoint(); item.showLine = false } } }
        }
    }

    Rectangle {
        id: headingIndicator; z: 1000; width: 140; height: 140; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 20; color: "#CC111111"; radius: width / 2; border.color: "white"; border.width: 1
        Canvas {
            anchors.fill: parent; anchors.margins: 5; rotation: 0
            onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.strokeStyle = "white"; ctx.fillStyle = "white"; ctx.font = "10px Arial"; ctx.textAlign = "center"; var cx = width/2; var cy = height/2; var r = width/2 - 5; for(var i=0; i<360; i+=10){ var a = (i-90)*Math.PI/180; ctx.beginPath(); var len = (i%30===0)?12:6; ctx.moveTo(cx+Math.cos(a)*(r-len), cy+Math.sin(a)*(r-len)); ctx.lineTo(cx+Math.cos(a)*r, cy+Math.sin(a)*r); ctx.stroke(); if(i%90===0) { var l = i===0?"N":i===90?"E":i===180?"S":"W"; ctx.fillText(l, cx+Math.cos(a)*(r-22), cy+Math.sin(a)*(r-22)+4); } } }
        }
        Item {
            anchors.centerIn: parent; width: 40; height: 40; rotation: root.getDroneRotation()
            Canvas { anchors.fill: parent; onPaint: { var ctx = getContext("2d"); ctx.reset(); ctx.fillStyle="#00FF00"; ctx.beginPath(); ctx.moveTo(20,5); ctx.lineTo(35,35); ctx.lineTo(20,28); ctx.lineTo(5,35); ctx.fill(); ctx.stroke(); } Connections { target: droneBridge; onDataChanged: parent.requestPaint() } Connections { target: missionTimer; onTriggered: parent.requestPaint() } }
        }
        Rectangle { width: 2; height: 10; color: "red"; anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter }
    }

    Column {
        z: 999; anchors.left: headingIndicator.right; anchors.bottom: parent.bottom; anchors.margins: 20; spacing: 5
        Text { text: "飞行高度: " + root.currentDisplayPoint.altitude.toFixed(1) + "m"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "Home点距离: " + root.getDisplayDistance(); color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "水平速度: " + (isMissionRunning ? root.simHorizontalSpeed.toFixed(1) : droneBridge.horizontalSpeed.toFixed(1)) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { text: "垂直速度: " + (isMissionRunning ? root.simVerticalSpeed.toFixed(1) : droneBridge.verticalSpeed.toFixed(1)) + "m/s"; color: "white"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
        Text { visible: isMissionRunning; text: isRTHMode ? "🚀 返航中..." : "⚡ 任务执行中: WP " + (currentWpIndex + 1); color: "#00FF00"; font.pixelSize: 16; font.bold: true; style: Text.Outline; styleColor: "black" }
    }

    Rectangle {
        id: modeSwitchBtn; z: 999; width: 140; height: 35; anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: 70; anchors.rightMargin: 20; radius: 6; color: "white"; border.color: "#ccc"
        Text { anchors.centerIn: parent; text: root.isOnlineMode ? "在线模式" : "离线模式"; font.bold: true }
        MouseArea { anchors.fill: parent; onClicked: { root.isOnlineMode = !root.isOnlineMode; if (!root.isOnlineMode) root.fitMapToScreen(); root.updatePath() } }
    }

    // =========================================================
    //               PART 6: 弹窗 (保存、覆盖、管理)
    // =========================================================

    // 1. 新建保存弹窗
    Rectangle {
        id: saveDialog
        visible: false; z: 3000; width: 300; height: 160; anchors.centerIn: parent
        color: "#333"; radius: 10; border.color: "white"
        Column {
            anchors.centerIn: parent; width: parent.width - 40; spacing: 15
            Text { text: "另存为新航线"; color: "white"; font.bold: true; font.pixelSize: 16 }
            TextField { id: routeNameInput; width: parent.width; placeholderText: "请输入航线名称..."; background: Rectangle { color: "white"; radius: 4 } }
            Row {
                spacing: 20; anchors.horizontalCenter: parent.horizontalCenter
                Button { text: "取消"; width: 80; onClicked: saveDialog.visible = false }
                Button {
                    text: "确定"; width: 80; background: Rectangle { color: "#006400"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: { root.saveNewRoute(routeNameInput.text); saveDialog.visible = false; routeNameInput.text = "" }
                }
            }
        }
    }

    // 2. 覆盖询问弹窗
    Rectangle {
        id: overwriteDialog
        visible: false; z: 3000; width: 300; height: 160; anchors.centerIn: parent
        color: "#333"; radius: 10; border.color: "white"
        Column {
            anchors.centerIn: parent; width: parent.width - 20; spacing: 15
            Text { text: "⚠️ 航线已存在"; color: "#FFD700"; font.bold: true; font.pixelSize: 16 }
            Text { text: "当前正在编辑已保存的航线，\n请选择操作："; color: "#EEE"; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter }
            Row {
                spacing: 10; anchors.horizontalCenter: parent.horizontalCenter
                Button {
                    text: "覆盖保存"; width: 80
                    background: Rectangle { color: "#8B0000"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: { root.overwriteRoute(); overwriteDialog.visible = false }
                }
                Button {
                    text: "另存为新"; width: 80
                    background: Rectangle { color: "#006400"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: { overwriteDialog.visible = false; saveDialog.visible = true }
                }
                Button {
                    text: "取消"; width: 60
                    onClicked: overwriteDialog.visible = false
                }
            }
        }
    }

    // 3. 航线管理弹窗
    Rectangle {
        id: routeManagerDialog
        visible: false; z: 3000; width: 400; height: 500; anchors.centerIn: parent
        color: "#222"; radius: 10; border.color: "white"
        Column {
            anchors.fill: parent; anchors.margins: 10; spacing: 10
            Text { text: "📂 航线管理 (" + droneBridge.currentUsername + ")"; color: "white"; font.bold: true; font.pixelSize: 18 }
            Rectangle { height: 1; width: parent.width; color: "#666" }
            ListView {
                id: routeManagerList; width: parent.width; height: parent.height - 80; clip: true
                model: root.getUserRoutes()
                delegate: Rectangle {
                    width: parent.width; height: 50; color: "transparent"; border.color: "#444"; border.width: 1
                    Row {
                        anchors.fill: parent; anchors.margins: 10; spacing: 10
                        Text { text: modelData.name; color: "white"; font.bold: true; font.pixelSize: 16; width: 180; elide: Text.ElideRight }
                        Text { text: modelData.waypoints.length + "点 | " + modelData.timestamp; color: "#AAA"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea { anchors.fill: parent; onDoubleClicked: { root.loadRouteAtIndex(index); routeManagerDialog.visible = false } }
                    Rectangle {
                        width: 30; height: 30; color: "#8B0000"; radius: 4; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.rightMargin: 10
                        Text { text: "X"; color: "white"; anchors.centerIn: parent }
                        MouseArea { anchors.fill: parent; onClicked: root.deleteRouteAtIndex(index) }
                    }
                }
            }
            Button { text: "关闭"; width: parent.width; height: 40; onClicked: routeManagerDialog.visible = false }
        }
        onVisibleChanged: if (visible) routeManagerList.model = root.getUserRoutes()
    }

    // =========================================================
    //               PART 7: 面板 UI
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
            Text { text: root.selectedIndex === -1 ? "未选中点" : (root.selectedIndex === -2 ? "编辑 Home 点" : "编辑 航点 " + (root.selectedIndex + 1)); color: "white"; font.pixelSize: 18; font.bold: true }
            Rectangle { height: 1; width: parent.width; color: "#555" }
            Text { visible: root.selectedIndex === -1; text: "请在地图上点击选择要编辑的点。"; color: "#888"; wrapMode: Text.WordWrap; width: parent.width; font.pixelSize: 14 }

            Column {
                visible: root.selectedIndex !== -1; width: parent.width; spacing: 10
                Text { text: "1. 绝对坐标修改"; color: "#4CAF50"; font.bold: true; font.pixelSize: 14 }
                Column { width: parent.width; spacing: 5; Text { text: "纬度 (Lat):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: inputLat; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
                Column { width: parent.width; spacing: 5; Text { text: "经度 (Lon):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: inputLon; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
                Column { width: parent.width; spacing: 5; Text { text: "高度 (Alt) 米:"; color: "#ccc"; font.pixelSize: 12 } TextField { id: inputAlt; width: parent.width; height: 30; selectByMouse: true; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
                Button {
                    text: "直接更新坐标"; width: parent.width; height: 35
                    background: Rectangle { color: parent.down?"#004400":"#006400"; radius: 4 }
                    contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                    onClicked: { var lat = parseFloat(inputLat.text); var lon = parseFloat(inputLon.text); var alt = parseFloat(inputAlt.text); if(!isNaN(lat) && !isNaN(lon) && !isNaN(alt)) { root.updatePointData(root.selectedIndex, lat, lon, alt); } }
                }
            }
            Rectangle { visible: root.selectedIndex !== -1; height: 1; width: parent.width; color: "#555"; anchors.margins: 5 }
            Column {
                visible: root.selectedIndex !== -1; width: parent.width; spacing: 10
                Text { text: "2. 相对定位修改 (2D)"; color: "#FF9800"; font.bold: true; font.pixelSize: 14 }
                Column { width: parent.width; spacing: 5; Text { text: "基准点 (Reference):"; color: "#ccc"; font.pixelSize: 12 } ComboBox { id: refPointCombo; width: parent.width; height: 30; textRole: "name"; model: refPointModel } }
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
                        if (refPointCombo.currentIndex < 0) return; var dist = parseFloat(inputDist.text); var angle = parseFloat(inputAngle.text); var refIdx = refPointModel.get(refPointCombo.currentIndex).idx; var refCoord = root.getCoordinateByIndex(refIdx);
                        if (!isNaN(dist) && !isNaN(angle) && refCoord && refCoord.isValid) { var newCoord = refCoord.atDistanceAndAzimuth(dist, angle); inputLat.text = newCoord.latitude.toFixed(6); inputLon.text = newCoord.longitude.toFixed(6); var currentAlt = parseFloat(inputAlt.text); if(isNaN(currentAlt)) currentAlt = 30; root.updatePointData(root.selectedIndex, newCoord.latitude, newCoord.longitude, currentAlt); }
                    }
                }
            }
            Rectangle { visible: root.selectedIndex >= 0; height: 1; width: parent.width; color: "#555"; anchors.margins: 5 }
            Button {
                visible: root.selectedIndex >= 0; text: "🗑️ 删除此点 (Delete)"; width: parent.width; height: 40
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

            Row { width: parent.width; spacing: 10; Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "水平速度 (m/s):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingHSpeed; text: "10.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } } Column { width: (parent.width - 10) / 2; spacing: 5; Text { text: "垂直速度 (m/s):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingVSpeed; text: "3.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } } }
            Column { width: parent.width; spacing: 5; Text { text: "航线高度 (Takeoff Alt) 米:"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingRouteAlt; text: "50.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            Column { width: parent.width; spacing: 5; Text { text: "返航高度 (Return Alt) 米:"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingReturnAlt; text: "60.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            Column { width: parent.width; spacing: 5; Text { text: "航点悬停时间 (秒):"; color: "#ccc"; font.pixelSize: 12 } TextField { id: settingHover; text: "2.0"; width: parent.width; height: 30; color: "black"; background: Rectangle{ color:"#EEE"; radius:4 } } }
            Row { width: parent.width; spacing: 10; CheckBox { id: checkAutoReturn; checked: true; text: "" } Text { text: "任务完成后自动返航"; color: "white"; anchors.verticalCenter: parent.verticalCenter } }

            Rectangle { height: 1; width: parent.width; color: "#555"; anchors.margins: 10 }

            // --- 智能保存按钮 ---
            Button {
                text: root.currentLoadedIndex !== -1 ? "💾 保存航线 (已加载)" : "💾 保存为新航线";
                width: parent.width; height: 35
                background: Rectangle { color: "#2E8B57"; radius: 4; border.color: "white"; border.width: 1 }
                contentItem: Text { text: parent.text; color: "white"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: {
                    if (root.currentLoadedIndex === -1) {
                        saveDialog.visible = true;
                    } else {
                        overwriteDialog.visible = true;
                    }
                }
            }

            Rectangle { height: 1; width: parent.width; color: "#555"; anchors.margins: 10 }

            Button {
                visible: !isRTHMode; text: isMissionRunning ? "⏹ 停止任务 (Reset)" : (isPaused ? "▶️ 继续任务 (Resume)" : "▶️ 开始任务 (Start)"); width: parent.width; height: 40
                background: Rectangle { color: isMissionRunning ? "#8B0000" : "#006400"; radius: 4; border.color: "white"; border.width: 1 }
                contentItem: Text { text: parent.text; color: "white"; font.bold: true; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: { if (isMissionRunning) stopMission(); else startMission(); }
            }
            Button {
                visible: isMissionRunning && !isRTHMode; text: "⏸ 暂停任务 (手动控制)"; width: parent.width; height: 40
                background: Rectangle { color: "#CC9900"; radius: 4; border.color: "white"; border.width: 1 }
                contentItem: Text { text: parent.text; color: "white"; font.bold: true; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: root.pauseMission()
            }
            Button {
                text: isRTHMode ? "🚀 正在返航中..." : "🏠 一键返航 (RTH)"; width: parent.width; height: 40; enabled: !isRTHMode
                background: Rectangle { color: isRTHMode ? "#00008B" : "#0044CC"; radius: 4; border.color: "white"; border.width: 1 }
                contentItem: Text { text: parent.text; color: "white"; font.bold: true; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                onClicked: root.triggerRTH()
            }
        }
    }
}
