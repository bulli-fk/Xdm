import QtQuick 2.12
import QtQuick.Window 2.12

Rectangle {
    id: root
    color: "#050505"
    clip: true

    Item {
        id: mapContainer

        // 自动铺满
        width: mapImage.paintedWidth > 0 ? mapImage.paintedWidth : root.width
        height: mapImage.paintedHeight > 0 ? mapImage.paintedHeight : root.height

        x: (root.width - width) / 2
        y: (root.height - height) / 2
        transformOrigin: Item.TopLeft

        Image {
            id: mapImage
            source: "file:///D:/DMZbysj/dmzbysj/build-KunmingUAV_GCS-Desktop_Qt_5_14_2_MinGW_64_bit-Debug/debug/offline_map.png"

            // 🔴【关键修改 1】释放画质
            // 我把 sourceSize 注释掉了。这意味着加载图片的原始最大分辨率！
            // sourceSize.width: 2048

            fillMode: Image.PreserveAspectFit
            mipmap: true

            onStatusChanged: {
                if (status === Image.Ready) root.fitMapToScreen();
                else if (status === Image.Error) root.color = "red"
            }
        }

        // --- 无人机图标 (视觉大小恒定) ---
        Item {
            id: drone
            width: 60; height: 60
            z: 100
            x: mapContainer.width / 2 - width/2
            y: mapContainer.height / 2 - height/2

            // 反向缩放，保持屏幕上大小不变
            scale: 1 / mapContainer.scale

            Canvas {
                anchors.fill: parent
                antialiasing: true
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    ctx.fillStyle = "#FF3333";
                    ctx.shadowBlur = 10; ctx.shadowColor = "black";
                    ctx.beginPath();
                    ctx.moveTo(30, 0); ctx.lineTo(60, 50); ctx.lineTo(30, 40); ctx.lineTo(0, 50);
                    ctx.closePath();
                    ctx.fill();
                    ctx.strokeStyle = "white"; ctx.lineWidth = 2; ctx.stroke();
                }
            }

            Text {
                anchors.top: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.topMargin: 5
                text: "UAV-GCS"
                color: "#FF3333"
                font.bold: true
                style: Text.Outline; styleColor: "black"
                font.pixelSize: 12
            }
        }
    }

    // --- 铺满逻辑 ---
    function fitMapToScreen() {
        if (mapContainer.width <= 0 || mapContainer.height <= 0) return;
        var scaleX = root.width / mapContainer.width;
        var scaleY = root.height / mapContainer.height;
        var coverScale = Math.max(scaleX, scaleY);

        // 如果当前比铺满还要小，就强行铺满
        if (mapContainer.scale < coverScale) {
             mapContainer.scale = coverScale;
        }

        mapContainer.x = (root.width - mapContainer.width * mapContainer.scale) / 2;
        mapContainer.y = (root.height - mapContainer.height * mapContainer.scale) / 2;
    }

    onWidthChanged: fitMapToScreen()
    onHeightChanged: fitMapToScreen()

    // --- 交互逻辑 ---
    MouseArea {
        anchors.fill: parent
        drag.target: mapContainer
        drag.axis: Drag.XAndYAxis
        cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        drag.maximumX: 0
        drag.maximumY: 0
        drag.minimumX: root.width - (mapContainer.width * mapContainer.scale)
        drag.minimumY: root.height - (mapContainer.height * mapContainer.scale)

        onWheel: {
            var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85;
            var currentScale = mapContainer.scale;
            var newScale = currentScale * zoomFactor;

            var minScaleX = root.width / mapContainer.width;
            var minScaleY = root.height / mapContainer.height;
            var minCoverScale = Math.max(minScaleX, minScaleY);

            // 最小限制：不能比“铺满”小
            if (newScale < minCoverScale) newScale = minCoverScale;

            // 🔴【关键修改 2】最大限制：现在可以放大到 50 倍！
            // 如果你觉得还不够，把这个 50.0 改成 100.0
            if (newScale > 50.0) newScale = 50.0;

            if (Math.abs(newScale - currentScale) < 0.001) return;

            var mouseX = wheel.x - mapContainer.x;
            var mouseY = wheel.y - mapContainer.y;
            var newX = wheel.x - mouseX * (newScale / currentScale);
            var newY = wheel.y - mouseY * (newScale / currentScale);

            // 边界吸附逻辑
            if (newX > 0) newX = 0;
            var minX = root.width - mapContainer.width * newScale;
            if (newX < minX) newX = minX;

            if (newY > 0) newY = 0;
            var minY = root.height - mapContainer.height * newScale;
            if (newY < minY) newY = minY;

            mapContainer.scale = newScale;
            mapContainer.x = newX;
            mapContainer.y = newY;
        }

        onDoubleClicked: root.fitMapToScreen()
    }
}
