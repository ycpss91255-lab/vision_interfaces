# vision_interfaces 訊息說明

vision 系統提供給使用者的 ROS 2 訊息型別（package `vision_interfaces`）。這些型別是所有模組與使用者共用的資料格式（D23、D35）。決策編號（D14、D25、D35、D38 等）的內容見 [ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)。

## 型別

| 型別 | 用途 |
|---|---|
| [RequestHeader](RequestHeader.md) | 請求標頭：讓同一個請求的 2D、3D 結果彼此對應（D14） |
| [Prompt](Prompt.md) | 提示：一張參考影像與要找的區域；以名稱發布，不屬於任何請求 |
| [Frame](Frame.md) | 一幀相機資料：彩色影像、已對齊的深度影像、相機內參 |
| [Instance](Instance.md) | 一個分割出來的物體：mask、bbox、信心值 |
| [SegmentationResult](SegmentationResult.md) | 一個提示的分割結果：所有找到的物體（D38） |
| [MaskComparison](MaskComparison.md) | 兩個物體 mask 的比較：中心點位移、邊界距離、面積（D40） |
| [MaskComparisonArray](MaskComparisonArray.md) | 一個請求的所有 mask 比較，每個請求一則（D38） |
| [ObjectGeometry](ObjectGeometry.md) | 一個物體的 3D 幾何：點雲、中心點、擬合平面（D25） |
| [ObjectGeometryArray](ObjectGeometryArray.md) | 一個請求的所有物體 3D 幾何，每個請求一則 |
| [ObjectPose](ObjectPose.md) | 一個物體的位姿與平面法向量（D25） |
| [ObjectPoseArray](ObjectPoseArray.md) | 一個請求的所有物體位姿，每個請求一則 |
| [PoseComparison](PoseComparison.md) | 一個物體的量測位姿減目標位姿 |
| [PoseComparisonArray](PoseComparisonArray.md) | 一個請求的所有位姿比較，每個請求一則 |
| [MarkOffset](MarkOffset.md) | 一個 mark 的量測位置減目標位置，含深度輔助的檢查結果 |
| [MarkOffsetResult](MarkOffsetResult.md) | 一個請求的所有 mark 差值與整體狀態，每個請求一則且一律發布 |

## 共通約定

- **座標系**：所有影像與 3D 結果都用相機座標系（光學座標系，REP 103／105）。系統不做座標轉換；要換到機器人座標系，請用機器人的 tf（D25、D28）。例外：[MarkOffsetResult](MarkOffsetResult.md) 可以輸出 body 座標系，以 `header.frame_id` 為準。
- **影像尺寸**：mask 一律與原圖同尺寸，像素座標以左上角為原點，x 向右、y 向下，單位 pixel。
- **「暫定」與「待定」**：標「暫定」的約定目前照此實作，但可能調整；標「待定」的部分尚未決定。兩者都在 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1) 追蹤，變更會在此更新。
