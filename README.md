# vision_interfaces

vision 系統**提供給使用者的介面**：ROS 2 的訊息定義，以及對應的說明文件（D23）。這裡不定義請求服務：請求由排程器提供（D44、D47）。架構決策見 [vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)。

## 內容（規劃）

- 2D 結果：mask、bbox、信心值
- 3D 結果：點雲、中心點、擬合平面，**全部用相機座標系**（D25）。要轉到機器人座標，用機器人的 tf（D28）
- 同一個請求的 2D 和 3D 結果用同一個編號對應（D14）
- 請求可以指定只要哪幾種輸出（D29）

## 原則

- 這個 repo 只放介面定義，不放任何處理邏輯。
- 只寫給使用者看的文件；系統內部的設計放在各模組自己的 repo。

## 狀態

第一版開發中。目前已有以下訊息（package `vision_interfaces`）：

- `RequestHeader`、`Frame`、`Instance`、`SegmentationResult`
- `Prompt`：以名稱發布的提示，不帶 `RequestHeader`
- `MaskComparison`、`MaskComparisonArray`：兩個物體 mask 的比較
- `ObjectGeometry`、`ObjectGeometryArray`：物體的 3D 點雲、中心點與擬合平面
- `ObjectPose`、`ObjectPoseArray`：物體的位姿與平面法向量
- `PoseComparison`、`PoseComparisonArray`：量測位姿與目標位姿的差
- `MarkOffset`、`MarkOffsetResult`：mark 量測位置與目標位置的差；`MarkOffsetResult` 一律發布

每個型別與欄位的說明在 [doc/msg/](doc/msg/README.md)；標「暫定」的地方之後可能調整。

在 ROS 2 Humble 容器內建置並檢查所有型別（需要 Docker 與 `just`）：

```sh
just test
```

執行 `just e2e` 可在 Docker 內建置套件，透過 ROS 2 收發範例訊息，並逐欄比對預期值。
