from machine import Pin, ADC
import time
import random
import json
import sys
import select

# Pin declarations
diff_in = [Pin(3, Pin.IN), Pin(4, Pin.IN)]
songs_in = [Pin(38, Pin.IN), Pin(37, Pin.IN)]
FPGA_start = Pin(5, Pin.IN)
beat_strt_out = Pin(6, Pin.OUT)

# Global Variables
MAX_SONGS = 4
hard_songs = ["song0", "song0", "song0", "song0"]
medium_songs = ["song0", "song0", "song0", "song0"]
easy_songs = ["song0", "song0", "song0", "song0"]

def bin_to_dec (two_bit_in):
    result = (2 * two_bit_in[1].value() + two_bit_in[0].value())
    return result

while True:
    # Wait for FPGA to trigger start condition
    while True:
        if FPGA_start.value():
            break
    
    # Randomly select song from selected difficulty
    song_index = bin_to_dec(songs_in)
    selected_song = ""
    if diff_in[1].value():
        selected_song = hard_songs[song_index]
    elif diff_in[0].value():
        selected_song = medium_songs[song_index]
    else:
        selected_song = easy_songs[song_index]
       
    # Give song data to laptop
    print(json.dumps({"song": selected_song}))
    
    # Wait for song to start
    time.sleep(5)
    
    # Give FPGA signal to start
    beat_strt_out = True

    # Start listening for Laptop input
    poll_obj = select.poll()
    poll_obj.register(sys.stdin, select.POLLIN)

    while True:
        if poll_obj.poll(0):
            line = sys.stdin.readline().strip()
            if line:
                try:
                    # Get input from laptop 
                    cmd = json.loads(line)
                    if cmd.get("state") == "done":
                        break
                except ValueError:
                    print(json.dumps({"error": "invalid_json", "raw": line}))
                


