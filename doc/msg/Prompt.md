# Prompt

`vision_interfaces/msg/Prompt`

提示：一張參考影像，加上一張 mask 標出要找的東西。分割結果用 `name` 對應回這個提示（見 [SegmentationResult](SegmentationResult.md) 的 `prompt_name`）。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 發布方式

- Prompt 是 pipeline 的外部輸入，以名稱發布到 transient local topic：之後才啟動的節點也能收到每個名稱最近一次發布的提示（topic 的切分與 QoS 深度暫定）。
- Prompt 不屬於任何一次請求，所以**不帶** [RequestHeader](RequestHeader.md)，也沒有 `request_id`。`request_id` 由排程器產生，在 `Run` 的回應中傳回；client 與 prompt 都不產生它。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `name` | `string` | 提示的名稱，例如 `A`、`B`；分割結果用它對應回此提示 | 無 | 不適用 | 非空字串，同時使用的提示之間不重複 | 不可省略 |
| `stamp` | `builtin_interfaces/Time` | 這個提示發布（或更新）的時間；同一個 `name` 可用它分辨新舊（意義暫定） | 秒＋奈秒（ROS 時間） | 不適用 | 有效的 ROS 時間 | 不可省略 |
| `image` | `sensor_msgs/Image` | 參考影像 | pixel | 相機光學座標系（影像的 `frame_id`） | 任意尺寸的彩色影像 | 不可省略 |
| `mask` | `sensor_msgs/Image` | 要找的區域。編碼 `mono8`，值為 0 或 255（255 表示目標），與 `image` 同尺寸（暫定） | pixel | 與 `image` 相同 | 每個像素 0 或 255 | 不可省略 |
