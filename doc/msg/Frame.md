# Frame

`vision_interfaces/msg/Frame`

一幀相機資料：彩色影像、對齊到彩色影像的深度影像，以及彩色相機的內參。`color` 與 `depth` 來自同一幀。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `color` | `sensor_msgs/Image` | 彩色影像 | pixel | 彩色相機光學座標系（D25） | 任意尺寸 | 不可省略 |
| `depth` | `sensor_msgs/Image` | 深度影像，已對齊到 `color`：與 `color` 同尺寸、同 `frame_id`、同一幀 | 依 `encoding`：`16UC1` 為毫米，`32FC1` 為公尺（REP 118，暫定） | 與 `color` 相同 | 編碼 `16UC1` 或 `32FC1`（暫定）；請依 `encoding` 判斷 | 單一像素沒有深度時：`16UC1` 為 0，`32FC1` 為 0 或 NaN，都表示無效 |
| `camera_info` | `sensor_msgs/CameraInfo` | 彩色相機的內參（也適用於已對齊的 `depth`） | 焦距與主點為 pixel | 彩色相機光學座標系 | `width`、`height` 與 `color` 相同 | 不可省略 |

## 注意

- 深度單位依 `depth.encoding` 而定，使用端必須先看編碼再換算距離。
- 允許的深度編碼（`16UC1` 毫米或 `32FC1` 公尺，依 REP 118）是**暫定**的，追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。
