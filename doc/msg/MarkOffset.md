# MarkOffset

`vision_interfaces/msg/MarkOffset`

一個 mark 的量測位置與目標位置的差。所有差值都是**量測減目標**，座標系是外層 [MarkOffsetResult](MarkOffsetResult.md) 的 `header.frame_id`，單位公尺。MarkOffset 本身不帶請求標頭，屬於哪個請求請看外層 MarkOffsetResult 的 `header`；用 `prompt_name` 對回 [SegmentationResult](SegmentationResult.md) 的提示。

決策出處：[vision_interfaces#8](https://github.com/ycpss91255-lab/vision_interfaces/issues/8)

## 座標系與軸

- 座標系由外層 `header.frame_id` 決定，可能是 body 或相機光學座標系（見 [MarkOffsetResult](MarkOffsetResult.md)）。
- body 座標系依 REP 103：x 向前、y 向左、z 向上。
- v2 只填影像平面上的兩軸，另一軸為 NaN：body 時填 `dy`、`dz`（`dx` 為 NaN）；光學座標系時填 `dx`、`dy`（`dz` 為 NaN）。之後加入另一軸時直接填值，不改欄位。深度輔助的差值（`dx_depth`、`dy_depth`、`dz_depth`）同樣適用。
- 尚未提供 roll／pitch／yaw；等 ycpss91255-lab/pose_compare#1 決定後在之後的版本加入欄位。

## 失敗與 NaN

- 浮點欄位以 NaN 表示失敗，沒有任何浮點欄位以 0 代表失敗。
- mark 找不到時，所有浮點欄位都是 NaN。
- mark 太小時，`dx`、`dy`、`dz` 為 NaN，診斷欄位（`scale_m_per_px`、`feature_row_px`、`feature_col_px`）照實輸出。算不出有限的比例時，診斷欄位中只有 `scale_m_per_px` 為 NaN，`feature_row_px`、`feature_col_px` 仍照實輸出。
- 深度輔助沒有執行或深度無效時，`dx_depth`、`dy_depth`、`dz_depth` 為 NaN。
- 外層 `status` 為 `STATUS_INPUT_INVALID` 時，`prompt_name` 照填，所有浮點欄位為 NaN，`depth_check` 為 `DEPTH_NOT_RUN`。
- 外層 `status` 為 `STATUS_OUT_OF_RANGE` 時，超出適用範圍的 mark 比照 mark 太小的規則，`dx`、`dy`、`dz` 為 NaN，診斷欄位照實輸出。另一個 mark 依自己的結果填寫。外層 `reason` 要寫明哪個 mark 的哪個條件超出範圍，並列出實際值與允許範圍。

## 深度檢查

深度輔助的結果與影像結果不一致不算失敗：只把 `depth_check` 設為 `DEPTH_DISAGREES`，並寫進外層的 `reason`，不影響外層的 `status`。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `prompt_name` | `string` | 這個 mark 的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `dx` | `float64` | x 位置差：量測 x − 目標 x | 公尺 | 外層 `header.frame_id`，正值表示量測在目標的 +x 方向 | 任意實數或 NaN | 沒算或無效時為 NaN（v2 的 body 座標系一律為 NaN） |
| `dy` | `float64` | y 位置差：量測 y − 目標 y | 公尺 | 外層 `header.frame_id`，正值表示量測在目標的 +y 方向 | 任意實數或 NaN | 沒算或無效時為 NaN |
| `dz` | `float64` | z 位置差：量測 z − 目標 z | 公尺 | 外層 `header.frame_id`，正值表示量測在目標的 +z 方向 | 任意實數或 NaN | 沒算或無效時為 NaN（v2 的光學座標系一律為 NaN） |
| `scale_m_per_px` | `float64` | 這次用到的尺度：影像上一個 pixel 對應的長度 | 公尺／pixel | 不適用 | 大於 0 或 NaN | 無效時為 NaN |
| `feature_row_px` | `float64` | 診斷用：特徵所在的列（原圖座標） | pixel | 原圖像素座標（左上角為原點，向下為正） | 0 以上或 NaN | 找不到時為 NaN |
| `feature_col_px` | `float64` | 診斷用：特徵所在的行（原圖座標） | pixel | 原圖像素座標（左上角為原點，向右為正） | 0 以上或 NaN | 找不到時為 NaN |
| `dx_depth` | `float64` | 深度輔助得到的 x 位置差：量測 x − 目標 x | 公尺 | 同 `dx` | 任意實數或 NaN | 沒算或深度無效時為 NaN |
| `dy_depth` | `float64` | 深度輔助得到的 y 位置差：量測 y − 目標 y | 公尺 | 同 `dy` | 任意實數或 NaN | 沒算或深度無效時為 NaN |
| `dz_depth` | `float64` | 深度輔助得到的 z 位置差：量測 z − 目標 z | 公尺 | 同 `dz` | 任意實數或 NaN | 沒算或深度無效時為 NaN |
| `depth_check` | `uint8` | 深度輔助的檢查結果，值為下方的 `DEPTH_*` 常數 | 無 | 不適用 | 0 到 2（`DEPTH_*`） | 深度輔助沒有執行時為 `DEPTH_NOT_RUN` |

## 常數

| 常數 | 值 | 意義 |
|---|---|---|
| `DEPTH_NOT_RUN` | 0 | 深度輔助沒有執行 |
| `DEPTH_AGREES` | 1 | 深度輔助的結果與影像結果一致 |
| `DEPTH_DISAGREES` | 2 | 深度輔助的結果與影像結果不一致（不算失敗，原因寫在外層 `reason`） |
