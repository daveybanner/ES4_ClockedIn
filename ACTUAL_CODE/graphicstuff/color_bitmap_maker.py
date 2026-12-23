# Converts .png to .mem for use in FPGA
# Format used for .mem: 2-bit code per pixel
#   00 = transparent, 01 = outline, 10 = fill
# Colors are NOT stored; the FPGA picks them when drawing.
from PIL import Image

SRC = input("Input file name (ommit spaces): ")
new_filename = input("Output file name (ommit spaces): ") + ".mem"

W, H = 92, 92
THRESH = 60
OUTLINE_THRESH = 150    # pixels darker than this (sum of R+G+B) count as outline

TRANSPARENT, OUTLINE, FILL = 0, 1, 2

src = Image.open(SRC).convert("RGBA")
bg = Image.new("RGBA", src.size, (255, 255, 255, 255))
full = Image.alpha_composite(bg, src).convert("RGB")
bgcol = full.getpixel((0, 0))

def diff(p):
    return sum(abs(p[i] - bgcol[i]) for i in range(3))

def classify(p):
    if diff(p) <= THRESH:
        return TRANSPARENT
    if sum(p) <= OUTLINE_THRESH:     # dark pixel = black outline
        return OUTLINE
    return FILL

print(f"Output size: {W} x {H} ({W * H} entries)")

small = full.resize((W, H), Image.LANCZOS)

data = []
for y in range(H):
    for x in range(W):
        data.append(classify(small.getpixel((x, y))))

# Flood-fill from the border: anything connected to the outside that is
# not solid outline becomes transparent
from collections import deque

outside = set()
q = deque()
for i in range(W):
    q.append((i, 0)); q.append((i, H - 1))
for j in range(H):
    q.append((0, j)); q.append((W - 1, j))

while q:
    x, y = q.popleft()
    if (x, y) in outside or not (0 <= x < W and 0 <= y < H):
        continue
    if data[y * W + x] == OUTLINE:
        continue                      # outline blocks the flood
    outside.add((x, y))
    q.extend([(x+1, y), (x-1, y), (x, y+1), (x, y-1)])

for (x, y) in outside:
    data[y * W + x] = TRANSPARENT

with open(new_filename, "w") as f:
    for code in data:
        f.write(f"{code:02b}\n")

# ASCII preview: . = transparent, # = outline, o = fill
chars = {TRANSPARENT: ".", OUTLINE: "#", FILL: "o"}
for y in range(H):
    print("".join(chars[data[y * W + x]] for x in range(W)))