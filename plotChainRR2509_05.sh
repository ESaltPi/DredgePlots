#!/bin/bash
#               GMT EXAMPLE 33
# http://gmt.soest.hawaii.edu/doc/latest/gallery/ex33.html
# Purpose:      Illustrate grdtrack's new cross-track and stacking options
# GMT modules:  makecpt, grdview, text, plot, basemap, inset, legend, coast, grdedit, grdcut, begin
# Unix progs:   cat, rm, if/fi
#


#This file plots a dredge, based off of the number of dredges. Run do_PlotDredges.sh to plot all dredges, otherwise run this file with a number after the .sh to select dredge.
#This if for planning without sentry dives

CPT_FILE=z.cpt

#data
datapath=Data #define the local path

diveGrids=Data/DiveGrids


#XY data
Dredges=$datapath/LocationData/ChainDredges/Chain-DredgePlan.csv

plates=$datapath/Bird2003_PlateBoundaries/pb2002_boundaries.dig


#Published Grids
grid_01m=@earth_relief_01m       #supplied earth relief
grid_30s=@earth_relief_30s       #supplied earth relief

#Chain Bathy
filename1=$datapath/BathyGrids/Chain_Bathy_100m_neg.grd   #PiLAB Bathy
filename2=$datapath/BathyGrids/MGL2411_multibeam.grd
filename3=$datapath/BathyGrids/MGL2502_multibeam.grd
filename4=$datapath/BathyGrids/sismique_ILABSPARC03to10.grd

ComboBathy25=$datapath/BathyGrids/CombinedGrids/Chain25m_blend.grd
ComboBathy50=$datapath/BathyGrids/CombinedGrids/Chain50m_blend.grd


#shiptracks
#dont have yet

#set csv extract character here
extractcharacter=','



echo "Extracting plot information"
#skipping header the easy way
dredgenumber=$(echo "$1 + 1" | bc)
dredgenumber2=$(echo "$2")
#Selecting Dredge
head -n $dredgenumber $Dredges | tail -n 1 > dredgeinfo.txt
#48	2d	-14.6449015	a	a	-1.2770484	a	a	-14.6556957	a	a	-1.2765987	a	a	-5286.132	-5210.472

#get dredge name
dredgename=$(awk -F$extractcharacter '{print $2}' dredgeinfo.txt)
#letter91=$(printf "\\$(printf '%03o' $((96 + $1)))")
#Maybe just use the number next time, at least for Chain


name=RR2509_Chain_05_DredgePlan_${dredgename}

format=ps,pdf,png
options=E720
ps=$name.$format

# Check if showing or not
if [ -z "$3" ]; then
  show=show
else
  show=""
fi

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
gmt set FORMAT_GEO_MAP ddd:mm:ss
#
# Set user defined GMT defaults
echo Setting user defined GMT defaults...
gmt set FORMAT_GEO_MAP ddd.xx
gmt set MAP_FRAME_WIDTH 3p
gmt set MAP_ANNOT_OFFSET_PRIMARY 5p


#echo "Creating Custom Symbol"
#	A long triangle to plot heading.
# Will have a heading parameter, which is called by $1 R
cat << EOF > DredgeTriangleBackup.def
#

N: 1 a
$1 R
-0.25	-0.5	M
0.25	-0.5	D
0		0.5	D
EOF



#Calculate heading of dredge (inputs are start and endpoints (both long, lat))
dredgeheading=$(awk -F$extractcharacter '{print $3, $6, $9, $12}' dredgeinfo.txt | gmt mapproject -Af+v | awk '{print $5}')

#find start and end of dredge, and convert to different formatting
awk -F$extractcharacter '{print $3, $6}' dredgeinfo.txt > dredgeST.txt
awk -F$extractcharacter '{print $9, $12}' dredgeinfo.txt > dredgeEND.txt
cat dredgeST.txt dredgeEND.txt > dredgeline.txt

#find dredge midpoint and append heading to point.
#awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' dredgeinfo.txt > dredgemidpoint.txt      #doesnt work perfectly (floating point error)
gmt spatial dredgeline.txt -Qk | awk '{print $1, $2}' > dredgemidpoint.txt   #$3 is the length of the line
paste dredgemidpoint.txt <(echo "$dredgeheading") > dredgetri.txt

#determining small map boundaries: -Rw/e/s/n
region2=$(awk '{print $1-0.05, $1+0.05, $2-0.045, $2+0.045}' dredgemidpoint.txt | awk '{print $1"/"$2"/"$3"/"$4}')
region3=$(awk '{print $1-0.0075, $1+0.0075, $2-0.007, $2+0.007}' dredgemidpoint.txt | awk '{print $1"/"$2"/"$3"/"$4}')


#trying to check if midpoint is in grid bounds
#bounds=$(gmt grdinfo $filename6 -C)
#echo $bounds

read midX midY <<< $(cat dredgemidpoint.txt)



###


echo ""
echo "Beginning Plot Creation"
echo ""


echo Adding Scales
gmt makecpt -Clapaz -T-7000/-1000/1 -Z -D -H > $CPT_FILE


scale=6i
#Choosing Chain for regional plot
if (( $(echo "$midX <= -12.5 && $midX >= -16.5" | bc -l) )); then  #Selects G1 points
    echo "Dredge is on Chain."
    region1=-16.0/-1.8/-13.0/-0.6+r
    Jparam1=O-16.3/-1.7/76/$scale
    TFName="Chain:"
else
    echo "Your dredge is outside the bounds of this map."
    echo "Please try again."
fi


echo "Creating Bathymetric Map - Overview"
gmt basemap -J$Jparam1 -R$region1 -B+n -Xc -Y8.75i
gmt grdview $filename1 -R$region1 -J$Jparam1 -C$CPT_FILE -I+d -Qc
gmt basemap -Bpxa0.5g0.5 -Bpya0.2g0.2 -BNSWE --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal

#adding other dredges
#sed "${dredgenumber}d" $Dredges | awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' | gmt plot -Sx0.05i -W0.2p,black


gmt plot dredgetri.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

echo Adding Box Label
echo "$TFName $dredgename Plan" > boxlabel.txt

gmt text boxlabel.txt -Dj0.03/0.03 -F+cLT+f8p,black -Gwhite -W0.1p,black




#Zoom 1 parameters
#region2=104.97W/104.94W/4.55S/4.535S
projection=M
Jparam2=$projection$scale



mapheight1=$(gmt mapproject -R$region1 -J$Jparam1 -Wh)
mapheight2=$(gmt mapproject -R$region2 -J$Jparam2 -Wh)
offset2=$(echo "-1*($mapheight1 + $mapheight2)" | bc -l)
#echo "mapheight1: $mapheight1, mapheight2: $mapheight2, offset2: $offset2"

#Creating new CPT for zoomed figure
gridminmax=$(gmt grdinfo $ComboBathy25 -R$region2 -T1)
gmt makecpt -Clapaz $gridminmax -Z -D -H > zoom1.cpt

echo "Creating Bathymetric Map - Zoom 1"
gmt basemap -J$Jparam2 -R$region2 -B+n -Xc -Y${offset2}i

gmt grdview $ComboBathy25 -R$region2 -J$Jparam2 -Czoom1.cpt -I+d -Qc   #Blended Grid

gmt basemap -Bpxa0.02f0.01 -Bpya.02f0.01 -BNSWe --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel --FORMAT_GEO_MAP=ddd:mm.xx
gmt basemap -LjLB+o0.2+w1k+u --FONT_LABEL=6p

gmt plot dredgeline.txt -W0.2p,red
gmt plot dredgeline.txt -W0.2p,red -Gwhite -Sc0.02i
gmt plot dredgetri.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite



echo "Plotting colorbar"
offsetCB=$(echo "($mapheight2 + 0.1)" | bc -l)

gmt colorbar -Czoom1.cpt -D+w${mapheight2}/0.1i+v+mu -Bxa200f100+l"Bathymetry Depth (m)" -X${scale} -Y0i



echo "Creating Profile"
#Endpoints: dredgeline.txt

echo "Sampling Dredge - Shipboard"
gmt sample1d dredgeline.txt -I0.00001 > profile.txt


#echo "Jparam3: $Jparam3,    Region3: $region3"

gmt mapproject profile.txt -J$Jparam2 -R$region3 -G+a+ue > distances_full.txt
awk '{print $3}' distances_full.txt > tmp_dist.txt

echo " - Running grdtrack to get depths"
#gmt grdtrack profile.txt -Afr -G$filename1 > table.txt
gmt grdtrack profile.txt -Afr -G$ComboBathy25 > table.txt

echo " - Combining depth with lat, long, and distance along profile"
paste table.txt tmp_dist.txt > distance.txt

echo " - creating along-line profile plot"
awk '{print $4, $3}' distance.txt > env1.txt



echo "Finding plot parameters"
#profile_dist_max=$(datamash -t' ' max 1 < env2.txt )  #find length of sampled line
profile_dist_max=$(gmt spatial dredgeline.txt -Qe | awk '{print $3}') #also finds full length of line

profile_depth_min=$(echo "$(datamash -t' ' min 2 < env1.txt ) - 50" | bc -l)  #minimum depth
profile_depth_max=$(echo "$(datamash -t' ' max 2 < env1.txt ) + 50" | bc -l)  #maximum depth
profile_region=$(echo "0/${profile_dist_max}/$profile_depth_min/$profile_depth_max")

plotscale=1.5
offsetPF=$(echo "-1*($plotscale + 0.5)" | bc -l)


gmt basemap -R$profile_region -JX${scale}/${plotscale}i -Bxa200f100g200+l"Distance along profile (m)" -Bya50f25g100+l"Depth (m)" -BWSne -Xc -Y${offsetPF}i
gmt plot env1.txt -W1p,black #Shipboard Profile


echo Creating Legend
#setting up variables for legend\
read startLon startLat <<< $(cat dredgeST.txt)
read endLon endLat <<< $(cat dredgeEND.txt)
startDepth=$(head -n 1 env1.txt | awk '{printf "%.0f", -$2}')
endDepth=$(tail -n 1 env1.txt | awk '{printf "%.0f", -$2}')
profileDist=$(printf "%.0f" "$profile_dist_max")

#echo "This is an unmarked header record not starting with #" > info.txt
echo "H 24p,Helvetica Dredge $dredgenumber2 (Dredge ID: $dredgename)" > dredgeinfolegend.txt
echo "G 0.5l" >> dredgeinfolegend.txt
echo "D 0.1i 1p,black" >> dredgeinfolegend.txt
echo "T Start Lat: $startLat, Start Lon: $startLon" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T End Lat: $endLat, End Lon: $endLon" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T Start Depth: ${startDepth}m, End Depth: ${endDepth}m" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T Track Length: ${profileDist}m" >> dredgeinfolegend.txt

offset5=$(echo "($mapheight1 + $mapheight2 + $offsetPF + 5.25)" | bc -l)

gmt basemap -R0/1/0/1 -JX${scale}/1.75i -B0 -Xc -Y${offset5}i
gmt legend dredgeinfolegend.txt -R0/1/0/1 -JX${scale}/1.75i -DjMC+w${scale} --FONT_ANNOT_PRIMARY=16p -Vq -Y-0.25i






gmt end $show

# cleanup
echo Removing excess files...
#general
rm -f gmt.conf gmt.history z.cpt boxlabel.txt DredgeTriangleBackup.def divelist.txt

#dredge parameters
rm -f dredgeline.txt dredgetri.txt dredgemidpoint.txt dredgeST.txt dredgeEND.txt dredgeinfo.txt

#profile parameters
rm -f profile.txt distances_full.txt tmp_dist.txt table.txt distance.txt env1.txt
rm -f profile2.txt distances_full2.txt tmp_dist2.txt table2.txt distance2.txt env2.txt

#Legend
rm -f dredgeinfolegend.txt zoom1.cpt

echo All done!
