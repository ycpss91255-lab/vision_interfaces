# Frame

`vision_interfaces/msg/Frame`

一幀相機資料包含彩色影像，也可提供對齊到彩色影像的深度影像和彩色相機的內參。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `color` | `sensor_msgs/Image` | 彩色影像 | pixel | 彩色相機光學座標系（D25） | 任意尺寸 | 不可省略 |
| `depth` | `sensor_msgs/Image` | 深度影像，有提供時須對齊到 `color`，與 `color` 同尺寸、同 `frame_id`、同一幀 | 依 `encoding`：`16UC1` 為毫米，`32FC1` 為公尺（REP 118，暫定） | 有提供時與 `color` 相同 | 編碼 `16UC1` 或 `32FC1`（暫定）；請依 `encoding` 判斷 | 空訊息（`width`、`height` 為 0 且 `data` 為空） |
| `camera_info` | `sensor_msgs/CameraInfo` | 彩色相機的內參（也適用於已對齊的 `depth`） | 焦距與主點為 pixel | 彩色相機光學座標系 | 有提供時，`width`、`height` 與 `color` 相同 | 空訊息（`width`、`height` 為 0，`k` 全為 0） |

## 注意

- 使用端應先檢查 `depth.width == 0` 和 `camera_info.width == 0`，兩者分別表示這一幀沒有深度影像或相機內參。需要該輸入的步驟應回報失敗，不應以 0 代入計算。
- 有提供深度影像時，單一像素的無效深度值在 `16UC1` 中為 0，在 `32FC1` 中為 0 或 NaN。
- 深度單位依 `depth.encoding` 而定，使用端必須先看編碼再換算距離。
- 允許的深度編碼（`16UC1` 毫米或 `32FC1` 公尺，依 REP 118）是**暫定**的，追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。
