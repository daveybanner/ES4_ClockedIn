# pip install pillow
import sys
from PIL import Image

WIDTH = 92  # confirm this matches your design
COLORS = {"00": (0, 0, 0), "01": (255, 255, 255), "10": (255, 0, 0)}

def to_png():
    px = open("WORRA.mem").read().split()
    height = -(-len(px) // WIDTH)  # round up
    img = Image.new("RGB", (WIDTH, height))
    img.putdata([COLORS[p] for p in px])
    img.save("arrow.png")

def to_mem():
    img = Image.open("ARROWWORRA.png").convert("RGB")
    def nearest(c):
        return min(COLORS, key=lambda k: sum((a - b) ** 2 for a, b in zip(COLORS[k], c)))
    with open("WORRA_new.mem", "w") as f:
        for c in img.getdata():
            f.write(nearest(c) + "\n")

to_mem() if "back" in sys.argv else to_png()