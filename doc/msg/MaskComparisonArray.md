# MaskComparisonArray

`vision_interfaces/msg/MaskComparisonArray`

一個請求的所有 mask 比較結果。每個請求只送一則，裡面包含所有成功的配對，所以收到這則訊息就代表該請求的比較已經收齊（被跳過的項目列在 `StepStatus.detail`）。

## 配對方式

配對方式由 mask_compare 的 config 選擇（D38）：

- **全部配對（預設）**：只做跨提示的配對。`prompt_name_a` 提示的每個物體各與 `prompt_name_b` 提示的每個物體配一次，共 N × M 對；同一個提示內的物體不互相配對。順序是外層 A、內層 B，各自依分割結果中 `instances` 的順序。
- **best_confidence**：兩邊各取 `confidence` 最高的物體，只輸出 1 對。

沒有前景像素的物體不算在內（見 [MaskComparison](MaskComparison.md)）。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D38、D40）。

## 沒有結果與部分失敗

- 沒有任何可輸出的配對時，不送出這則訊息，由排程器的步驟狀態（`pipeline_scheduler_msgs/StepStatus`）回報 FAILED。
- 部分配對的比較失敗時，跳過那些配對，其餘照樣輸出；被跳過的配對列在 `StepStatus.detail`。
- 因此送出的 `comparisons` 至少有一筆，但不一定涵蓋所有配對；要知道哪些被跳過，請看 `StepStatus.detail`。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14）；`comparisons` 裡的每一則都屬於這個請求（MaskComparison 本身不帶標頭） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `comparisons` | `vision_interfaces/MaskComparison[]` | 這個請求的所有配對比較；每個元素見 [MaskComparison](MaskComparison.md) | 無 | 見 [MaskComparison](MaskComparison.md) | 1 個以上（型別上允許空陣列，但送出的訊息至少有一筆） | 不會是空陣列；沒有結果時不送出這則訊息，由 `StepStatus` 回報 FAILED；被跳過的配對列在 `StepStatus.detail` |
