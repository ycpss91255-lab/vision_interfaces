# One segmented instance; mask is mono8 (0 or 255), same size as the source image.
uint32 instance_id
sensor_msgs/Image mask
string rle
sensor_msgs/RegionOfInterest bbox
float32 confidence
