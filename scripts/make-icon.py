#!/usr/bin/env python3
"""生成飞牛应用图标 ICON.PNG（512）与 ICON_256.PNG（256）。"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "package")


def rounded_gradient(size: int) -> Image.Image:
    """竖向渐变圆角方块底色。"""
    top = (30, 64, 175)      # 深蓝
    bottom = (59, 130, 246)  # 亮蓝
    img = Image.new("RGB", (size, size))
    for y in range(size):
        t = y / (size - 1)
        color = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(size):
            img.putpixel((x, y), color)
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    radius = int(size * 0.22)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    rounded = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rounded.paste(img, (0, 0), mask)
    return rounded


def draw_icon(size: int) -> Image.Image:
    img = rounded_gradient(size)
    d = ImageDraw.Draw(img)

    # 白色环形箭头，表示周期性上报
    cx, cy = size * 0.5, size * 0.52
    r = size * 0.27
    width = max(2, int(size * 0.055))
    d.arc([cx - r, cy - r, cx + r, cy + r], start=150, end=390, fill=(255, 255, 255, 255), width=width)
    # 箭头头部（三角形）
    import math
    angle = math.radians(390)
    tip = (cx + r * math.cos(angle), cy + r * math.sin(angle))
    p1 = (tip[0] - size * 0.11 * math.cos(angle - 0.5), tip[1] - size * 0.11 * math.sin(angle - 0.5))
    p2 = (tip[0] - size * 0.11 * math.cos(angle + 0.5), tip[1] - size * 0.11 * math.sin(angle + 0.5))
    d.polygon([tip, p1, p2], fill=(255, 255, 255, 255))

    # 中心 IP 字样
    font_path = "/System/Library/Fonts/Helvetica.ttc"
    font_size = int(size * 0.24)
    try:
        font = ImageFont.truetype(font_path, font_size, index=0)
    except OSError:
        font = ImageFont.load_default()
    text = "IP"
    bbox = d.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text((cx - tw / 2 - bbox[0], cy - th / 2 - bbox[1]), text, font=font, fill=(255, 255, 255, 255))
    return img


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    for size, name in [(512, "ICON.PNG"), (256, "ICON_256.PNG")]:
        icon = draw_icon(size)
        icon.save(os.path.join(OUT_DIR, name), "PNG")
        print(f"wrote package/{name} ({size}x{size})")


if __name__ == "__main__":
    main()
