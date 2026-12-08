# MaskComparison

`vision_interfaces/msg/MaskComparison`

兩個物體 mask（A 與 B）的比較結果：中心點、中心點位移、邊界距離與面積。一則 MaskComparison 是一組配對；同一個請求的所有配對裝在一則 [MaskComparisonArray](MaskComparisonArray.md) 裡送出。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D38、D40）。

## 像素座標約定

- 單位一律是 pixel。
- 原點在影像左上角，x 向右、y 向下。
- 像素中心位於整數索引：第 (u, v) 個像素的中心座標就是 (u, v)。
- 距離都是在這個平面上、像素中心之間的歐氏距離。
- **邊界像素**指內邊界：前景像素中，上下左右 4 個鄰居至少有一個是背景或在影像外的那些像素（因此邊界本身是 8 連通）。洞的周圍、碰到影像邊緣的前景像素都算邊界；單一像素或寬度 1 的線整個都是邊界。
- A、B 通常來自同一張原圖、尺寸相同（見 [Instance](Instance.md) 的 `mask`）。尺寸不同時，中心點、邊界與各自的面積照常計算，只有重疊相關的面積不計算（見下一節）。
- A、B 都至少有一個前景像素：沒有前景像素的分割結果不算物體。

## 未計算與失敗

要計算哪些量（中心點、邊界、不重疊面積）由 mask_compare 的 config 選擇，預設全部計算（D38、D40）。沒有計算的浮點欄位填 NaN，整數欄位（`int64`）填 -1：

- **中心點量法關閉**：`centroid_a`、`centroid_b` 的 x、y 為 NaN（z 為 0），`centroid_dx`、`centroid_dy`、`centroid_distance` 為 NaN。
- **邊界量法關閉**：`boundary_hausdorff`、`boundary_gap` 為 NaN。
- **不重疊面積量法關閉，或 A、B 尺寸不同**：`non_overlap_pixels`、`overlap_pixels` 為 -1。
- `a_pixels`、`b_pixels` 一定有值，A、B 尺寸不同時也會計算。

比較失敗不放在這則訊息裡。例如某一邊沒有找到物體時，排程器的步驟狀態會回報失敗（FAILED），不會送出比較訊息；收到的 MaskComparison 都是已完成的比較。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭，與外層 [MaskComparisonArray](MaskComparisonArray.md) 的 `header` 相同（D14） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `prompt_name_a` | `string` | A 所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id_a` | `uint32` | A 在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `prompt_name_b` | `string` | B 所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id_b` | `uint32` | B 在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `centroid_a` | `geometry_msgs/Point` | A 的中心點：A 所有前景像素座標的平均；`z` 固定為 0 | pixel | 原圖像素座標（原點左上、y 向下） | x、y 在原圖範圍內；z 為 0 | 中心點量法關閉時 x、y 為 NaN，z 為 0 |
| `centroid_b` | `geometry_msgs/Point` | B 的中心點：B 所有前景像素座標的平均；`z` 固定為 0 | pixel | 原圖像素座標（原點左上、y 向下） | x、y 在原圖範圍內；z 為 0 | 中心點量法關閉時 x、y 為 NaN，z 為 0 |
| `centroid_dx` | `float64` | 中心點 x 位移：cx(B) − cx(A)，由 A 指向 B | pixel | 原圖像素座標，正值表示 B 在 A 右邊 | 任意實數 | NaN（中心點量法關閉） |
| `centroid_dy` | `float64` | 中心點 y 位移：cy(B) − cy(A)，由 A 指向 B | pixel | 原圖像素座標，正值表示 B 在 A 下方 | 任意實數 | NaN（中心點量法關閉） |
| `centroid_distance` | `float64` | 兩個中心點的歐氏距離，等於 (`centroid_dx`, `centroid_dy`) 的長度 | pixel | 原圖像素座標 | 0 以上 | NaN（中心點量法關閉） |
| `boundary_hausdorff` | `float64` | A、B 兩組邊界像素（見上方「邊界像素」）之間的對稱 Hausdorff 距離：兩個方向的「最遠的最近距離」取較大者；兩邊界相同時為 0 | pixel | 原圖像素座標 | 0 以上 | NaN（邊界量法關閉） |
| `boundary_gap` | `float64` | A、B 所有前景像素（不只邊界）之間的最近距離；重疊或一個包住另一個時為 0，左右或上下緊貼時為 1，只有斜角相接時為 √2 | pixel | 原圖像素座標 | 0 以上 | NaN（邊界量法關閉） |
| `non_overlap_pixels` | `int64` | 只屬於 A 或只屬於 B 的像素數（A XOR B 的面積），等於 `a_pixels` + `b_pixels` − 2 × `overlap_pixels` | pixel 個數 | 不適用 | 0 以上 | -1（不重疊面積量法關閉，或 A、B 尺寸不同） |
| `overlap_pixels` | `int64` | 同時屬於 A 與 B 的像素數 | pixel 個數 | 不適用 | 0 以上 | -1（不重疊面積量法關閉，或 A、B 尺寸不同） |
| `a_pixels` | `int64` | A 的前景像素數（面積） | pixel 個數 | 不適用 | 1 以上 | 一定有值 |
| `b_pixels` | `int64` | B 的前景像素數（面積） | pixel 個數 | 不適用 | 1 以上 | 一定有值 |
