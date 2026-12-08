# Prompt

`vision_interfaces/msg/Prompt`

> **待定**：整個型別仍待定。是否帶 `RequestHeader`／`request_id`，等 [ycpss91255-lab/pipeline_scheduler#2](https://github.com/ycpss91255-lab/pipeline_scheduler/issues/2) 決定後更新，追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。

提示：一張參考影像，加上一張 mask 標出要找的東西。分割結果用 `name` 對應回這個提示（見 [SegmentationResult](SegmentationResult.md) 的 `prompt_name`）。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（**待定**，見上方說明） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `name` | `string` | 提示的名稱，例如 `A`、`B`；分割結果用它對應回此提示 | 無 | 不適用 | 非空字串，同時使用的提示之間不重複 | 不可省略 |
| `image` | `sensor_msgs/Image` | 參考影像 | pixel | 相機光學座標系（影像的 `frame_id`） | 任意尺寸的彩色影像 | 不可省略 |
| `mask` | `sensor_msgs/Image` | 要找的區域。編碼 `mono8`，值為 0 或 255（255 表示目標），與 `image` 同尺寸（暫定） | pixel | 與 `image` 相同 | 每個像素 0 或 255 | 不可省略 |
