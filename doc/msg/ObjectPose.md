# ObjectPose

`vision_interfaces/msg/ObjectPose`

一個分割出來的物體的位姿：位置是 3D 中心點，方向由擬合平面的法向量產生。相機座標系（光學座標系，REP 103／105），單位公尺（D25）。一則 ObjectPose 是一個物體；同一個請求的所有物體裝在一則 [ObjectPoseArray](ObjectPoseArray.md) 裡送出。ObjectPose 本身不帶請求標頭，屬於哪個請求請看外層 ObjectPoseArray 的 `header`；用 `prompt_name` 與 `instance_id` 對回 [SegmentationResult](SegmentationResult.md) 裡的物體。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D23、D25）、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 方向的限制

`pose.orientation` 由平面法向量 `normal` 依 object_pose 參數選的方法產生。**單一平面決定不了繞法向量的旋轉**：法向量只固定了一個軸，繞這個軸轉多少是由所選方法的慣例補上的，不是量測得到的。因此：

- 可以信任的方向資訊只有 `normal`（以及 orientation 中由它決定的那個軸）。
- 不可把繞法向量的旋轉角當成量測值使用或比較。

## 未計算與失敗

`normal` 一定有值。某個物體的法向量退化（例如沒有可用的平面）時，跳過它（不放進 [ObjectPoseArray](ObjectPoseArray.md)），並列在 `StepStatus.detail`；所有物體都退化時不送出訊息，排程器的步驟狀態回報失敗（FAILED）。收到的 ObjectPose 都是已完成的結果。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `prompt_name` | `string` | 物體所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id` | `uint32` | 物體在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `pose` | `geometry_msgs/Pose` | 物體位姿：`position` 等於 [ObjectGeometry](ObjectGeometry.md) 的 `centroid`；`orientation` 由 `normal` 依 object_pose 參數選的方法產生，繞法向量的旋轉不是量測值（見上方「方向的限制」） | position 為公尺；orientation 為單位四元數 | 相機光學座標系 | position 為有限值；orientation 長度為 1 | 不可省略 |
| `normal` | `geometry_msgs/Vector3` | 產生 `orientation` 所用的平面單位法向量，朝向相機（方向暫定） | 無（單位向量） | 相機光學座標系 | 長度為 1 | 一定有值；法向量退化的物體會被跳過，列在 `StepStatus.detail` |
