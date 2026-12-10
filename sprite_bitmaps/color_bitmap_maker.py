# Converts .png to .mem for use in FPGA
# Format used for .mem: (6 bit color): IIRRGGBB where II used to indicate if the bit should be drawn or not (indicates transparency)
# II code: 00 = draw 01 = don't draw
from PIL import Image

SRC = input("Input file name (ommit spaces): ")
new_filename = input("Output file name (ommit spaces): ") + ".mem"

#W, H = 32, 32
THRESH = 60
target_inches = 2.5
PPI = 37

HIDE = 0x40   # 01xxxxxx = don't display

src = Image.open(SRC).convert("RGBA")

W = round(target_inches * PPI)
H = round(target_inches * PPI)

print(f"Output size: {W} x {H} ({W * H} bytes)")

bg = Image.new("RGBA", src.size, (255, 255, 255, 255))
full = Image.alpha_composite(bg, src).convert("RGB")
bgcol = full.getpixel((0, 0))

def diff(p):
    return sum(abs(p[i] - bgcol[i]) for i in range(3))

def to2bit(v):
    return (v * 3 + 127) // 255

small = full.resize((W, H), Image.LANCZOS)
sw, sh = full.size

data = []
for y in range(H):
    for x in range(W):
        if diff(small.getpixel((x, y))) <= THRESH:
            data.append(HIDE)                      # 01000000
            continue
        # average only non-background source pixels in this block
        x0, x1 = x * sw // W, max((x + 1) * sw // W, x * sw // W + 1)
        y0, y1 = y * sh // H, max((y + 1) * sh // H, y * sh // H + 1)
        px = [full.getpixel((i, j)) for j in range(y0, y1) for i in range(x0, x1)]
        px = [p for p in px if diff(p) > THRESH] or [small.getpixel((x, y))]
        r = sum(p[0] for p in px) // len(px)
        g = sum(p[1] for p in px) // len(px)
        b = sum(p[2] for p in px) // len(px)
        data.append((to2bit(r) << 4) | (to2bit(g) << 2) | to2bit(b))   # 00RRGGBB

with open(new_filename, "w") as f:
    for byte in data:
        f.write(f"{byte:02X}\n")

# ASCII preview
for y in range(H):
    print("".join("." if data[y * W + x] & HIDE else "#" for x in range(W)))