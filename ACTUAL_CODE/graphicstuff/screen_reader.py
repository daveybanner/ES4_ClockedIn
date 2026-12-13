from PIL import Image

FILES = ["main_menu.png", "Difficulty_Screen.png", "85_BPM_screen.png", "100_BPM_screen.png", "120_BPM_screen.png"]   # order = screen number
OUT = "screens.mem"
W, H = 80, 60

lines = []
for name in FILES:
    img = Image.open(name).convert("RGBA")
    if img.size != (W, H):
        raise SystemExit(f"{name} is {img.size}, expected {W}x{H}. Export from Piskel at 1x.")
    corner = img.getpixel((0, 0))
    for y in range(H):
        for x in range(W):
            p = img.getpixel((x, y))
            if corner[3] < 128:          # transparent background
                on = p[3] >= 128
            else:                        # solid background: anything different is "on"
                on = p != corner
            lines.append("1" if on else "0")

# pack two pixels per line: even pixel = left bit, odd pixel = right bit
with open(OUT, "w") as f:
    for i in range(0, len(lines), 2):
        f.write(lines[i] + lines[i + 1] + "\n")

print(f"Wrote {len(lines)//2} lines to {OUT} (expect {W*H*len(FILES)//2})")

# ASCII preview of the first screen
for y in range(H):
    print("".join("#" if lines[y * W + x] == "1" else "." for x in range(W)))