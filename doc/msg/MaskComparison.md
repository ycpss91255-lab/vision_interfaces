# MaskComparison

`vision_interfaces/msg/MaskComparison`

兩個物體 mask（A 與 B）的比較結果：中心點、中心點位移、邊界距離與面積。一則 MaskComparison 是一組配對；同一個請求的所有配對裝在一則 [MaskComparisonArray](MaskComparisonArray.md) 裡送出。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D38、D40）；暫定事項追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。

## 像素座標約定

- 單位一律是 pixel。
- 原點在影像左上角，x 向右、y 向下。
- 像素中心位於整數索引：第 (u, v) 個像素的中心座標就是 (u, v)。
- 距離都是在這個平面上的歐氏距離。
- A、B 兩個 mask 來自同一張原圖，尺寸相同（見 [Instance](Instance.md) 的 `mask`）。

## 未計算與失敗

- 浮點欄位（`float64`，以及 `centroid_a`／`centroid_b` 的 x、y）沒有計算時填 NaN；例如 mask 沒有任何前景像素時，中心點與距離都無法定義，填 NaN（暫定）。
- 整數欄位（`int64`）沒有計算時填 -1。
- 比較失敗不放在這則訊息裡，由排程器的步驟狀態回報；收到的 MaskComparison 都是已完成的比較。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭，與外層 [MaskComparisonArray](MaskComparisonArray.md) 的 `header` 相同（D14） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `prompt_name_a` | `string` | A 所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id_a` | `uint32` | A 在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `prompt_name_b` | `string` | B 所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id_b` | `uint32` | B 在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `centroid_a` | `geometry_msgs/Point` | A 的中心點：A 所有前景像素座標的平均；`z` 固定為 0 | pixel | 原圖像素座標（原點左上、y 向下） | x、y 在原圖範圍內；z 為 0 | x、y 為 NaN，z 為 0 |
| `centroid_b` | `geometry_msgs/Point` | B 的中心點：B 所有前景像素座標的平均；`z` 固定為 0 | pixel | 原圖像素座標（原點左上、y 向下） | x、y 在原圖範圍內；z 為 0 | x、y 為 NaN，z 為 0 |
| `centroid_dx` | `float64` | 中心點 x 位移：cx(B) − cx(A)，由 A 指向 B | pixel | 原圖像素座標，正值表示 B 在 A 右邊 | 任意實數 | NaN |
| `centroid_dy` | `float64` | 中心點 y 位移：cy(B) − cy(A)，由 A 指向 B | pixel | 原圖像素座標，正值表示 B 在 A 下方 | 任意實數 | NaN |
| `centroid_distance` | `float64` | 兩個中心點的歐氏距離，等於 (`centroid_dx`, `centroid_dy`) 的長度 | pixel | 原圖像素座標 | 0 以上 | NaN |
| `boundary_hausdorff` | `float64` | A、B 邊界之間的對稱 Hausdorff 距離：兩個方向的「最遠的最近距離」取較大者；兩邊界相同時為 0 | pixel | 原圖像素座標 | 0 以上 | NaN |
| `boundary_gap` | `float64` | 兩個物體前景像素之間的最近距離；重疊或一個包住另一個時為 0，緊貼相鄰（中間沒有空隙）時為 1 | pixel | 原圖像素座標 | 0 以上 | NaN |
| `non_overlap_pixels` | `int64` | 只屬於 A 或只屬於 B 的像素數，等於 `a_pixels` + `b_pixels` − 2 × `overlap_pixels`（暫定） | pixel 個數 | 不適用 | 0 以上 | -1 |
| `overlap_pixels` | `int64` | 同時屬於 A 與 B 的像素數 | pixel 個數 | 不適用 | 0 以上 | -1 |
| `a_pixels` | `int64` | A 的前景像素數（面積） | pixel 個數 | 不適用 | 0 以上 | -1 |
| `b_pixels` | `int64` | B 的前景像素數（面積） | pixel 個數 | 不適用 | 0 以上 | -1 |
