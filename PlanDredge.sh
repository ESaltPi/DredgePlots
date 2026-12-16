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

source $ScriptPath/RectangularRegion.sh   #Allows for calling the function rectreg: rectreg proj scale clon clat wid hgt [unit] [bnds]


#Defaults File
defaultsFile=dredgeDefaults.txt
replacedefaults=1
if [ ! -f "$defaultsFile" ] || [ "$replacedefaults" -eq 1 ]; then   #If defaults do not exist OR replace=1, then write defaults. Else continue
cat << EOF > "$defaultsFile"
#Default values for Dredge Planning
#Created $(date "+%Y-%m-%d %H:%M:%S")

extractcharacter=',' #set csv extract character here
plan_file="Data/DredgeLocations/DredgePlan.csv"   #Planned dredge locations

bathymetry_file25m="Data/Bathymetry/Chain25m_blend.grd"  #bathymetry file for dredge planning. Change depending on location of cruise.
bathymetry_file50m="Data/Bathymetry/Chain50m_blend.grd"

#Published Grids
grid_01m=@earth_relief_01m       #supplied earth relief
grid_30s=@earth_relief_30s       #supplied earth relief
EOF
fi


#Config File
configFile=dredgeConfig.txt
replaceConfig=1
if [ ! -f "$configFile" ] || [ "$replaceConfig" -eq 1 ]; then   #If config does not exist OR replace=1, then write config. Else continue
cat << EOF > "$configFile"
#Config file for Dredge Planning
Area="Chain OTF"

#Config for zoomed parts
dredgeProj="m"
dredgeScale="1:40000"
dredgeWidth=6
dredgeHeight=6
dredgeUnit=i
dredgeBnds="-R-360/0/-85/85" #for mercator proj is required


#Config for overview map
overview_region=-R-16.0/-1.8/-13.0/-0.6+r
overview_Jparam=O-16.3/-1.7/76/\${dredgeWidth}i
EOF
fi

#export $(xargs < $configFile)  #Get all variables in the config file
set -a
source "$defaultsFile"
source "$configFile"
set +a

bash $ScriptPath/checkDredgeExist.sh || exit 1 #Checks if dredge plan file exists. Exits if not.



echo "Extracting Plot information"
dredgeline=$(echo "$dredge + 1" | bc)

sed -n "${dredgeline}p" "$plan_file" > dredgeinfo_${dredge}.txt

dredgeID=$(awk -F$extractcharacter '{print $2}' dredgeinfo_${dredge}.txt)

plotName="DredgePlan_${dredge}-${dredgeID}"


format=ps,pdf,png
options=A,E720,I+m0.1i
ps=$plotName.$format

gmt begin $plotName $format $options -C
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
dredgeheading=$(awk -F$extractcharacter '{print $3, $4, $5, $6}' dredgeinfo_${dredge}.txt | gmt mapproject -Af+v | awk '{print $5}')


#find start and end of dredge, and convert to different formatting
awk -F$extractcharacter '{print $3, $4}' dredgeinfo_${dredge}.txt > dredgeST_${dredge}.txt
awk -F$extractcharacter '{print $5, $6}' dredgeinfo_${dredge}.txt > dredgeEND_${dredge}.txt
cat dredgeST_${dredge}.txt dredgeEND_${dredge}.txt > dredgeline_${dredge}.txt


#find dredge midpoint and append heading to point.
#awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' dredgeinfo_${dredge}.txt > dredgemidpoint_${dredge}.txt      #doesnt work perfectly (floating point error)
gmt spatial dredgeline_${dredge}.txt -Qk | awk '{print $1, $2}' > dredgemidpoint_${dredge}.txt   #$3 is the length of the line
paste dredgemidpoint_${dredge}.txt <(echo "$dredgeheading") > dredgetri_${dredge}.txt

#determining small map boundaries: -Rw/e/s/n
#region2=$(awk '{print $1-0.05, $1+0.05, $2-0.045, $2+0.045}' dredgemidpoint_${dredge}.txt | awk '{print $1"/"$2"/"$3"/"$4}')
#region3=$(awk '{print $1-0.0075, $1+0.0075, $2-0.007, $2+0.007}' dredgemidpoint_${dredge}.txt | awk '{print $1"/"$2"/"$3"/"$4}')
#^Should redo at somepoint with some gmt info -Ir_e0.01. Also want to use plot re-sizer.


read midX midY <<< $(cat dredgemidpoint_${dredge}.txt)



echo Adding Scales
gridminmax=$(gmt grdinfo $bathymetry_file50m $overview_region -T10)
gmt makecpt -Clapaz $gridminmax -Z -D -H > z_overview_${dredge}.cpt
#gmt grd2cpt $bathymetry_file50m -Clapaz -Z -D -H -T10 > z_overview_${dredge}.cpt


echo "Creating Bathymetric Map - Overview"
gmt basemap -J$overview_Jparam $overview_region -B+n -Xc -Y8.75i
#gmt grdview $bathymetry_file50m $overview_region -J$overview_Jparam -Cz_overview_${dredge}.cpt -I+d -Qc
gmt basemap -Bpxa0.5g0.5 -Bpya0.2g0.2 -BNSWE --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal

#adding other dredges
#sed "${dredgenumber}d" $Dredges | awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' | gmt plot -Sx0.05i -W0.2p,black

gmt plot dredgetri_${dredge}.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

echo Adding Box Label
echo "$Area: $dredgeID Plan" | gmt text -Dj0.03/0.03 -F+cLT+f8p,black -Gwhite -W0.1p,black







echo "Plotting Zoom"
#Find region and Jparam for dredge plot
region_dredge=$(rectreg "${dredgeProj}" "${dredgeScale}" "${midX}" "${midY}" "${dredgeWidth}" "${dredgeHeight}" "${dredgeUnit}" "${dredgeBnds}")
Jparam_dredge=${dredgeProj}${dredgeScale}

#find offset to plot at below first fig
overviewHeight=$(gmt mapproject $overview_region -J$overview_Jparam -Wh)
#dredge_height=$(gmt mapproject $region_dredge -J$Jparam_dredge -Wh)
offset=$(echo "-1*($overviewHeight + $dredgeHeight)" | bc -l)

#Create cpt file
gridminmax=$(gmt grdinfo $bathymetry_file25m $region_dredge -T1)
gmt makecpt -Clapaz $gridminmax -Z -D -H > z_zoom_${dredge}.cpt
#gmt grd2cpt $bathymetry_file25m -Clapaz -Z -D -H -T1 > z_zoom_${dredge}.cpt


gmt basemap -J$Jparam_dredge $region_dredge -B+n -Xc -Y${offset}i 
#gmt grdview $bathymetry_file25m -Cz_zoom_${dredge}.cpt -I+d -Qc   #Blended Grid

gmt plot dredgeline_${dredge}.txt -W0.2p,red
gmt plot dredgeline_${dredge}.txt -W0.2p,red -Gwhite -Sc0.02i
gmt plot dredgetri_${dredge}.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

gmt basemap -J$Jparam_dredge $region_dredge -Bpxa.02f.01 -Bpya.02f.01 -BNSWe --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal --MAP_ANNOT_OFFSET_PRIMARY=15p --FONT_LABEL=8p 
gmt basemap -J$Jparam_dredge $region_dredge -Bpxa.02f.01 -Bpya.02f.01 -BNSWe --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal --FORMAT_GEO_MAP=ddd:mm.xx --FONT_LABEL=8p 
gmt basemap -J$Jparam_dredge $region_dredge -LjLB+o0.2+w1k+u --FONT_LABEL=6p

echo "Plotting colorbar"
offsetCB=$(echo "($dredgeHeight + 0.1)" | bc -l)

gmt colorbar -Cz_zoom_${dredge}.cpt -D+w${dredgeHeight}/0.1i+v+mu -Bxa200f100+l"Bathymetry Depth (m)" -X${dredgeWidth} -Y0i





#Will want to calculate point 1.5 km in heading direction from 2nd point to send to bridge. plot with dashed line

gmt end show

rm -f dredgeinfo_${dredge}.txt dredgeST_${dredge}.txt dredgeEND_${dredge}.txt dredgeline_${dredge}.txt dredgemidpoint_${dredge}.txt dredgetri_${dredge}.txt
rm -f z_overview_${dredge}.cpt z_zoom_${dredge}.cpt