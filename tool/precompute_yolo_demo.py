"""Precompute hasil YOLO untuk video simulasi Flutter (tanpa MOG2/morfologi)."""

from __future__ import annotations

import json
import math
import shutil
from pathlib import Path

import cv2
import numpy as np
from ultralytics import YOLO

ROOT = Path(__file__).resolve().parents[1]
IMAGE_ROOT = Path(r"C:\Pengolahan Citra")
MODEL_PATH = IMAGE_ROOT / "models" / "yolov8n.pt"
VIDEO_DIR = ROOT / "assets" / "videos"
DEMO_DIR = ROOT / "assets" / "demo"
SNAPSHOT_DIR = DEMO_DIR / "snapshots"
ROI_DIR = ROOT / "roi"

TARGET_CLASSES = {
    1: "bicycle",
    2: "car",
    3: "motorcycle",
    5: "bus",
    7: "truck",
}
VIOLATION_CLASSES = {"car", "motorcycle", "truck"}
VEHICLE_TYPE = {
    "bicycle": "motorcycle",
    "motorcycle": "motorcycle",
    "car": "car",
    "truck": "truck",
    "bus": "bus",
}
SAMPLE_FPS = 5
CONFIDENCE = 0.25
EVENT_GAP_MS = 1600
EVENT_DISTANCE = 0.16
SLIPI_DISPLAY_ASPECT = 16 / 9
SLIPI_DISPLAY_CENTER_Y = 0.65

SUDIRMAN_ROI = [
    [0.60, 0.46],
    [0.68, 0.46],
    [1.00, 1.00],
    [0.74, 1.00],
]

THAMRIN_ROI = [
    [0.11, 1.00],
    [0.27, 1.00],
    [0.36, 0.46],
    [0.33, 0.20],
    [0.20, 0.20],
    [0.12, 0.52],
]

SLIPI_ROI = [
    [0.04, 0.50],
    [0.98, 0.50],
    [1.00, 0.80],
    [0.00, 0.80],
]

CAMERAS = [
    {
        "id": "CAM-SUDIRMAN-01",
        "name": "Kamera Sudirman",
        "location": "Simulasi - Jl. Sudirman",
        "source": IMAGE_ROOT / "video" / "JalanSiang.mp4",
        "asset_name": "sudirman.mp4",
        "roi_path": ROI_DIR / "sudirman.json",
        "roi": SUDIRMAN_ROI,
        "prefix": "SUD",
    },
    {
        "id": "CAM-THAMRIN-02",
        "name": "Kamera Thamrin",
        "location": "Simulasi - Jl. Thamrin",
        "source": Path(r"C:\Users\Andkhrzal_\Downloads\JalurSiang2.mp4"),
        "asset_name": "thamrin.mp4",
        "roi_path": ROI_DIR / "thamrin.json",
        "roi": THAMRIN_ROI,
        "prefix": "THA",
    },
    {
        "id": "CAM-SLIPI-03",
        "name": "Kamera Slipi",
        "location": "Simulasi - Jl. Slipi",
        "source": VIDEO_DIR / "slipi.mp4",
        "asset_name": "slipi.mp4",
        "roi_path": ROI_DIR / "slipi.json",
        "roi": SLIPI_ROI,
        "prefix": "SLP",
        "display_aspect": SLIPI_DISPLAY_ASPECT,
        "display_center_y": SLIPI_DISPLAY_CENTER_Y,
    },
]


def display_crop_bounds(
    camera: dict[str, object], width: int, height: int
) -> tuple[float, float] | None:
    aspect = camera.get("display_aspect")
    if aspect is None:
        return None
    target_aspect = float(aspect)
    source_aspect = width / height
    if source_aspect >= target_aspect:
        return None
    crop_height = source_aspect / target_aspect
    center_y = float(camera.get("display_center_y", 0.5))
    top = min(max(center_y - crop_height / 2.0, 0.0), 1.0 - crop_height)
    return (top, crop_height)


def load_roi(camera: dict[str, object]) -> np.ndarray:
    path = camera.get("roi_path")
    if path is not None:
        roi_path = Path(str(path))
        if roi_path.exists():
            with roi_path.open("r", encoding="utf-8") as file:
                payload = json.load(file)
            raw_points = payload.get("points") if isinstance(payload, dict) else None
            try:
                roi = np.asarray(raw_points, dtype=np.float32)
            except (TypeError, ValueError) as error:
                raise ValueError(f"ROI tidak valid: {roi_path}") from error
            if (
                roi.ndim != 2
                or roi.shape[1] != 2
                or len(roi) < 3
                or not np.isfinite(roi).all()
            ):
                raise ValueError(f"ROI tidak valid: {roi_path}")
            if np.any(roi < 0.0) or np.any(roi > 1.0):
                raise ValueError(f"ROI di luar rentang 0..1: {roi_path}")
            area = float(
                abs(
                    np.dot(roi[:, 0], np.roll(roi[:, 1], -1))
                    - np.dot(roi[:, 1], np.roll(roi[:, 0], -1))
                )
                / 2.0
            )
            if area <= 1e-6:
                raise ValueError(f"ROI tidak valid (area nol): {roi_path}")
            return roi
    return np.asarray(camera["roi"], dtype=np.float32)


def roi_polygon(roi: np.ndarray, width: int, height: int) -> np.ndarray:
    return np.stack(
        [
            np.clip(np.round(roi[:, 0] * width), 0, width - 1),
            np.clip(np.round(roi[:, 1] * height), 0, height - 1),
        ],
        axis=1,
    ).astype(np.int32)


def inside_roi(polygon: np.ndarray, x: float, y: float) -> bool:
    return cv2.pointPolygonTest(polygon.reshape(-1, 1, 2), (x, y), False) >= 0


def main() -> None:
    VIDEO_DIR.mkdir(parents=True, exist_ok=True)
    DEMO_DIR.mkdir(parents=True, exist_ok=True)
    SNAPSHOT_DIR.mkdir(parents=True, exist_ok=True)
    for stale in SNAPSHOT_DIR.glob("*.jpg"):
        stale.unlink()

    model = YOLO(str(MODEL_PATH))
    cameras: list[dict[str, object]] = []
    all_events: list[dict[str, object]] = []
    event_number = 0

    for camera in CAMERAS:
        source = Path(camera["source"])
        if not source.exists():
            raise FileNotFoundError(source)

        target_video = VIDEO_DIR / str(camera["asset_name"])
        if source.resolve() != target_video.resolve():
            shutil.copyfile(source, target_video)

        cap = cv2.VideoCapture(str(source))
        if not cap.isOpened():
            raise RuntimeError(f"Gagal membuka video: {source}")

        fps = float(cap.get(cv2.CAP_PROP_FPS)) or 25.0
        width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        frame_count = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
        duration_ms = int(round(frame_count / fps * 1000.0))
        step = max(1, int(round(fps / SAMPLE_FPS)))
        display_crop = display_crop_bounds(camera, width, height)
        roi = load_roi(camera)
        roi_path = camera.get("roi_path")
        roi_source = (
            str(roi_path)
            if roi_path is not None and Path(str(roi_path)).exists()
            else "fallback bawaan"
        )
        print(f"{camera['name']}: ROI dari {roi_source}")
        polygon = roi_polygon(roi, width, height)

        samples: list[dict[str, object]] = []
        events: list[dict[str, object]] = []
        frame_index = 0

        while True:
            ok, frame = cap.read()
            if not ok or frame is None:
                break
            if frame_index % step != 0:
                frame_index += 1
                continue

            time_ms = int(round(frame_index / fps * 1000.0))
            results = model.predict(
                frame,
                verbose=False,
                conf=CONFIDENCE,
                imgsz=640,
                classes=sorted(TARGET_CLASSES),
            )
            boxes: list[dict[str, object]] = []

            for result in results:
                raw_boxes = result.boxes
                if raw_boxes is None or len(raw_boxes) == 0:
                    continue
                classes = raw_boxes.cls.cpu().numpy().astype(int)
                confidences = raw_boxes.conf.cpu().numpy().astype(float)
                xywh = raw_boxes.xywh.cpu().numpy()

                for index in range(len(classes)):
                    class_id = int(classes[index])
                    class_name = TARGET_CLASSES.get(class_id)
                    if class_name is None:
                        continue
                    confidence = float(confidences[index])
                    cx, cy, box_w, box_h = xywh[index]
                    x = max(0.0, float(cx - box_w / 2.0))
                    y = max(0.0, float(cy - box_h / 2.0))
                    box_w = min(float(box_w), width - x)
                    box_h = min(float(box_h), height - y)
                    if box_w < 8 or box_h < 8:
                        continue

                    in_roi = inside_roi(polygon, float(cx), float(cy))
                    is_violation = class_name in VIOLATION_CLASSES and in_roi
                    event_id = None

                    if is_violation:
                        match = None
                        for event in reversed(events):
                            if event["className"] != class_name:
                                continue
                            if time_ms - int(event["endMs"]) > EVENT_GAP_MS:
                                continue
                            ex = float(event["box"]["x"]) + float(event["box"]["w"]) / 2.0
                            ey = float(event["box"]["y"]) + float(event["box"]["h"]) / 2.0
                            dx = (float(cx) / width) - ex
                            dy = (float(cy) / height) - ey
                            if math.hypot(dx, dy) <= EVENT_DISTANCE:
                                match = event
                                break

                        if match is None:
                            event_number += 1
                            event_id = f"ETLE-2026-{event_number:04d}"
                            snapshot_name = f"{event_id}.jpg"
                            snapshot_path = SNAPSHOT_DIR / snapshot_name
                            cv2.imwrite(
                                str(snapshot_path),
                                frame,
                                [int(cv2.IMWRITE_JPEG_QUALITY), 86],
                            )
                            match = {
                                "id": event_id,
                                "cameraId": camera["id"],
                                "className": class_name,
                                "vehicleType": VEHICLE_TYPE.get(class_name, "unknown"),
                                "confidence": confidence,
                                "startMs": time_ms,
                                "endMs": time_ms,
                                "box": {
                                    "x": x / width,
                                    "y": y / height,
                                    "w": box_w / width,
                                    "h": box_h / height,
                                },
                                "snapshotAsset": f"assets/demo/snapshots/{snapshot_name}",
                            }
                            events.append(match)
                            all_events.append(match)
                        else:
                            event_id = str(match["id"])
                            match["endMs"] = time_ms
                            if confidence > float(match["confidence"]):
                                match["confidence"] = confidence
                                match["box"] = {
                                    "x": x / width,
                                    "y": y / height,
                                    "w": box_w / width,
                                    "h": box_h / height,
                                }
                                cv2.imwrite(
                                    str(SNAPSHOT_DIR / f"{match['id']}.jpg"),
                                    frame,
                                    [int(cv2.IMWRITE_JPEG_QUALITY), 86],
                                )

                    boxes.append(
                        {
                            "className": class_name,
                            "vehicleType": VEHICLE_TYPE.get(class_name, "unknown"),
                            "confidence": confidence,
                            "x": x / width,
                            "y": y / height,
                            "w": box_w / width,
                            "h": box_h / height,
                            "inRoi": in_roi,
                            "violation": is_violation,
                            "eventId": event_id,
                        }
                    )

            samples.append({"tMs": time_ms, "boxes": boxes})
            frame_index += 1

        cap.release()
        camera_payload: dict[str, object] = {
            "id": camera["id"],
            "name": camera["name"],
            "location": camera["location"],
            "videoAsset": f"assets/videos/{camera['asset_name']}",
            "fps": round(fps, 3),
            "durationMs": duration_ms,
            "width": width,
            "height": height,
            "roi": [[float(x), float(y)] for x, y in roi],
            "samples": samples,
            "events": events,
        }
        if display_crop is not None:
            camera_payload["displayCropTop"] = round(display_crop[0], 6)
            camera_payload["displayCropHeight"] = round(display_crop[1], 6)
            print(
                f"{camera['name']}: crop tampil 16:9 y "
                f"{display_crop[0]:.3f}..{display_crop[0] + display_crop[1]:.3f}"
            )
        cameras.append(camera_payload)
        print(
            f"{camera['name']}: {len(samples)} sampel, "
            f"{len(events)} event pelanggaran, {duration_ms / 1000:.1f} detik"
        )

    payload = {"cameras": cameras, "events": all_events}
    output = DEMO_DIR / "simulation_data.json"
    output.write_text(json.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"Ditulis: {output}")
    print(f"Total pelanggaran: {len(all_events)}")


if __name__ == "__main__":
    main()
