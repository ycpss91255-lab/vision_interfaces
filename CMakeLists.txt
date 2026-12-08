cmake_minimum_required(VERSION 3.8)
project(vision_interfaces)

find_package(ament_cmake REQUIRED)
find_package(rosidl_default_generators REQUIRED)
find_package(builtin_interfaces REQUIRED)
find_package(sensor_msgs REQUIRED)
find_package(geometry_msgs REQUIRED)

rosidl_generate_interfaces(${PROJECT_NAME}
  "msg/RequestHeader.msg"
  "msg/Prompt.msg"
  "msg/Frame.msg"
  "msg/Instance.msg"
  "msg/SegmentationResult.msg"
  "msg/MaskComparison.msg"
  "msg/MaskComparisonArray.msg"
  DEPENDENCIES builtin_interfaces sensor_msgs geometry_msgs
)

ament_export_dependencies(rosidl_default_runtime)
ament_package()
