# RequestHeader

`vision_interfaces/msg/RequestHeader`

所有結果訊息都帶有這個標頭。同一個請求產生的 2D 結果與 3D 結果帶有相同的 `request_id`，使用者靠它把兩者對應起來（D14）。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `request_id` | `string` | 請求的編號。同一個請求的所有 2D、3D 結果都相同（D14） | 無 | 不適用 | 任意非空字串，在系統內唯一（暫定） | 不可省略；結果訊息一定帶有請求編號（暫定） |
| `stamp` | `builtin_interfaces/Time` | 影像擷取時間，也就是來源影像的時間戳 | 秒＋奈秒（ROS 時間） | 不適用 | 有效的 ROS 時間 | 不可省略；照抄來源影像的時間戳 |
| `frame_id` | `string` | 結果所在的座標系：相機光學座標系（REP 103／105）。系統不做座標轉換（D25） | 無 | 相機光學座標系 | 來源影像的 `frame_id` | 不可省略；照抄來源影像的 `frame_id` |

## 注意

- `request_id` 的「不可省略、在系統內唯一」是**暫定**的約定：這個編號可能是請求 ID，也可能是影像時間戳（D14）；持續運行模式下沿用最近一次的提示時（D37），`request_id` 要怎麼填還沒決定。追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1) 與 [pipeline_scheduler#2](https://github.com/ycpss91255-lab/pipeline_scheduler/issues/2)。
- 要把結果換到機器人座標系，請用機器人的 tf 從 `frame_id` 轉換（D25、D28）。
