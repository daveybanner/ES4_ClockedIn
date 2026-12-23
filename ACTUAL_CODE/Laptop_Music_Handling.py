"""
Laptop-side companion for the ESP32 song-select script.

Usage:
  python laptop_player.py COM3                 (Windows)
  python laptop_player.py /dev/ttyUSB0         (Linux)
  python laptop_player.py /dev/tty.usbserial-XXXX   (macOS)
"""

import json
import sys
import time
from pathlib import Path

import pygame
import serial

# Universal Variables for files and ESP communication
BAUD = 115200
CWD = Path.cwd()
SONG_DIR = "All Songs (MP3)"
DIFFICULTY_FOLDERS = ("85 BPM final songs", "100 BPM final songs", "120 BPM final songs")
ACK_TIMEOUT_S = 2.0

# Try to find song file in song folders, return directory to song
def find_song_file(title):
    for folder in DIFFICULTY_FOLDERS:
        path = CWD / SONG_DIR / folder / f"{title} FINAL.mp3"
        print(path)
        if path.exists():
            return path
    return None

 
def read_json_line(ser):
    # Return one parsed JSON dict from the ESP32, or None if nothing valid arrived.
    raw = ser.readline()
    if not raw:
        return None
    line = raw.decode("utf-8", errors="replace").strip()
    if not line:
        return None
    try:
        return json.loads(line)
    except ValueError:
        # Boot messages / debug prints from the ESP32 aren't JSON; ignore them
        print(f"[esp32] {line}")
        return None

# Sending JSON file over USB to ESP
def send_json(ser, obj):
    ser.write((json.dumps(obj) + "\n").encode("utf-8"))
    ser.flush()

# Make sure ESP acknowledges recieving message from laptop
def wait_for_ack(ser):
    deadline = time.time() + ACK_TIMEOUT_S
    while time.time() < deadline:
        msg = read_json_line(ser)
        if msg and "ack" in msg:
            print(f"ESP32 ack: {msg}")
            return True
        if msg and "error" in msg:
            print(f"ESP32 error: {msg}")
            return False
    print("Timed out waiting for ack")
    return False


def main():
    # Ensure correct usage of program with COM port
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)

    port = sys.argv[1]
    pygame.mixer.init()

    # Begin Serial communication
    with serial.Serial(port, BAUD, timeout=0.5) as ser:
        print(f"Listening on {port}. Ctrl+C to quit.")
        try:
            while True:
                # 1. Wait for a song title
                msg = read_json_line(ser)
                if not msg or "song" not in msg:
                    continue

                # Print what song was selected for debugging
                title = msg["song"]
                print(f"ESP32 selected: {title}")

                path = find_song_file(title)
                if path is None:
                    print(f"No audio file found for '{title}' in {SONG_DIR}/")
                    # Still release the ESP32 so it doesn't hang waiting for us
                    send_json(ser, {"state": "done"})
                    continue

                # Begin playing the song
                pygame.mixer.music.load(str(path))
                pygame.mixer.music.play()

                # Let the song finish before listening for the next one
                while pygame.mixer.music.get_busy():
                    time.sleep(0.1)
                send_json(ser, {"state": "done"})

                # Print to monitor system
                print("Song finished, waiting for next start...\n")

        except KeyboardInterrupt:
            print("\nStopping.")
        finally:
            pygame.mixer.music.stop()
            pygame.mixer.quit()


if __name__ == "__main__":
    main()