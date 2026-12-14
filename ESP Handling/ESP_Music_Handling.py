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
hard_songs = ["Bad Romance", "Don't Stop 'Til You Get Enough", "Stateside", "TikTok"]
medium_songs = ["I want it that way", "Unwritten", "Crazy in Love", "Pill in Ibiza"]
easy_songs = ["Bad Blood", "BlindingLights", "ByeByeBye", "Umbrella"]

def bin_to_dec (two_bit_in):
    result = (2 * two_bit_in[0].value() + two_bit_in[1].value())
    return result

while True:
    beat_strt_out.off()
    # Wait for FPGA to trigger start condition
    while FPGA_start.value():
        time.sleep_ms(10)
        
    while not FPGA_start.value():
        time.sleep_ms(10)
    # Randomly select song from selected difficulty
    song_index = bin_to_dec(songs_in)
    selected_song = ""
    if diff_in[0].value() == 1:
        selected_song = hard_songs[song_index]
    elif diff_in[1].value() == 1:
        selected_song = medium_songs[song_index]
    else:
        selected_song = easy_songs[song_index]
       
    # Give song data to laptop
    print(json.dumps({"song": selected_song}))
    
    # Wait for song to start
    time.sleep(5)
    
    # Give FPGA signal to start
    beat_strt_out.on()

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
                



