use ros_env::vision_interfaces;
use vision_interfaces::msg::Frame;

fn main() {
    let mut frame = Frame::default();
    frame.header.request_id = "r1".to_string();
    frame.header.frame_id = "camera_color_optical_frame".to_string();
    frame.color.encoding = "rgb8".to_string();
    frame.depth.encoding = "16UC1".to_string();
    println!(
        "request_id={} frame_id={} color={} depth={}",
        frame.header.request_id,
        frame.header.frame_id,
        frame.color.encoding,
        frame.depth.encoding
    );
}
