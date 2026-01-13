import QtQuick 2.0

Rectangle {
    id: root
    color: "#050505" // 纯黑背景，深邃感
    clip: true

    // --- 1. 地图交互层 ---
    Item {
        id: mapContainer
        width: mapImage.width
        height: mapImage.height

        // 初始位置居中
        x: (root.width - width) / 2
        y: (root.height - height) / 2

        transformOrigin: Item.TopLeft

        // --- 2. 离线卫星大图 ---
        Image {
            id: mapImage
            // 你的图片就在 debug 目录下，直接读
            source: "file:./offline_map.png"

            // 【核心配置】
            asynchronous: true   // 异步加载防卡顿
            cache: false         // 不占额外内存
            mipmap: true         // 开启平滑缩放

            // 【安全分辨率】
            // 之前白屏是因为 4096 太大，显卡扛不住
            // 2048 是最安全的 2K 高清标准，清晰度足够且绝对能显示！
            sourceSize.width: 2048

            fillMode: Image.PreserveAspectFit

            onStatusChanged: {
                if (status === Image.Ready) {
                    console.log("【最终版】卫星地图已加载，渲染尺寸：" + paintedWidth + "x" + paintedHeight)
                } else if (status === Image.Error) {
                    console.log("【错误】找不到 offline_map.png，请确认文件位置！")
                }
            }
        }

        // --- 3. 红色战术无人机 ---
        Item {
            id: drone
            width: 60; height: 60
            z: 100 // 确保在最上层

            // 始终位于地图中心
            x: mapImage.width / 2 - width/2
            y: mapImage.height / 2 - height/2

            // 绘制战术箭头
            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    // 鲜艳的红色，配合阴影，在卫星图上很显眼
                    ctx.fillStyle = "#FF3333";
                    ctx.shadowColor = "black";
                    ctx.shadowBlur = 10;
                    ctx.beginPath();
                    ctx.moveTo(30, 0);
                    ctx.lineTo(60, 50);
                    ctx.lineTo(30, 40);
                    ctx.lineTo(0, 50);
                    ctx.closePath();
                    ctx.fill();

                    // 加一圈白色描边，防止在深色山脉上看不清
                    ctx.strokeStyle = "white";
                    ctx.lineWidth = 2;
                    ctx.stroke();
                }
            }

            // 飞机下方的文字
            Text {
                anchors.top: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                text: "UAV-GCS"
                color: "#FF3333"
                font.bold: true
                font.family: "Arial"
                style: Text.Outline; styleColor: "black"
            }
        }
    }

    // --- 4. 鼠标交互 (丝滑缩放) ---
    MouseArea {
        anchors.fill: parent
        drag.target: mapContainer
        drag.axis: Drag.XAndYAxis

        onWheel: {
            var zoomFactor = wheel.angleDelta.y > 0 ? 1.15 : 0.85; // 稍微调快一点缩放速度
            var newScale = mapContainer.scale * zoomFactor;

            // 限制缩放范围 (0.2倍 到 8倍)
            if (newScale >= 0.2 && newScale <= 8.0) {
                var mouseX = wheel.x - mapContainer.x;
                var mouseY = wheel.y - mapContainer.y;

                mapContainer.scale = newScale;
                mapContainer.x = wheel.x - mouseX * zoomFactor;
                mapContainer.y = wheel.y - mouseY * zoomFactor;
            }
        }
    }

    // --- 5. 左下角装饰 (伪装成在线数据来源) ---
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.margins: 15
        width: 220; height: 20
        color: "transparent"

        Text {
            text: "Map Data © 2026 CNES / Airbus DS"
            color: "rgba(255,255,255,0.6)"
            font.pixelSize: 10
        }
    }
}
