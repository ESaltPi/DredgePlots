#!/bin/bash

#12/16/2026
#Script to setup directories


mkdir -p DredgePlans
mkdir -p DredgeProducts

mkdir -p Data
mkdir -p Data/Accelerometer
mkdir -p Data/Bathymetry
mkdir -p Data/DredgeLocations
mkdir -p Data/MAPR
mkdir -p Data/SerialData
mkdir -p Data/Shiptrack
mkdir -p Data/USBL

cat << 'EOF' > README_Data.md
## 📁 Repository Structure

```text
This is a readme file for the Data directory. This directory contains all of the data used in this project, including bathymetry, dredge locations, and other relevant information.
You will have to manually copy some data into these directories from the ship sci-share server.

Here is the directory structure
.
├── Data                                # Folder for all data files
│   ├── Accelerometer                   # Folder for accelerometer .DAT files
│   ├── Bathymetry                      # Folder for bathymetry data. Preferably some type of netCDF grid.
│   ├── DredgeLocations                 # Folder for dredge locations with .csv planning files and any post-processing files
│   ├── MAPR                            # Folder for MAPR data in .csv format
│   ├── SerialData                      # Folder for serial data from the ship. See serial_logger.sh
│   ├── Shiptrack                       # Folder for ship track data, in form of <cruise?_met_metacq_wicor-<date>.txt, from ship data acquisition system.
│   └── USBL                            # Folder for USBL data. Possibly in the form of PSONLLD_<date_time>.txt
├── DredgePlans                         # Folder for dredge plan images
├── DredgeProducts                      # Folder for dredge product images
└── DredgeScripts                      # Folder for supporting dredge scripts
```
EOF



#Create an example dredge plan spreadsheet. Depths are not necesary
if [ ! -f Data/DredgeLocations/DredgePlan.csv ]; then
    echo "Creating DredgePlan.csv"
    mkdir -p Data/DredgeLocations
cat << 'EOF' > Data/DredgeLocations/DredgePlan.csv
Dredge,ID,Lon1,Lat1,Lon2,Lat2,Depth1,Depth2
1,1a,-14.6174,-1.2601,-14.6157,-1.2536,-5143.0596,-4901.0342
EOF
fi


mv README_Data.md Data