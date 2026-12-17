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
└── SupportScripts                      # Folder for supporting scripts
```
