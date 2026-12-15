import argparse
import math
import multiprocessing
import sys
import time
from functools import partial
from pathlib import Path

import rclpy
import yaml
from rosidl_runtime_py import message_to_ordereddict, set_message_fields
from vision_interfaces import msg

EXAMPLE = Path(__file__).resolve().parents[2] / "example"
TOL = 1e-6


def publish(samples, stop):
    rclpy.init(args=[])
    node = rclpy.create_node("e2e_publisher")
    try:
        outputs = []
        for name, fields in samples.items():
            message = getattr(msg, name)()
            set_message_fields(message, fields)
            publisher = node.create_publisher(type(message), f"/e2e/{name}", 1)
            outputs.append((publisher, message))
        while not stop.wait(0.1):
            for publisher, message in outputs:
                publisher.publish(message)
    finally:
        node.destroy_node()
        rclpy.shutdown()


def exchange(samples):
    context = multiprocessing.get_context("spawn")
    stop = context.Event()
    child = context.Process(target=publish, args=(samples, stop))
    received = {}
    rclpy.init(args=[])
    node = rclpy.create_node("e2e_subscriber")
    try:
        for name in samples:
            node.create_subscription(
                getattr(msg, name), f"/e2e/{name}", partial(received.__setitem__, name), 1
            )
        child.start()
        deadline = time.monotonic() + 30
        while len(received) < len(samples):
            if not child.is_alive() or time.monotonic() >= deadline:
                raise RuntimeError(f"Missing messages: {samples.keys() - received.keys()}")
            rclpy.spin_once(node, timeout_sec=0.2)
    finally:
        stop.set()
        if child.pid:
            child.join(5)
            if child.is_alive():
                child.kill()
                child.join()
        node.destroy_node()
        rclpy.shutdown()
    if child.exitcode:
        raise RuntimeError(f"Publisher exited with {child.exitcode}")
    return {name: message_to_ordereddict(received[name]) for name in samples}


def flatten(value, path=""):
    if isinstance(value, dict):
        for key, item in value.items():
            yield from flatten(item, f"{path}.{key}" if path else key)
    elif isinstance(value, list) and value:
        for index, item in enumerate(value):
            yield from flatten(item, f"{path}[{index}]")
    else:
        yield path, value


def compare(actual, expected):
    actual = dict(flatten(actual))
    expected = dict(flatten(expected))
    passed = True
    for key in [*actual, *sorted(expected.keys() - actual.keys())]:
        a = actual.get(key, "<missing>")
        b = expected.get(key, "<missing>")
        tol = TOL if isinstance(a, float) else 0
        ok = key in actual and key in expected and type(a) is type(b)
        if ok and tol:
            ok = math.isclose(a, b, rel_tol=0, abs_tol=tol) or (math.isnan(a) and math.isnan(b))
        else:
            ok = ok and a == b
        print(f"{key}  actual={a!r}  expected={b!r}  tol={tol}  {'OK' if ok else 'NG'}")
        passed &= ok
    return passed


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--expected", type=Path, default=EXAMPLE / "expected.yaml")
    args = parser.parse_args()
    try:
        samples = yaml.safe_load((EXAMPLE / "messages.yaml").read_text())
        expected = yaml.safe_load(args.expected.read_text())
        passed = bool(samples) and compare(exchange(samples), expected)
    except Exception as error:
        print(error, file=sys.stderr)
        passed = False
    print("E2E PASS" if passed else "E2E FAIL")
    return 0 if passed else 42


if __name__ == "__main__":
    sys.exit(main())
