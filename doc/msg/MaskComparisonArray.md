# MaskComparisonArray

`vision_interfaces/msg/MaskComparisonArray`

一個請求的所有 mask 比較結果。每個請求只送一則，裡面包含所有配對（D38；預設把所有物體兩兩配對，配對範圍暫定），所以收到這則訊息就代表該請求的比較已經收齊。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D38、D40）；暫定事項追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14）；`comparisons` 裡每一則的 `header` 都與它相同 | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `comparisons` | `vision_interfaces/MaskComparison[]` | 這個請求的所有配對比較；每個元素見 [MaskComparison](MaskComparison.md) | 無 | 見 [MaskComparison](MaskComparison.md) | 1 個以上（型別上允許空陣列，但送出的訊息至少有一筆） | 不會是空陣列；比較失敗時由排程器的步驟狀態回報，不送出這則訊息 |
