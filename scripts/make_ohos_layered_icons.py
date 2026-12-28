from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "scripts/app_icon_source.png"
APP_MEDIA = ROOT / "ohos/AppScope/resources/base/media"
ENTRY_MEDIA = ROOT / "ohos/entry/src/main/resources/base/media"
TEST_MEDIA = ROOT / "ohos/entry/src/ohosTest/resources/base/media"
SIZE = 1024
BG_COLOR = (255, 255, 255)


def crop_to_content(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    alpha = rgba.getchannel("A")
    bbox = alpha.point(lambda a: 255 if a > 8 else 0).getbbox()
    return rgba.crop(bbox) if bbox else rgba


def fit_centered(image: Image.Image, canvas_size: int, ratio: float) -> Image.Image:
    target = int(canvas_size * ratio)
    scale = target / max(image.size)
    new_size = (round(image.width * scale), round(image.height * scale))
    resized = image.resize(new_size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    offset = ((canvas_size - new_size[0]) // 2, (canvas_size - new_size[1]) // 2)
    canvas.alpha_composite(resized, offset)
    return canvas


def write_layered_json(directory: Path) -> None:
    payload = {
        "layered-image": {
            "background": "$media:background",
            "foreground": "$media:foreground",
        }
    }
    (directory / "layered_image.json").write_text(
        json.dumps(payload, indent=2) + "\n",
        encoding="utf-8",
    )


def main() -> None:
    cropped = crop_to_content(Image.open(SRC))

    background = Image.new("RGB", (SIZE, SIZE), BG_COLOR)
    foreground = fit_centered(cropped, SIZE, 0.66)
    start_icon = fit_centered(cropped, SIZE, 0.80)

    for directory in (APP_MEDIA, ENTRY_MEDIA):
        directory.mkdir(parents=True, exist_ok=True)
        background.save(directory / "background.png", format="PNG")
        foreground.save(directory / "foreground.png", format="PNG")
        write_layered_json(directory)

    start_icon.save(ENTRY_MEDIA / "icon.png", format="PNG")
    fit_centered(cropped, 192, 0.80).save(APP_MEDIA / "app_icon.png", format="PNG")

    if TEST_MEDIA.exists():
        fit_centered(cropped, 114, 0.80).save(TEST_MEDIA / "icon.png", format="PNG")

    if (ROOT / "scripts/foreground.png").exists():
        foreground.save(ROOT / "scripts/foreground.png", format="PNG")

    outputs = [
        APP_MEDIA / "background.png",
        APP_MEDIA / "foreground.png",
        APP_MEDIA / "app_icon.png",
        ENTRY_MEDIA / "background.png",
        ENTRY_MEDIA / "foreground.png",
        ENTRY_MEDIA / "icon.png",
        TEST_MEDIA / "icon.png",
    ]
    for path in outputs:
        if path.exists():
            im = Image.open(path)
            print(path.relative_to(ROOT), im.size, im.mode)


if __name__ == "__main__":
    main()
