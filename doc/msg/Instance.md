# Instance

`vision_interfaces/msg/Instance`

一個分割出來的物體。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)；暫定與待定事項追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `instance_id` | `uint32` | 物體編號，在同一個 SegmentationResult 內唯一（暫定） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `mask` | `sensor_msgs/Image` | 物體的 mask。編碼 `mono8`，值為 0 或 255（255 表示屬於此物體），與原圖同尺寸 | pixel | 原圖的相機光學座標系（同原圖 `frame_id`） | 每個像素 0 或 255 | 不可省略；沒有像素時為全 0 的影像 |
| `rle` | `string` | mask 的 run-length 編碼（**格式待定**，與 [vision_segmentation#21](https://github.com/ycpss91255-lab/vision_segmentation/issues/21) 相關） | 無 | 與 `mask` 相同 | 格式待定 | 空字串（未提供） |
| `bbox` | `sensor_msgs/RegionOfInterest` | 物體的外接矩形（暫定，可能改為自訂型別）。`x_offset`、`y_offset`、`width`、`height` 分別是規格中的 x、y、w、h；`do_rectify` 固定 false | pixel | 原圖像素座標，左上角為原點 | 在原圖範圍內 | mask 沒有像素時四個值全為 0 |
| `confidence` | `float32` | 信心值，越大越可信 | 無 | 不適用 | 0 到 1（暫定） | 不可省略 |
