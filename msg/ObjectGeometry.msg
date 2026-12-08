# 3D geometry of one segmented object; camera frame, metres.
# Plane not computed: plane a/b/c/d, plane_inlier_ratio, plane_rmse are NaN.
string prompt_name
uint32 instance_id
geometry_msgs/Point centroid
sensor_msgs/PointCloud2 points
shape_msgs/Plane plane
float64 plane_inlier_ratio
float64 plane_rmse
