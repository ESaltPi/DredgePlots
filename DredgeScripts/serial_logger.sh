#!/bin/bash

# Set serial device and baud rate
DEVICE="/dev/ttyUSB0"
BAUD="4800"
DURATION="15s"  # Logging duration
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Configure the serial port
#sudo stty -F "$DEVICE" "$BAUD" raw -echo -echoe -echok -echoctl -echoke
stty -F "$DEVICE" "$BAUD" raw -echo -echoe -echok -echoctl -echoke
#sudo stty -F /dev/ttyUSB0 4800 raw -echo -echoe -echok -echoctl -echoke

#View Serial Data Live:
#minicom -b 4800 -D /dev/ttyUSB0

# Create a temporary file to store raw data
RAW_LOG="raw_serial_$TIMESTAMP.txt"

echo "Logging raw data from $DEVICE for $DURATION..."
sudo timeout "$DURATION" cat "$DEVICE" > "$RAW_LOG"

echo "Splitting data by callsign..."

# Read each line and split by callsign
while IFS= read -r line; do
    # Extract callsign using grep-compatible pattern
    CALLSIGN=$(echo "$line" | grep -o '\$[A-Z]\+')
    if [ -n "$CALLSIGN" ]; then
        echo "$line" >> "${CALLSIGN}_${TIMESTAMP}.csv"
    fi
done < "$RAW_LOG"


echo "Done. Raw log: $RAW_LOG"
#echo "Separated logs: $(ls *_${TIMESTAMP}.txt | tr '\n' ' ')"




#$GPVTG,157.88,T,166.90,M,12.6,N,23.3,K,D*2A
#  $2=COG, $6=SOG

#$GPGLL,0901.182173,N,02121.023504,W,102732.39,A,D*77
#  $2=LAT, $6=LON (both in weird format)
