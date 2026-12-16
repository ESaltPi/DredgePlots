#!/bin/bash

#12/16/2026
#This script is used to plot a plan of a dredge. The basis of this script was created on Cruise RR2509 by Evan Saltman.

#Usage: bash PlanDredge.sh <dredge number>

#Set Script Path
ScriptPath=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/DredgeScripts
export ScriptPath

#Set Data Path
datapath=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/Data
export datapath


source $ScriptPath/inputDredgeNumber.sh "$1"  #Returns dredge number to plan: $dredge
export dredge
echo "Planning Dredge $dredge"

#Check dependencies
bash $ScriptPath/check_dependencies.sh silent || exit 1  #Checks if dependencies exists. Exits if not.




#Defaults File
defaultsFile=defaults.txt
replacedefaults=1
if [ ! -f "$defaultsFile" ] || [ "$replacedefaults" -eq 1 ]; then   #If defaults do not exist OR replace=1, then write defaults. Else continue
cat << EOF > "$defaultsFile"
#Default values for Dredge Planning
#Created $(date "+%Y-%m-%d %H:%M:%S")

extractcharacter=',' #set csv extract character here
plan_file="Data/DredgeLocations/DredgePlan.csv"   #Planned dredge locations
bathymetry_file="Data/Bathymetry/Chain25m_blend.grd"  #bathymetry file for dredge planning. Change depending on location of cruise.

#Published Grids
grid_01m=@earth_relief_01m       #supplied earth relief
grid_30s=@earth_relief_30s       #supplied earth relief
EOF
fi

#export $(xargs < $defaultsFile)  #Get all variables in the defaults file
set -a
source "$defaultsFile"
set +a

bash $ScriptPath/checkDredgeExist.sh || exit 1 #Checks if dredge plan file exists. Exits if not.





echo "Extracting Plot information"
dredgeline=$(echo "$dredge + 1" | bc)

sed -n "${dredgeline}p" "$plan_file" > dredgeinfo_${dredge}.txt

dredgeID=$(awk -F$extractcharacter '{print $2}' dredgeinfo_${dredge}.txt)

plotName="RR2509_Chain_05_DredgePlan_${dredge}-${dredgeID}"

echo $plotName


format=ps,pdf,png
options=A,E720,I+m0.1i
ps=$name.$format



gmt begin $name $format $options -C
echo Drawing "$ps"

# Delete any existing gmt.conf file
if [ -e gmt.conf ]; then
  echo Deleting gmt.conf...
  /bin/rm gmt.conf
fi
#
# Set temporary GMT defaults
echo Setting temporary GMT defaults...
gmt set PROJ_LENGTH_UNIT inch
gmt set PS_MEDIA archA
gmt set FONT_ANNOT_PRIMARY 8,Helvetica,black
gmt set FONT_ANNOT_SECONDARY 8,Helvetica,black
gmt set FONT_LABEL 12,Helvetica,black
gmt set FONT_TITLE 10,Helvetica,black
gmt set PS_PAGE_ORIENTATION PORTRAIT
gmt set COLOR_BACKGROUND black
gmt set COLOR_FOREGROUND white
gmt set COLOR_NAN white
gmt set FORMAT_GEO_MAP ddd.xx
gmt set MAP_FRAME_WIDTH 3p
gmt set MAP_ANNOT_OFFSET_PRIMARY 5p



#Calculate heading of dredge (inputs are start and endpoints (both long, lat))
dredgeheading=$(awk -F$extractcharacter '{print $3, $6, $9, $12}' dredgeinfo_${dredge}.txt | gmt mapproject -Af+v | awk '{print $5}')


#find start and end of dredge, and convert to different formatting
awk -F$extractcharacter '{print $3, $6}' dredgeinfo.txt > dredgeST_${dredge}.txt
awk -F$extractcharacter '{print $9, $12}' dredgeinfo_${dredge}.txt > dredgeEND_${dredge}.txt
cat dredgeST_${dredge}.txt dredgeEND_${dredge}.txt > dredgeline_${dredge}.txt


#find dredge midpoint and append heading to point.
#awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' dredgeinfo_${dredge}.txt > dredgemidpoint_${dredge}.txt      #doesnt work perfectly (floating point error)
gmt spatial dredgeline_${dredge}.txt -Qk | awk '{print $1, $2}' > dredgemidpoint_${dredge}.txt   #$3 is the length of the line
paste dredgemidpoint_${dredge}.txt <(echo "$dredgeheading") > dredgetri_${dredge}.txt

#determining small map boundaries: -Rw/e/s/n
region2=$(awk '{print $1-0.05, $1+0.05, $2-0.045, $2+0.045}' dredgemidpoint_${dredge}.txt | awk '{print $1"/"$2"/"$3"/"$4}')
region3=$(awk '{print $1-0.0075, $1+0.0075, $2-0.007, $2+0.007}' dredgemidpoint_${dredge}.txt | awk '{print $1"/"$2"/"$3"/"$4}')
#^Should redo at somepoint with some gmt info -Ir_e0.01. Also want to use plot re-sizer.





