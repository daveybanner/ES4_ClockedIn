from PIL import Image

SRC = input("Target file name (ommit spaces): ") + ".png"
W, H = 32, 32
THRESH = 60   # how different from the background a pixel must be

img = Image.open(SRC).convert("RGBA")
new_file_name = input("File name for the output (ommit spaces): ") + ".mem"

# Flatten transparency onto white so alpha and solid backgrounds behave the same
bg = Image.new("RGBA", img.size, (255, 255, 255, 255))
img = Image.alpha_composite(bg, img).convert("RGB")

# Smooth downscale for the comparison (preserves thin lines), then threshold
img = img.resize((W, H), Image.LANCZOS)

bgcol = img.getpixel((0, 0))          # assume the top-left corner is background

def diff(p):
    return sum(abs(p[i] - bgcol[i]) for i in range(3))

rows = []
for y in range(H):
    rows.append("".join("1" if diff(img.getpixel((x, y))) > THRESH else "0"
                        for x in range(W)))

# ASCII preview in the terminal
for r in rows:
    print(r.replace("1", "#").replace("0", "."))

with open(new_file_name, "w") as f:
    f.write("\n".join(rows) + "\n")