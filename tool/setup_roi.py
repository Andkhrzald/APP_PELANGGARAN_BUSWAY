"""Editor poligon ROI manual untuk kamera simulasi PantauBusway."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ROI_DIR = ROOT / "roi"
SLIPI_DISPLAY_ASPECT = 16 / 9
SLIPI_DISPLAY_CENTER_Y = 0.65

CAMERAS: dict[str, dict[str, object]] = {
    "SUDIRMAN": {
        "name": "Kamera Sudirman",
        "video": ROOT / "assets" / "videos" / "sudirman.mp4",
        "roi": ROI_DIR / "sudirman.json",
    },
    "THAMRIN": {
        "name": "Kamera Thamrin",
        "video": ROOT / "assets" / "videos" / "thamrin.mp4",
        "roi": ROI_DIR / "thamrin.json",
    },
    "SLIPI": {
        "name": "Kamera Slipi",
        "video": ROOT / "assets" / "videos" / "slipi.mp4",
        "roi": ROI_DIR / "slipi.json",
        "display_aspect": SLIPI_DISPLAY_ASPECT,
        "display_center_y": SLIPI_DISPLAY_CENTER_Y,
    },
}

MIN_POINTS = 3
MAX_DISPLAY_WIDTH = 1100
MAX_DISPLAY_HEIGHT = 760
FOOTER_HEIGHT = 96


def polygon_area(points: np.ndarray) -> float:
    if len(points) < MIN_POINTS:
        return 0.0
    x = points[:, 0]
    y = points[:, 1]
    return float(abs(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1))) / 2.0)


def read_frame(video_path: Path, frame_index: int) -> np.ndarray:
    cap = cv2.VideoCapture(str(video_path))
    if not cap.isOpened():
        raise SystemExit(f"Gagal membuka video: {video_path}")

    try:
        frame_count = int(cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        if frame_count > 0 and frame_index >= frame_count:
            print(
                f"Peringatan: frame {frame_index} di luar jangkauan "
                f"(0..{frame_count - 1}); memakai frame terakhir."
            )
            frame_index = frame_count - 1
        if frame_index > 0:
            cap.set(cv2.CAP_PROP_POS_FRAMES, frame_index)
        ok, frame = cap.read()
        if not ok or frame is None:
            raise SystemExit(f"Gagal membaca frame {frame_index} dari {video_path}")
        return frame
    finally:
        cap.release()


def display_crop_band(
    frame: np.ndarray, info: dict[str, object]
) -> tuple[float, float] | None:
    aspect = info.get("display_aspect")
    if aspect is None:
        return None
    target_aspect = float(aspect)
    height, width = frame.shape[:2]
    source_aspect = width / height
    if source_aspect >= target_aspect:
        return None
    crop_height = source_aspect / target_aspect
    center_y = float(info.get("display_center_y", 0.5))
    top = min(max(center_y - crop_height / 2.0, 0.0), 1.0 - crop_height)
    return (top, crop_height)


def load_existing_points(path: Path) -> list[tuple[float, float]] | None:
    if not path.exists():
        return None
    try:
        with path.open("r", encoding="utf-8") as file:
            payload = json.load(file)
        points = payload["points"]
        result = [(float(point[0]), float(point[1])) for point in points]
    except (OSError, ValueError, KeyError, TypeError, IndexError):
        print(f"Peringatan: ROI lama tidak dapat dibaca: {path}")
        return None
    if len(result) < MIN_POINTS:
        return None
    if any(not (0.0 <= x <= 1.0 and 0.0 <= y <= 1.0) for x, y in result):
        return None
    if polygon_area(np.asarray(result, dtype=np.float64)) <= 1e-6:
        return None
    return result


def fit_frame(frame: np.ndarray) -> np.ndarray:
    height, width = frame.shape[:2]
    scale = min(1.0, MAX_DISPLAY_WIDTH / width, MAX_DISPLAY_HEIGHT / height)
    if scale >= 1.0:
        return frame
    return cv2.resize(
        frame,
        (max(1, int(round(width * scale))), max(1, int(round(height * scale)))),
        interpolation=cv2.INTER_LINEAR,
    )


def select_roi_interactively(
    frame: np.ndarray,
    existing: list[tuple[float, float]] | None,
    window_title: str,
    crop_band: tuple[float, float] | None = None,
) -> list[list[float]] | None:
    display_frame = fit_frame(frame)
    display_height, display_width = display_frame.shape[:2]
    canvas_height = display_height + FOOTER_HEIGHT
    vertices: list[tuple[int, int]] = []
    hover: tuple[int, int] | None = None
    selected: list[list[float]] | None = None

    existing_pixels: np.ndarray | None = None
    if existing:
        existing_pixels = np.array(
            [
                [int(round(x * display_width)), int(round(y * display_height))]
                for x, y in existing
            ],
            dtype=np.int32,
        )

    def on_mouse(event: int, x: int, y: int, flags: int, param: object) -> None:
        nonlocal hover
        if not (0 <= x < display_width and 0 <= y < display_height):
            hover = None
            return
        hover = (int(x), int(y))
        if event == cv2.EVENT_LBUTTONDOWN:
            point = (int(x), int(y))
            if vertices:
                last_x, last_y = vertices[-1]
                if (point[0] - last_x) ** 2 + (point[1] - last_y) ** 2 < 36:
                    return
            vertices.append(point)

    cv2.namedWindow(window_title, cv2.WINDOW_AUTOSIZE)
    cv2.setMouseCallback(window_title, on_mouse)

    try:
        while True:
            canvas = np.zeros((canvas_height, display_width, 3), dtype=np.uint8)
            canvas[:display_height] = display_frame

            if crop_band is not None:
                band_top = int(round(crop_band[0] * display_height))
                band_bottom = int(
                    round((crop_band[0] + crop_band[1]) * display_height)
                )
                dimmed = canvas.copy()
                if band_top > 0:
                    cv2.rectangle(
                        dimmed,
                        (0, 0),
                        (display_width - 1, band_top - 1),
                        (0, 0, 0),
                        -1,
                    )
                if band_bottom < display_height:
                    cv2.rectangle(
                        dimmed,
                        (0, band_bottom),
                        (display_width - 1, display_height - 1),
                        (0, 0, 0),
                        -1,
                    )
                cv2.addWeighted(dimmed, 0.6, canvas, 0.4, 0, canvas)
                for line_y in (band_top, band_bottom):
                    cv2.line(
                        canvas,
                        (0, line_y),
                        (display_width - 1, line_y),
                        (255, 200, 0),
                        1,
                        cv2.LINE_AA,
                    )
                cv2.putText(
                    canvas,
                    "Panduan area tampil 16:9",
                    (10, max(18, band_top + 20)),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.45,
                    (255, 200, 0),
                    1,
                    cv2.LINE_AA,
                )

            if existing_pixels is not None:
                cv2.polylines(
                    canvas,
                    [existing_pixels.reshape(-1, 1, 2)],
                    True,
                    (0, 165, 255),
                    1,
                    cv2.LINE_AA,
                )

            preview = list(vertices)
            if hover is not None:
                preview.append(hover)
            if len(preview) >= 2:
                preview_array = np.array(preview, dtype=np.int32).reshape(-1, 1, 2)
                if len(preview) >= 3:
                    overlay = canvas.copy()
                    cv2.fillPoly(overlay, [preview_array], (0, 255, 0))
                    cv2.addWeighted(overlay, 0.18, canvas, 0.82, 0, canvas)
                cv2.polylines(
                    canvas,
                    [preview_array],
                    False,
                    (0, 255, 0),
                    2,
                    cv2.LINE_AA,
                )

            for index, point in enumerate(vertices):
                cv2.circle(canvas, point, 4, (0, 0, 255), -1, cv2.LINE_AA)
                cv2.putText(
                    canvas,
                    str(index + 1),
                    (point[0] + 6, max(14, point[1] - 6)),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.45,
                    (0, 255, 255),
                    1,
                    cv2.LINE_AA,
                )

            normalized = (
                np.array(vertices, dtype=np.float64)
                / np.array([display_width, display_height], dtype=np.float64)
                if vertices
                else np.empty((0, 2), dtype=np.float64)
            )
            area = polygon_area(normalized)
            ready = len(vertices) >= MIN_POINTS and area > 1e-6

            footer_top = display_height
            cv2.rectangle(
                canvas,
                (0, footer_top),
                (display_width, canvas_height),
                (20, 20, 20),
                -1,
            )
            font = cv2.FONT_HERSHEY_SIMPLEX
            cv2.putText(
                canvas,
                "Klik kiri: tambah titik | Backspace: hapus titik terakhir | R: reset",
                (10, footer_top + 22),
                font,
                0.5,
                (235, 235, 235),
                1,
                cv2.LINE_AA,
            )
            cv2.putText(
                canvas,
                "Enter/Space: simpan | Esc: batal",
                (10, footer_top + 45),
                font,
                0.5,
                (235, 235, 235),
                1,
                cv2.LINE_AA,
            )
            status = "siap disimpan" if ready else "belum valid (minimal 3 titik)"
            status_color = (0, 220, 0) if ready else (0, 200, 255)
            cv2.putText(
                canvas,
                f"Titik: {len(vertices)} | Area: {area:.3f} | Status: {status}",
                (10, footer_top + 68),
                font,
                0.5,
                status_color,
                1,
                cv2.LINE_AA,
            )
            if existing_pixels is not None:
                cv2.putText(
                    canvas,
                    "Garis oranye = ROI lama (referensi)",
                    (10, footer_top + 88),
                    font,
                    0.45,
                    (0, 165, 255),
                    1,
                    cv2.LINE_AA,
                )

            cv2.imshow(window_title, canvas)
            key = cv2.waitKey(30) & 0xFF

            if key in (13, 10, 32):
                if ready:
                    selected = [
                        [
                            round(float(x) / display_width, 6),
                            round(float(y) / display_height, 6),
                        ]
                        for x, y in vertices
                    ]
                    break
                print("Minimal 3 titik dan area poligon tidak boleh nol.")
            elif key == 27:
                break
            elif key in (8, 127, ord("b"), ord("B")):
                if vertices:
                    vertices.pop()
            elif key in (ord("r"), ord("R")):
                vertices.clear()

            if cv2.getWindowProperty(window_title, cv2.WND_PROP_VISIBLE) < 1:
                break
    finally:
        try:
            cv2.destroyWindow(window_title)
            cv2.waitKey(1)
        except cv2.error:
            pass

    return selected


def draw_preview(frame: np.ndarray, points: list[list[float]]) -> np.ndarray:
    height, width = frame.shape[:2]
    array = np.asarray(points, dtype=np.float32)
    pixels = np.column_stack((array[:, 0] * width, array[:, 1] * height))
    polygon = np.round(pixels).astype(np.int32).reshape(-1, 1, 2)
    canvas = frame.copy()
    overlay = canvas.copy()
    cv2.fillPoly(overlay, [polygon], (0, 255, 0))
    cv2.addWeighted(overlay, 0.2, canvas, 0.8, 0, canvas)
    cv2.polylines(canvas, [polygon], True, (0, 255, 0), 2, cv2.LINE_AA)
    for index, (x, y) in enumerate(polygon.reshape(-1, 2), start=1):
        cv2.circle(canvas, (int(x), int(y)), 4, (0, 0, 255), -1, cv2.LINE_AA)
        cv2.putText(
            canvas,
            str(index),
            (int(x) + 6, max(14, int(y) - 6)),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.45,
            (0, 255, 255),
            1,
            cv2.LINE_AA,
        )
    return canvas


def setup_camera(camera_key: str, frame_index: int) -> None:
    info = CAMERAS[camera_key]
    name = str(info["name"])
    video_path = Path(str(info["video"]))
    roi_path = Path(str(info["roi"]))
    if not video_path.exists():
        print(f"Video tidak ditemukan: {video_path}")
        return

    print(f"\n=== {name} ===")
    print(f"Video: {video_path}")
    print(f"Frame acuan: {frame_index}")
    print(
        "Kontrol: klik kiri tambah titik | Backspace hapus titik terakhir | "
        "R reset | Enter/Space simpan | Esc batal"
    )

    frame = read_frame(video_path, frame_index)
    crop_band = display_crop_band(frame, info)
    if crop_band is not None:
        print(
            "Panduan pita tampil 16:9: "
            f"y {crop_band[0]:.3f}..{crop_band[0] + crop_band[1]:.3f} "
            "(bagian gelap tidak terlihat di kartu video)."
        )
    existing = load_existing_points(roi_path)
    if existing is not None:
        print(f"ROI lama ditampilkan sebagai referensi: {roi_path}")

    points = select_roi_interactively(
        frame,
        existing,
        f"Setup ROI - {name}",
        crop_band,
    )
    if points is None:
        print(f"ROI {camera_key} dibatalkan.")
        return

    roi_path.parent.mkdir(parents=True, exist_ok=True)
    try:
        source_label = video_path.relative_to(ROOT).as_posix()
    except ValueError:
        source_label = str(video_path)
    payload: dict[str, object] = {
        "camera": camera_key,
        "source": source_label,
        "frame": frame_index,
        "width": int(frame.shape[1]),
        "height": int(frame.shape[0]),
        "points": points,
    }
    with roi_path.open("w", encoding="utf-8") as file:
        json.dump(payload, file, indent=2)
        file.write("\n")

    preview_path = roi_path.parent / f"preview_{camera_key.lower()}.jpg"
    cv2.imwrite(
        str(preview_path),
        draw_preview(frame, points),
        [int(cv2.IMWRITE_JPEG_QUALITY), 90],
    )
    print(f"ROI disimpan: {roi_path} ({len(points)} titik)")
    print(f"Preview: {preview_path}")
    print("Jalankan ulang `python tool/precompute_yolo_demo.py` agar ROI dipakai aplikasi.")


def list_rois() -> None:
    for camera_key, info in CAMERAS.items():
        video_path = Path(str(info["video"]))
        roi_path = Path(str(info["roi"]))
        status = "ADA" if roi_path.exists() else "BELUM"
        print(f"[{status}] {camera_key}: {roi_path}")
        print(f"        video: {video_path}")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Gambar poligon ROI manual untuk kamera simulasi PantauBusway."
    )
    parser.add_argument(
        "--camera",
        type=str.upper,
        choices=[*sorted(CAMERAS), "ALL"],
        help="Kamera yang diatur: SUDIRMAN, THAMRIN, atau SLIPI (atau ALL).",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="Atur ketiga kamera secara berurutan.",
    )
    parser.add_argument(
        "--frame",
        type=int,
        default=0,
        help="Index frame acuan, 0-based. Default: 0.",
    )
    parser.add_argument(
        "--list",
        action="store_true",
        help="Tampilkan status file ROI tanpa membuka editor.",
    )
    args = parser.parse_args()
    if not args.list and not args.all and args.camera is None:
        parser.error("Gunakan --camera SUDIRMAN/THAMRIN/SLIPI, --all, atau --list.")
    return args


def main() -> None:
    args = parse_args()
    if args.list:
        list_rois()
        return

    if args.all or args.camera == "ALL":
        camera_keys = list(CAMERAS)
    else:
        camera_keys = [str(args.camera)]

    for camera_key in camera_keys:
        setup_camera(camera_key, args.frame)


if __name__ == "__main__":
    main()
