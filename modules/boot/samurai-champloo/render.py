from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont


SCALE = 1.5
PAPER = "#ecddc4"
INK = "#261e1b"
SOFT_INK = "#514136"
RED = "#813829"
RULE = "#aa9174"


def position(x, y):
    return round(x * SCALE), round(y * SCALE)


def text(draw, where, value, path, size, color, anchor="lt"):
    font = ImageFont.truetype(str(path), round(size * SCALE))
    draw.text(position(*where), value, fill=color, font=font, anchor=anchor)


def rule(draw, x, y, width, color, thickness=1):
    draw.line([position(x, y), position(x + width, y)], fill=color,
              width=max(1, round(thickness * SCALE)))


def compose(art, mono, serif, destination, title, grub):
    surface = Image.new("RGB", position(1280, 720), PAPER)
    surface.paste(art, position(431, 61))
    draw = ImageDraw.Draw(surface)
    text(draw, (53, 82), "NIXOS", mono, 13, RED)
    text(draw, (49, 203), title, serif / "LiberationSerif-BoldItalic.ttf", 43, INK)
    if grub:
        rule(draw, 53, 307, 64, RED, thickness=3)
        text(draw, (53, 630), "↑ ↓  Navegar   Enter  Confirmar   Esc  Voltar", mono, 11, SOFT_INK)

    rule(draw, 431, 622, 788, RULE)
    text(draw, (431, 640), "Fuji Vermelho", serif / "LiberationSerif-Italic.ttf", 21, INK)
    text(draw, (1176, 646), "Katsushika Hokusai  ·  c. 1830–1832", mono, 13, SOFT_INK, anchor="rt")
    surface.save(destination)


def main():
    source, mono, serif, output = map(Path, sys.argv[1:])
    with Image.open(source) as original:
        art = original.convert("RGB").resize(position(788, 540), Image.Resampling.LANCZOS)
    compose(art, mono, serif, output / "grub.png", "Opções de início", grub=True)
    compose(art, mono, serif, output / "plymouth.png", "Só um instante.", grub=False)

    selected = Image.new("RGB", (490, 75), RED)
    draw = ImageDraw.Draw(selected)
    draw.line(((22, 28), (29, 37), (22, 46)), fill="#fff3de", width=3, joint="curve")
    selected.save(output / "select_c.png")
    Image.new("RGB", (184, 4), RED).save(output / "line.png")
    Image.new("RGB", (620, 4), "#c8af92").save(output / "track.png")


if __name__ == "__main__":
    main()
