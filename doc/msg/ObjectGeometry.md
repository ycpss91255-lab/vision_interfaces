# ObjectGeometry

`vision_interfaces/msg/ObjectGeometry`

一個分割出來的物體的 3D 幾何：點雲、中心點與擬合平面。全部用相機座標系（光學座標系，REP 103／105），單位公尺（D25）。一則 ObjectGeometry 是一個物體；同一個請求的所有物體裝在一則 [ObjectGeometryArray](ObjectGeometryArray.md) 裡送出。ObjectGeometry 本身不帶請求標頭，屬於哪個請求請看外層 ObjectGeometryArray 的 `header`；用 `prompt_name` 與 `instance_id` 對回 [SegmentationResult](SegmentationResult.md) 裡的物體。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D25、D38）、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 平面

`plane` 是 `shape_msgs/Plane`，`coef` 依序為 a、b、c、d，平面上的點 p 滿足 n·p + d = 0，其中 n = (a, b, c)：

- n 是單位向量（長度 1），並且**朝向相機**：n·centroid < 0。
- d 的單位是公尺；因為 n 是單位向量，|d| 就是相機原點到平面的距離。
- `plane_inlier_ratio` 與 `plane_rmse` 描述擬合品質。法向量、距離、inlier 比例、擬合誤差就是 D25 列出的四項。

**平面未計算**（關閉平面擬合，或點雲品質不足以擬合）時，a、b、c、d 四個係數與 `plane_inlier_ratio`、`plane_rmse` 都填 NaN。其他欄位照常有值。

## 未計算與失敗

失敗不放在這則訊息裡。某個物體無法產生幾何時（例如 mask 內沒有任何有效深度點），跳過它（不放進 [ObjectGeometryArray](ObjectGeometryArray.md)），並列在 `StepStatus.detail`；所有物體都無法產生時不送出訊息，排程器的步驟狀態回報失敗（FAILED）。收到的 ObjectGeometry 都是已完成的結果。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `prompt_name` | `string` | 物體所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id` | `uint32` | 物體在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `centroid` | `geometry_msgs/Point` | 物體的 3D 中心點 | 公尺 | 相機光學座標系 | 相機前方的有限值（z > 0，暫定） | 不可省略 |
| `points` | `sensor_msgs/PointCloud2` | mask 內所有有效深度的 3D 點；離群點也保留，不做過濾（D38） | 公尺 | 相機光學座標系（`header.frame_id` 與外層 `header.frame_id` 相同，暫定） | 1 個以上的點（型別上允許空點雲，但送出的訊息至少有一個點；沒有有效點的物體會被跳過，列在 `StepStatus.detail`；暫定） | 不可省略 |
| `plane` | `shape_msgs/Plane` | 擬合平面的係數 a、b、c、d：n·p + d = 0，n = (a, b, c) 為朝向相機的單位向量（n·centroid < 0） | a、b、c 無單位；d 為公尺 | 相機光學座標系 | a² + b² + c² = 1；d 為任意實數 | 平面未計算時四個係數都為 NaN |
| `plane_inlier_ratio` | `float64` | 擬合平面的 inlier 點數占 `points` 點數的比例（分母為 `points` 的點數，暫定） | 無 | 不適用 | 0 到 1 | 平面未計算時為 NaN |
| `plane_rmse` | `float64` | inlier 點到擬合平面距離的均方根誤差（只算 inlier，定義暫定） | 公尺 | 相機光學座標系 | 0 以上 | 平面未計算時為 NaN |
