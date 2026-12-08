// Issue #1 acceptance: a minimal Rust crate can
// `use vision_interfaces::msg::Frame` and compiles (rosidl_generator_rs).
//
// The bindings reach Cargo through ros-env (see Cargo.toml), which puts
// them under `ros_env::vision_interfaces`. The first `use` brings that
// crate into scope under its own name, so the acceptance's literal path
// on the second line resolves unchanged.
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
