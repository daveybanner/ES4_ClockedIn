"""
Laptop-side companion for the ESP32 song-select script.

Cycle:
  1. Wait for {"song": "<title>"} from the ESP32 over serial
  2. Start playing the matching audio file
  3. Send {"action": "start", "value": true} so the ESP32 raises beat_strt_out
  4. Wait for the ack, let the song finish, then go back to step 1
Stops cleanly on Ctrl+C.

Setup:
  pip install pyserial pygame
  Put audio files in ./songs/ named after the titles (song0.wav, song0.mp3, ...)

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

BAUD = 115200
SONG_DIR = Path("songs")
AUDIO_EXTS = (".wav", ".mp3", ".ogg", ".flac")
ACK_TIMEOUT_S = 2.0
delay = time.timedelta(seconds=5)

def find_song_file(title):
    for ext in AUDIO_EXTS:
        path = SONG_DIR / f"{title}{ext}"
        if path.exists():
            return path
    return None


def read_json_line(ser):
    """Return one parsed JSON dict from the ESP32, or None if nothing valid arrived."""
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


def send_json(ser, obj):
    ser.write((json.dumps(obj) + "\n").encode("utf-8"))
    ser.flush()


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
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)

    port = sys.argv[1]
    pygame.mixer.init()

    with serial.Serial(port, BAUD, timeout=0.5) as ser:
        print(f"Listening on {port}. Ctrl+C to quit.")
        try:
            while True:
                # 1. Wait for a song title
                msg = read_json_line(ser)
                if not msg or "song" not in msg:
                    continue

                title = msg["song"]
                print(f"ESP32 selected: {title}")

                path = find_song_file(title)
                if path is None:
                    print(f"No audio file found for '{title}' in {SONG_DIR}/")
                    # Still release the ESP32 so it doesn't hang waiting for us
                    send_json(ser, {"action": "start", "value": False})
                    wait_for_ack(ser)
                    continue

                # 2. Play the song, 3. then tell the ESP32 to start the beat
                pygame.mixer.music.load(str(path))
                pygame.mixer.music.play()
                time.sleep(delays[title])
                send_json(ser, {"action": "start", "value": True})
                wait_for_ack(ser)

                # 4. Let the song finish before listening for the next one
                while pygame.mixer.music.get_busy():
                    time.sleep(0.1)
                print("Song finished, waiting for next start...\n")

        except KeyboardInterrupt:
            print("\nStopping.")
        finally:
            pygame.mixer.music.stop()
            pygame.mixer.quit()


if __name__ == "__main__":
    main()