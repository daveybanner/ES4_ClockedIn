from PIL import Image

SRC = input("Target file name (ommit spaces): ") + ".png"
new_file_name = input("File name for the output (ommit spaces): ") + "_color.mem"
W, H = 32, 32
THRESH = 60   # same threshold as before

# Flatten transparency onto white, keep the full-resolution copy
src = Image.open(SRC).convert("RGBA")
bg = Image.new("RGBA", src.size, (255, 255, 255, 255))
full = Image.alpha_composite(bg, src).convert("RGB")
bgcol = full.getpixel((0, 0))

def diff(p):
    return sum(abs(p[i] - bgcol[i]) for i in range(3))

def to2bit(v):
    return (v * 3 + 127) // 255

# Mask: same method as before
small = full.resize((W, H), Image.LANCZOS)
mask = [[diff(small.getpixel((x, y))) > THRESH for x in range(W)] for y in range(H)]

# Color: for each output pixel, average only the NON-background source pixels
# in its block, so edge pixels don't get blended with the background color.
sw, sh = full.size
colors = []
for y in range(H):
    row = []
    for x in range(W):
        if not mask[y][x]:
            row.append(0x00)
            continue
        x0, x1 = x * sw // W, max((x + 1) * sw // W, x * sw // W + 1)
        y0, y1 = y * sh // H, max((y + 1) * sh // H, y * sh // H + 1)
        px = [full.getpixel((i, j)) for j in range(y0, y1) for i in range(x0, x1)]
        px = [p for p in px if diff(p) > THRESH] or [small.getpixel((x, y))]
        r = sum(p[0] for p in px) // len(px)
        g = sum(p[1] for p in px) // len(px)
        b = sum(p[2] for p in px) // len(px)
        row.append((to2bit(r) << 4) | (to2bit(g) << 2) | to2bit(b))   # 00RRGGBB
    colors.append(row)

# Bitmask: one binary row per line
with open("arrow.mem", "w") as f:
    for y in range(H):
        f.write("".join("1" if m else "0" for m in mask[y]) + "\n")

# Color map: one hex byte per pixel, row-major
with open(new_file_name, "w") as f:
    for row in colors:
        for c in row:
            f.write(f"{c:02X}\n")

# ASCII preview
for y in range(H):
    print("".join("#" if m else "." for m in mask[y]))