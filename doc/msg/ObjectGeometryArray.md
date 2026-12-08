# ObjectGeometryArray

`vision_interfaces/msg/ObjectGeometryArray`

一個請求的所有物體 3D 幾何。每個請求只送一則，所以收到這則訊息就代表該請求的幾何結果已經收齊（被跳過的項目列在 `StepStatus.detail`）。沒有結果與部分失敗的處理見「沒有結果與部分失敗」一節。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D14、D25）、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 沒有結果與部分失敗

- 沒有任何可輸出的物體時，不送出這則訊息，由排程器的步驟狀態（`pipeline_scheduler_msgs/StepStatus`）回報 FAILED。
- 部分物體的幾何失敗時，跳過那些物體，其餘照樣輸出；被跳過的物體列在 `StepStatus.detail`。
- 因此送出的 `geometries` 至少有一筆，但不一定涵蓋所有物體；要知道哪些被跳過，請看 `StepStatus.detail`。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14）；`geometries` 裡的每一則都屬於這個請求（ObjectGeometry 本身不帶標頭） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `geometries` | `vision_interfaces/ObjectGeometry[]` | 這個請求所有物體的 3D 幾何；每個元素見 [ObjectGeometry](ObjectGeometry.md) | 無 | 見 [ObjectGeometry](ObjectGeometry.md) | 1 個以上（型別上允許空陣列，但送出的訊息至少有一筆） | 不會是空陣列；沒有結果時不送出這則訊息，由 `StepStatus` 回報 FAILED；被跳過的物體列在 `StepStatus.detail` |
