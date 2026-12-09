from PIL import Image

SRC = "Right_Arrow.png"
W, H = 32, 32

img = Image.open(SRC).convert("RGBA")
img = img.resize((W, H), Image.NEAREST)

def is_arrow(r, g, b, a):
    # Transparent-background PNG: arrow = any visible pixel
    return a >= 128
    # Solid-background image instead? Use something like:
    # return (r, g, b) != (255, 255, 255)

with open("arrow.mem", "w") as f:
    for y in range(H):
        row = "".join("1" if is_arrow(*img.getpixel((x, y))) else "0"
                      for x in range(W))
        f.write(row + "\n")