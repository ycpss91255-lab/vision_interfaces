# SegmentationResult

`vision_interfaces/msg/SegmentationResult`

一個提示的分割結果：在影像中找到的所有物體。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭；同一個請求的 3D 結果帶有相同的 `request_id`（D14） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `prompt_name` | `string` | 對應的提示名稱，等於 [Prompt](Prompt.md) 的 `name`，例如 `A`、`B` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instances` | `vision_interfaces/Instance[]` | 找到的物體，預設包含所有物體（D38）；每個元素見 [Instance](Instance.md) | 無 | 見 [Instance](Instance.md) | 0 個以上 | 沒有偵測到物體時為空陣列 |
