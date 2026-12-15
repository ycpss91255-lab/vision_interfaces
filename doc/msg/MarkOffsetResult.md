# MarkOffsetResult

`vision_interfaces/msg/MarkOffsetResult`

一個請求的 mark 位置差值結果：每個啟用的 mark 一筆 [MarkOffset](MarkOffset.md)，加上整體的狀態與原因。

決策出處：[vision_interfaces#8](https://github.com/ycpss91255-lab/vision_interfaces/issues/8)

## 一律發布（`*Array` 規則的例外）

- 一個請求只送一則，而且**一律發布**：失敗時也發布，用 `status` 與 `reason` 說明。
- 這是 `*Array` 型別「沒有結果就不發布」規則的例外，因此型別名稱不用 `Array` 結尾。
- `status` 不是 `STATUS_OK` 時，排程器的步驟狀態（`pipeline_scheduler_msgs/StepStatus`）回報 FAILED，`detail` 與 `reason` 相同。

## 失敗與 NaN

- 失敗時，各 mark 的欄位值依 [MarkOffset](MarkOffset.md) 的「失敗與 NaN」決定。沒有任何浮點欄位以 0 代表失敗。
- 不論 `status` 為何，`marks` 的形狀都一樣：每個啟用的 mark 一筆，順序為 mark_a，啟用時再加 mark_b。下游不必依 `status` 分別處理。
- 找不到 mark（狀態 1、3）時，該 mark 的所有浮點欄位為 NaN。
- mark 太小（狀態 2、4）時，只有該 mark 的三軸差值 `dx`、`dy`、`dz` 為 NaN，診斷欄位（`scale_m_per_px`、`feature_row_px`、`feature_col_px`）照實輸出。算不出有限的比例時，診斷欄位中只有 `scale_m_per_px` 為 NaN，`feature_row_px`、`feature_col_px` 仍照實輸出。
- `STATUS_INPUT_INVALID` 時，每個 mark 的 `prompt_name` 照填，所有浮點欄位為 NaN，`depth_check` 為 `DEPTH_NOT_RUN`。
- `STATUS_OUT_OF_RANGE` 時，超出適用範圍的 mark 比照 mark 太小（狀態 2、4）的規則，`dx`、`dy`、`dz` 為 NaN，診斷欄位照實輸出。另一個 mark 依自己的結果填寫。`reason`（排程器的 `StepStatus.detail`）要寫明哪個 mark 的哪個條件超出範圍，並列出實際值與允許範圍。
- `depth_check` 是整數欄位，不適用 NaN。深度輔助沒有執行時為 `DEPTH_NOT_RUN`。
- 深度輔助的結果不一致不算失敗：`status` 仍是 `STATUS_OK`，該 mark 的 `depth_check` 為 `DEPTH_DISAGREES`，`reason` 寫說明。
- 這則訊息不合成多個 mark 的結果；需要時由上層處理。

## 座標系

- `header.frame_id` 是實際輸出的座標系：相機光學座標系時照抄輸入的座標系；body 座標系時是模組設定的 body 座標系。
- body 座標系依 REP 103（x 向前、y 向左、z 向上）；光學座標系是相機光學座標（REP 103／105）。
- 這是 [README](README.md) 共通約定「一律用相機座標系」的例外：輸出可以是 body 座標系，以 `header.frame_id` 為準。

## status 的規則

- 同時有多個問題時，回報編號最小的那一個（依編號為優先序）。
- 編號只增不改、不重用；之後新增的狀態用新的編號。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭；`frame_id` 是 `marks` 所有差值的實際輸出座標系 | 見 [RequestHeader](RequestHeader.md) | `frame_id` 為 body 或相機光學座標系（見上方「座標系」） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `marks` | `vision_interfaces/MarkOffset[]` | 每個啟用的 mark 一筆，順序固定（先 mark_a，啟用時再加 mark_b）；每個元素見 [MarkOffset](MarkOffset.md) | 無 | 見 [MarkOffset](MarkOffset.md) | 1 到 2 個 | 不可省略；任何 `status` 下都是每個啟用的 mark 一筆（見「失敗與 NaN」） |
| `status` | `uint8` | 整體結果，值為下方的 `STATUS_*` 常數 | 無 | 不適用 | 0 到 6（`STATUS_*`） | 不可省略 |
| `reason` | `string` | 結果的說明；status 不是 OK 時寫失敗原因，深度不一致時也寫在這裡 | 無 | 不適用 | 任意字串 | `STATUS_OK` 且沒有需要說明的事時為空字串 |

## 常數

| 常數 | 值 | 意義 |
|---|---|---|
| `STATUS_OK` | 0 | 成功 |
| `STATUS_MARK_A_NOT_FOUND` | 1 | 找不到 mark_a |
| `STATUS_MARK_A_TOO_SMALL` | 2 | mark_a 太小，無法得到差值 |
| `STATUS_MARK_B_NOT_FOUND` | 3 | 啟用 mark_b 時找不到 mark_b |
| `STATUS_MARK_B_TOO_SMALL` | 4 | mark_b 太小，無法得到差值 |
| `STATUS_INPUT_INVALID` | 5 | 執行中的輸入錯誤（例如各 mask 大小不一致） |
| `STATUS_OUT_OF_RANGE` | 6 | 輸入超出模組 README 所列的「適用範圍」，不輸出該 mark 的量測值 |
