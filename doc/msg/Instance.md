# Instance

`vision_interfaces/msg/Instance`

一個分割出來的物體。

決策出處：[ycpss91255-lab/vision_system#1](https://github.com/ycpss91255-lab/vision_system/issues/1)；暫定與待定事項追蹤於 [vision_interfaces#1](https://github.com/ycpss91255-lab/vision_interfaces/issues/1)。

## 欄位

| 欄位 | 型別 | 意義 | 單位 | 座標系 | 範圍 | 未提供時的值 |
|---|---|---|---|---|---|---|
| `instance_id` | `uint32` | 物體編號，在同一個 SegmentationResult 內唯一（暫定） | 無 | 不適用 | 0 到 4294967295 | 不可省略 |
| `mask` | `sensor_msgs/Image` | 物體的 mask。編碼 `mono8`，值為 0 或 255（255 表示屬於此物體），與原圖同尺寸 | pixel | 原圖的相機光學座標系（同原圖 `frame_id`） | 每個像素 0 或 255 | 不可省略；沒有像素時為全 0 的影像 |
| `rle` | `string` | `mask` 的 COCO RLE，以 pycocotools 的壓縮 counts 字串表示（格式見下方「rle 格式」） | 無 | 與 `mask` 相同 | 可解出與 `mask` 相同尺寸的 RLE 字串 | 空字串（未提供） |
| `bbox` | `sensor_msgs/RegionOfInterest` | 物體的外接矩形（暫定，可能改為自訂型別）。`x_offset`、`y_offset` 是左上角的座標，`width`、`height` 是寬與高；`do_rectify` 固定為 false | pixel | 原圖像素座標，左上角為原點 | 在原圖範圍內 | mask 沒有像素時四個值全為 0 |
| `confidence` | `float32` | 信心值，越大越可信 | 無 | 不適用 | 0 到 1（暫定） | 不可省略 |

## rle 格式

`rle` 是 `mask` 的 COCO RLE 壓縮字串，格式與 [vision_segmentation#21](https://github.com/ycpss91255-lab/vision_segmentation/issues/21) 一致：

- **順序**：column-major（Fortran 順序），也就是由左邊第一欄開始，先由上往下走完一欄，再換右邊的下一欄。
- **counts**：從背景 run 開始，背景與前景的 run 長度交替出現。第一個像素是前景時，`counts[0]` 為 0。
- **尺寸**：`[height, width]`，等於同一個 Instance 的 `mask` 的 `height`、`width`。
- **字串**：pycocotools 的壓縮 counts 字串（`maskApi.c` 的 `rleToString`）：索引（從 0 算）大於 2 的 run 改存與 `counts[i-2]` 的差值，每 5 bit 一組並加 48 轉成字元。
- **特例**：全背景的 mask 只有一個背景 run（counts 為 `[height*width]`）；寬或高為 0 的 mask 為 counts `[0]`，字串是 `"0"`。
- **未提供**：空字串。

用 pycocotools 可以直接解碼：

```python
from pycocotools import mask as mask_utils

m = mask_utils.decode({"size": [height, width], "counts": rle})  # uint8，值為 0 或 1，shape (height, width)
```
