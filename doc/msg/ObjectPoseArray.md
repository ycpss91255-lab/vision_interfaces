# ObjectPoseArray

`vision_interfaces/msg/ObjectPoseArray`

一個請求的所有物體位姿。每個請求只送一則，所以收到這則訊息就代表該請求的位姿結果已經收齊。失敗時不送出，由排程器的步驟狀態回報 FAILED。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)（D14、D25）、[vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `header` | `vision_interfaces/RequestHeader` | 請求標頭（D14）；`poses` 裡的每一則都屬於這個請求（ObjectPose 本身不帶標頭） | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) | 見 [RequestHeader](RequestHeader.md) |
| `poses` | `vision_interfaces/ObjectPose[]` | 這個請求所有物體的位姿；每個元素見 [ObjectPose](ObjectPose.md) | 無 | 見 [ObjectPose](ObjectPose.md) | 0 個以上（例如沒有找到物體時為空陣列；暫定） | 失敗時不送出這則訊息，由排程器的步驟狀態回報 FAILED |
