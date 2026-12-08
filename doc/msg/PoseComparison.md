# PoseComparison

`vision_interfaces/msg/PoseComparison`

一個物體的量測位姿與目標位姿的差。目標位姿來自 pose_compare 的參數；v1 所有物體共用同一個目標。所有差值都是**量測減目標**，相機座標系（光學座標系，REP 103／105），單位公尺。一則 PoseComparison 是一個物體；同一個請求的所有比較裝在一則 [PoseComparisonArray](PoseComparisonArray.md) 裡送出。PoseComparison 本身不帶請求標頭，屬於哪個請求請看外層 PoseComparisonArray 的 `header`；用 `prompt_name` 與 `instance_id` 對回 [SegmentationResult](SegmentationResult.md) 裡的物體。

v1 只比較位置，沒有 roll／pitch／yaw 欄位；等 pose_compare#1 決定後在之後的版本加入（見 [ObjectPose](ObjectPose.md) 的方向限制）。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D25）、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 未計算與失敗

失敗不放在這則訊息裡。某個物體無法比較時，跳過它（不放進 [PoseComparisonArray](PoseComparisonArray.md)），並列在 `StepStatus.detail`；所有物體都無法比較時不送出訊息，排程器的步驟狀態回報失敗（FAILED）。收到的 PoseComparison 都是已完成的比較。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `prompt_name` | `string` | 物體所屬分割結果的提示名稱，等於 [SegmentationResult](SegmentationResult.md) 的 `prompt_name` | 無 | 不適用 | 某個提示的 `name` | 不可省略 |
| `instance_id` | `uint32` | 物體在該分割結果中的 `instance_id`（見 [Instance](Instance.md)） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `dx` | `float64` | x 位置差：量測 x − 目標 x | 公尺 | 相機光學座標系，正值表示量測在目標的 +x 方向 | 任意實數 | 不可省略 |
| `dy` | `float64` | y 位置差：量測 y − 目標 y | 公尺 | 相機光學座標系，正值表示量測在目標的 +y 方向 | 任意實數 | 不可省略 |
| `dz` | `float64` | z 位置差：量測 z − 目標 z | 公尺 | 相機光學座標系，正值表示量測在目標的 +z 方向 | 任意實數 | 不可省略 |
| `distance` | `float64` | 量測位置與目標位置的歐氏距離，等於 (`dx`, `dy`, `dz`) 的長度 | 公尺 | 相機光學座標系 | 0 以上 | 不可省略 |
