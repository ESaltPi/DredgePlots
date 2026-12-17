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
projecitonlengthKM=1.5       #length of projection
samplingInterval=10  #Sample spacing in meters
profileHeight=1.5
legendHeight=2.1

#Config for zoomed parts
dredgeProj="m"
dredgeScale="1:40000"
dredgeWidth=6
dredgeHeight=5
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



echo "Extracting Dredge information"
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



#Creating overview CPT file
gridminmax=$(gmt grdinfo $bathymetry_file50m $overview_region -T10)
gmt makecpt -Clapaz $gridminmax -Z -D -H > z_overview_${dredge}.cpt
#gmt grd2cpt $bathymetry_file50m -Clapaz -Z -D -H -T10 > z_overview_${dredge}.cpt


echo " -Creating Overview Bathymetric Map"
gmt basemap -J$overview_Jparam $overview_region -B+n -Xc -Y8.5i
gmt grdview $bathymetry_file50m $overview_region -J$overview_Jparam -Cz_overview_${dredge}.cpt -I+d -Qc
gmt basemap -Bpxa0.5g0.5 -Bpya0.2g0.2 -BNSWE --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal

#adding other dredges
#sed "${dredgenumber}d" $Dredges | awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' | gmt plot -Sx0.05i -W0.2p,black

gmt plot dredgetri_${dredge}.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

# Adding Box Label
echo "$Area: $dredgeID Plan" | gmt text -Dj0.03/0.03 -F+cLT+f8p,black -Gwhite -W0.1p,black

#Will want to calculate point 1.5 km in heading direction from 2nd point to send to bridge. plot with dashed line
AziF=$(gmt mapproject dredgeline_${dredge}.txt -Af | awk 'NR==2 {print $3}')
endpointEND=$(awk '{print $1"/"$2}' dredgeEND_${dredge}.txt)
sed -n '$p' dredgeEND_${dredge}.txt | gmt project -C${endpointEND} -A${AziF} -G${projecitonlengthKM}k -L0/${projecitonlengthKM} -Q | awk '{print $1, $2}' > projectedEndpointsF_${dredge}.txt


echo " -Plotting Zoomed Map"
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
gmt grdview $bathymetry_file25m -Cz_zoom_${dredge}.cpt -I+d -Qc   #Blended Grid
gmt plot projectedEndpointsF_${dredge}.txt -W0.5p,red,-
gmt plot dredgeline_${dredge}.txt -W0.5p,red
gmt plot dredgeline_${dredge}.txt -W0.5p,red -Gwhite -Sc0.05i
gmt plot dredgetri_${dredge}.txt -SkDredgeTriangle/.2i -W0.5p,red -Gwhite

gmt basemap -J$Jparam_dredge $region_dredge -Bpxa.02f.01 -Bpya.02f.01 -BNSWe --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal --MAP_ANNOT_OFFSET_PRIMARY=15p --FONT_LABEL=8p 
gmt basemap -J$Jparam_dredge $region_dredge -Bpxa.02f.01 -Bpya.02f.01 -BNSWe --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal --FORMAT_GEO_MAP=ddd:mm.xx --FONT_LABEL=8p 
gmt basemap -J$Jparam_dredge $region_dredge -LjLB+o0.2+w1k+u --FONT_LABEL=6p

#Add "Plotting colorbar"
offsetCB=$(echo "($dredgeHeight + 0.1)" | bc -l)

gmt colorbar -Cz_zoom_${dredge}.cpt -D+w${dredgeHeight}/0.1i+v+mu -Bxa100f50+l"Bathymetry Depth (m)"+a90 -X${dredgeWidth} -Y0i




echo " -Creating Profile"

gmt sample1d dredgeline_${dredge}.txt -T${samplingInterval}e | gmt mapproject -G+i+a+ue | gmt grdtrack -Af -G$bathymetry_file25m -s+a > profile_${dredge}.txt
cat dredgeST_${dredge}.txt projectedEndpointsF_${dredge}.txt | gmt sample1d -T${samplingInterval}e | gmt mapproject -G+i+a+ue | gmt grdtrack -Af -G$bathymetry_file25m -s+a > profile2_${dredge}.txt

profile_dist_max=$(gmt spatial dredgeline_${dredge}.txt -Qe | awk '{print $3}') # finds full length of line
profile_dist_max2=$(cat dredgeST_${dredge}.txt projectedEndpointsF_${dredge}.txt |gmt spatial -Qe | awk '{print $3}') # finds full length of line


offsetPF=$(echo "-1*($profileHeight + 0.5)" | bc -l)
profileRegion=$(gmt info profile2_${dredge}.txt -i3,4 -I1+r2,100)

gmt basemap $profileRegion -JX${dredgeWidth}/${profileHeight}i -B+n -Xc -Y${offsetPF}i
awk '{print $4, $5}' profile2_${dredge}.txt | gmt plot -W1p,black,-
awk '{print $4, $5}' profile_${dredge}.txt | gmt plot -W1p,black

gmt basemap $profileRegion -JX${dredgeWidth}/${profileHeight}i -Bxa200f100g200+l"Distance along profile (m)" -Bya50f25g100+l"Depth (m)" -BWSne




echo " -Adding Legend"
#setting up variables for legend
read startLon startLat <<< $(cat dredgeST_${dredge}.txt)
read endLon endLat <<< $(cat dredgeEND_${dredge}.txt)
read projLon projLat <<< $(awk 'NR==2 {printf "%.4f %.4f", $1, $2}' "projectedEndpointsF_${dredge}.txt")
startDepth=$(head -n 1 profile_${dredge}.txt | awk '{printf "%.0f", -$5}')
endDepth=$(tail -n 1 profile_${dredge}.txt | awk '{printf "%.0f", -$5}')
profileDist=$(printf "%.0f" "$profile_dist_max")
projheading=$(gmt mapproject dredgeline_${dredge}.txt -Af | awk 'NR==2 {printf "%.1f", $3}')




#echo "This is an unmarked header record not starting with #" > info.txt
cat << EOF > dredgeinfolegend_${dredge}.txt
H 24p,Helvetica Dredge $dredge (Dredge ID: ${dredgeID})
G 0.5l
D 0.1i 1p,black
T Start Lat: $startLat, Start Lon: $startLon
G 1.5l
T End Lat: $endLat, End Lon: $endLon
G 1.5l
T Start Depth: ${startDepth}m, End Depth: ${endDepth}m
G 1.5l
T Track Length: ${profileDist}m
G 1.5l
T Projected Endpoint: Lon=$projLon, Lat=$projLat
G 1.5l
T Heading: ${projheading}\\260
EOF




offset5=$(echo "($overviewHeight + $dredgeHeight + $offsetPF + 5.25)" | bc -l)

gmt basemap -R0/1/0/1 -JX${dredgeWidth}/${legendHeight}i -B0 -Xc -Y${offset5}i
gmt legend dredgeinfolegend_${dredge}.txt -R0/1/0/1 -JX${dredgeWidth}/${legendHeight}i -DjMC+w${dredgeWidth} --FONT_ANNOT_PRIMARY=16p -Vq -Y-0.4i




gmt end show


mv $plotName* DredgePlans



rm -f gmt.conf gmt.history
rm -f dredgeinfo_${dredge}.txt dredgeST_${dredge}.txt dredgeEND_${dredge}.txt dredgeline_${dredge}.txt dredgemidpoint_${dredge}.txt dredgetri_${dredge}.txt
rm -f projectedEndpointsF_${dredge}.txt profile_${dredge}.txt profile2_${dredge}.txt dredgeinfolegend_${dredge}.txt
rm -f z_overview_${dredge}.cpt z_zoom_${dredge}.cpt