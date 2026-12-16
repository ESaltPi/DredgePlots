#!/bin/bash
#               GMT EXAMPLE 33
# http://gmt.soest.hawaii.edu/doc/latest/gallery/ex33.html
# Purpose:      Illustrate grdtrack's new cross-track and stacking options
# GMT modules:  makecpt, grdview, text, plot, basemap, inset, legend, coast, grdedit, grdcut, begin
# Unix progs:   cat, rm, if/fi
#


#This file plots a dredge, based off of the number of dredges. Run do_PlotDredges.sh to plot all dredges, otherwise run this file with a number after the .sh to select dredge.

CPT_FILE=z.cpt

#data
datapath=Data #define the local path

diveGrids=Data/DiveGrids


#XY data
Dredges=$datapath/LocationData/ChainDredges/Chain_DredgeLocations_RR2509.xlsx

plates=$datapath/Bird2003_PlateBoundaries/pb2002_boundaries.dig


#Published Grids
grid_01m=@earth_relief_01m       #supplied earth releif
grid_30s=@earth_relief_30s       #supplied earth releif

#Chain Bathy
filename1=$datapath/BathyGrids/Chain_Bathy_100m_neg.grd   #PiLAB Bathy
filename2=$datapath/BathyGrids/MGL2411_multibeam.grd
filename3=$datapath/BathyGrids/MGL2502_multibeam.grd
filename4=$datapath/BathyGrids/sismique_ILABSPARC03to10.grd

ComboBathy25=$datapath/BathyGrids/CombinedGrids/Chain25m_blend.grd
ComboBathy50=$datapath/BathyGrids/CombinedGrids/Chain50m_blend.grd



#Converting from .xlsx to .csv
#xlsx2csv -d ";" $Dredges DredgeRAW.csv
xlsx2csv -d ";" "$Dredges" | awk '!/^;*$/ {print}' > DredgeRAW.csv


echo "Extracting plot information"
#skipping header the easy way
dredgenumber=$(echo "$1" | bc)
dredgeRow=$(echo "$dredgenumber + 3" | bc)


#Selecting Dredge
head -n $dredgeRow DredgeRAW.csv | tail -n 1 > dredgeinfo.txt

#get dredge name
dredgename=$(awk -F';' '{print substr($1,8)}' dredgeinfo.txt)



name=RR2509_Chain_07_Dredge_${dredgename}

format=ps,pdf,png
options=E720
ps=$name.$format

# Check if showing or not
if [ -z "$2" ]; then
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



#Getting more dredge info for USBL:
bash USBLextract.sh $dredgeRow   #Outputs USBLDredgeLocation.txt

#Getting more dredge info for the Winch:
bash Winchextract.sh $dredgeRow   #Outputs Winch_results.txt (wire out, speed, tension, date, time)

#Getting more dredge info for the MAPR:
bash MAPRextract.sh $dredgeRow   #Outputs MAPR_results.txt (Depth, date, time)

#Getting more dredge info for the Accelerometer:
bash Accelerometerextract.sh $dredgeRow   #accelerometer_results.txt: Date, time, Temp, Depth, X, Y, Z, EAL, roll

#Extract Camembert: gives 2 cpts and 2 wedge plots
radius=0.4
radius_dif=0.2
radius_max=$(echo "$radius + $radius_dif" | bc -l)
bash CamembertextractWT.sh $radius $radius_dif ORIGINAL $dredgenumber
bash CamembertextractSN.sh $radius $radius_dif ORIGINAL $dredgenumber


#Calculate heading of dredge (inputs are start and endpoints (both long, lat))
dredgeheading=$(awk -F';' '{print $14, $13, $20, $19}' dredgeinfo.txt | gmt mapproject -Af+v | awk '{print $5}')

#find start and end of dredge, and convert to different formatting
cat <(awk -F';' '{print $14, $13}' dredgeinfo.txt) <(awk -F';' '{print $20, $19}' dredgeinfo.txt) > dredgeline.txt

#find dredge midpoint and append heading to point.
#awk -F, '{mid_lon=($1+$3)/2; mid_lat=($2+$4)/2; print mid_lon, mid_lat}' dredgeinfo.txt > dredgemidpoint.txt      #doesnt work perfectly (floating point error)
gmt spatial dredgeline.txt -Qk | awk '{print $1, $2}' > dredgemidpoint.txt   #$3 is the length of the line
paste dredgemidpoint.txt <(echo "$dredgeheading") > dredgetri.txt

#determining small map boundaries: -Rw/e/s/n
region2=$(awk '{print $1-0.05, $1+0.05, $2-0.03, $2+0.03}' dredgemidpoint.txt | awk '{print $1"/"$2"/"$3"/"$4}')



#reset USBL data to proper region (removes points outside area)
gmt select USBLDredgeLocation_depth_DT.txt -R$region2 > tmp.txt && mv tmp.txt USBLDredgeLocation_depth_DT.txt
gmt select USBLDredgeLocation_depth.txt -R$region2 > tmp.txt && mv tmp.txt USBLDredgeLocation_depth.txt
gmt select USBLDredgeLocation.txt -R$region2 > tmp.txt && mv tmp.txt USBLDredgeLocation.txt





###


echo ""
echo "Beginning Plot Creation"
echo ""


echo Adding Scales
gmt makecpt -Clapaz -T-7000/-1000/1 -Z -D -H > $CPT_FILE


scale=6i
startheight=8.75
read midX midY <<< $(cat dredgemidpoint.txt)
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
gmt basemap -J$Jparam1 -R$region1 -B+n -Xc -Y${startheight}i

gmt grdview $filename1 -R$region1 -J$Jparam1 -C$CPT_FILE -I+d -Qc

#adding other dredges
sed "${dredgeRow}d" DredgeRAW.csv | awk -F';' '{mid_lon=($14+$20)/2; mid_lat=($13+$19)/2; print mid_lon, mid_lat}' | gmt plot -Sx0.05i -W0.2p,black

gmt plot dredgetri.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

gmt basemap -Bpxa0.5g0.5 -Bpya0.2g0.2 -BNSWE --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel,lon_horizontal

echo Adding Box Label
echo "$TFName $dredgename" > boxlabel.txt
#echo "D$dredgename" > boxlabel.txt

gmt text boxlabel.txt -Dj0.05/0.05 -F+cLT+f10p,black -Gwhite -W0.1p,black




#Zoom 1 parameters
projection=M
Jparam2=$projection$scale


mapheight1=$(gmt mapproject -R$region1 -J$Jparam1 -Wh)
mapheight2=$(gmt mapproject -R$region2 -J$Jparam2 -Wh)
offset_zoom=$(echo "-1*($mapheight1 + $mapheight2)" | bc -l)

#Creating new CPT for zoomed figure
gridminmax=$(gmt grdinfo $ComboBathy25 -R$region2 -T1)
gmt makecpt -Clapaz $gridminmax -Z -D -H > zoom1.cpt

echo "Creating Bathymetric Map - Zoom 1"
gmt basemap -J$Jparam2 -R$region2 -B+n -Xc -Y${offset_zoom}i

gmt grdview $ComboBathy25 -R$region2 -J$Jparam2 -Czoom1.cpt -I+d -Qc   #Blended Grid

#add USBL data
gmt plot USBLDredgeLocation.txt -W0.1p,orange
head -n 1 USBLDredgeLocation.txt | gmt plot -W0.15p,orange -Gwhite -Sc0.015i
tail -n 1 USBLDredgeLocation.txt | gmt plot -W0.15p,orange -Gwhite -Sc0.015i

#add ship track
gmt plot dredgeline.txt -W0.2p,red
gmt plot dredgeline.txt -W0.2p,red -Gwhite -Sc0.02i
gmt plot dredgetri.txt -SkDredgeTriangle/.1i -W0.2p,red -Gwhite

gmt basemap -Bpxa0.02f0.01 -Bpya.02f0.01 -BNSWe --FONT_LABEL=8p --MAP_ANNOT_OBLIQUE=lat_parallel
gmt basemap -LjLT+o0.2+w1k+u --FONT_LABEL=6p

#adding small legend
cat << EOF > MapLegend.txt
S 0.15i - 0.2i red 0.7p,red 0.4i Ship Track
G 0.75l
S 0.15i - 0.2i orange 0.7p,orange 0.4i USBL Track
EOF
gmt legend MapLegend.txt -DjRB+o0.05i/0.05i -F+p0.5p


echo "Plotting Camembert"
gmt basemap -JX1i/2i -R-1/1/-1/2.5 -B+n   #NSEW -Bxa0.5 -Byz0.5 

#WT%
#Longitude — Latitude — cpt code —  Radius — StartAngle — EndAngle
awk '{print 0,0, $3, $4, $5, $6}' pie_chart.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sw -Cpie.cpt -Vq

#Longitude — Latitude — cpt code — Min Radius — StartAngle — EndAngle — Max Radius
awk '{print 0,0, $3, $4, $5, $6, $7}' pie_chart_def.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sw+i -Cdeform.cpt -Vq

#Plot black circles
awk '{print 0, 0}' pie_chart.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sc${radius}i -W0.1p,black 
awk '{print 0, 0}' pie_chart.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sc${radius_max}i -W0.1p,black

#Sample %
#Longitude — Latitude — cpt code —  Radius — StartAngle — EndAngle
awk '{print 0,1.5, $3, $4, $5, $6}' pie_chart_SN.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sw -Cpie.cpt -Vq

#Longitude — Latitude — cpt code — Min Radius — StartAngle — EndAngle — Max Radius
awk '{print 0,1.5, $3, $4, $5, $6, $7}' pie_chart_def_SN.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sw+i -Cdeform.cpt -Vq

#Plot black circles
awk '{print 0, 1.5}' pie_chart.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sc${radius}i -W0.1p,black 
awk '{print 0, 1.5}' pie_chart.txt | gmt plot -JX1i/2i -R-1/1/-1/2.5 -Sc${radius_max}i -W0.1p,black


gmt text -JX1i/2i -R-1/1/-1/2.5 -F+f10p -D0/0 -Vq << EOF
0 0 WT%
0 1.5 SN%
EOF




echo "Plotting colorbar"
offsetCB=$(echo "($mapheight2 + 0.1)" | bc -l)
gmt colorbar -Czoom1.cpt -D+w${mapheight2}/0.1i+v+mu -Bxa200f100+l"Bathymetry Depth (m)" -X${scale} -Y0i





echo "Creating Depth-Time Profile"
#Endpoints: dredgeline.txt OR USBL_Line.txt

#What to add: Time v depth plot
  #winch wire out
  #mapr depth
  #accelerometer depth = seafloor1
  #usbl internal depth 
  #usbl sample depth = seafloor2


gmt makecpt -Cpaired -T1/13/1 -Fr -H > paired.cpt
#awk 'NR==1 {print $2}' paired.cpt 




#winch Wire:
echo " - Extracting: Winch"
#bash Winchextract.sh $dredgeRow   #Outputs Winch_results.txt (dateTtime, wire out, speed, tension, SOG)
awk '$2<-1000 {print $1, $2}' Winch_results.txt > winch_wire.txt
winchcolor=$(awk 'NR==12 {print $2}' paired.cpt )
#gmt plot winch_wire.txt -W0.5p,brown





#MAPR depth
echo " - Extracting: MAPR Depth"
#Outputs MAPR_results.txt (dateTtime, Depth)
MAPRcolor=$(awk 'NR==2 {print $2}' paired.cpt)
if [ -s "MAPR_results.txt" ]; then
  # File exists and is not empty
  echo "MAPR file exists and is not empty."
  # gmt plot MAPR_results.txt -W0.5p,$MAPRcolor
elif [ -f "MAPR_results.txt" ]; then
  # File exists but is empty
  echo "MAPR file exists but is empty."
else
  # File does not exist
  echo "MAPR file does not exist."
fi


#accelerometer depth = seafloor1
echo " - Extracting: Accelerometer Depth"
#Output: accelerometer_results_dt.txt: DateTtime, Temp, Depth, X, Y, Z, EAL, roll
accelcolor=$(awk 'NR==4 {print $2}' paired.cpt)
if [ -s "accelerometer_results_dt.txt" ]; then
  # File exists and is not empty
  awk '{print $1, -$3}' accelerometer_results_dt.txt > accelerometer_depth.txt
  #head -n 1 accelerometer_depth.txt
elif [ -f "accelerometer_results_dt.txt" ]; then
  # File exists but is empty
  echo "Accelerometer file exists but is empty."
else
  # File does not exist
  echo "Accelerometer file does not exist."
fi
#gmt plot accelerometer_depth.txt -W0.5p,orchid4


#usbl internal depth 
echo " - Extracting: internal USBL depth"
awk '{print $4, $3}' USBLDredgeLocation_depth_DT.txt > USBL_internal_depth.txt
#head -n 1 USBL_internal_depth.txt
USBLcolor1=$(awk 'NR==5 {print $2}' paired.cpt)

#awk '{print $4, $3}' USBLDredgeLocation_depth_DT.txt | gmt plot -W0.5p,turquoise3   #AKA env_USBL_DT2.txt   -  unsampled usbl depths
#gmt plot USBL_internal_depth.txt -W0.5p,turquoise3




#usbl sample depth = seafloor2
echo " - Extracting: USBL Sample depth"
echo $(head -n 1 USBLDredgeLocation.txt) > USBL_Line.txt
echo $(tail -n 1 USBLDredgeLocation.txt) >> USBL_Line.txt
startPt=$(head -n 1 USBLDredgeLocation.txt | awk '{print $1"/"$2}')

gmt mapproject USBLDredgeLocation_depth_DT.txt -R$region2 -LUSBL_Line.txt | awk '{print $6, $7, $4}'  | \
    gmt mapproject -R$region2 -G${startPt}+i+ue | gmt grdtrack USBLDredgeLocation_depth_DT.txt -Af -G$ComboBathy25 | \
    awk '{print $4, $5}' > USBL_Depth.txt
#head -n 1 USBL_Depth.txt
USBLcolor2=$(awk 'NR==6 {print $2}' paired.cpt)
#gmt plot USBL_Depth.txt -W0.5p,orange 





echo "-Finding plot parameters"
#Choose bounds for Depth-Time plot: time is formatted: YYYY-MM-DDThh:mm:ss

files=""
for f in winch_wire.txt MAPR_results.txt USBL_internal_depth.txt USBL_Depth.txt accelerometer_depth.txt; do
  if [ -s "$f" ]; then  # -s checks if file exists and is not empty
    files="$files $f"
  fi
done

if [ -n "$files" ]; then
  Profile_DepthTime_bounds=$(gmt info $files -I1)
else
  echo "No valid input files found for gmt info."
  Profile_DepthTime_bounds="-2/2/-1/1"
fi

#Profile_DepthTime_bounds=$(gmt info winch_wire.txt MAPR_results.txt USBL_internal_depth.txt USBL_Depth.txt accelerometer_depth.txt -I1)
profile_region_depth_time=$(echo "$Profile_DepthTime_bounds" | awk -F'/' '{print $1 "/" $2 "/" $3-100 "/" $4+100}')
startTime=$(echo "$Profile_DepthTime_bounds" | awk -F'/' '{print $1}')
endTime=$(echo "$Profile_DepthTime_bounds" | awk -F'/' '{print $2}')

plotscale=1.5  #plot height
offsetPF=$(echo "-1*($plotscale + 0.5)" | bc -l)



echo "Plotting Depth-Time"
gmt basemap $profile_region_depth_time -JX${scale}/${plotscale}i -Xc -Y${offsetPF}i -BNWeb -Bpxa30Mf15Mg30M -Bya200f100g200+l"Depth (m)" \
  --FONT_LABEL=10p --MAP_ANNOT_OFFSET=3p --MAP_ANNOT_OFFSET_SECONDARY=8p --FONT_ANNOT_PRIMARY=6p  \
  --FORMAT_DATE_MAP="o dd" --FORMAT_CLOCK_MAP=hh:mm --FORMAT_DATE_MAP=yyyy-mm-dd  #--MAP_TICK_LENGTH=3p

gmt plot winch_wire.txt -W1p,$winchcolor
gmt plot MAPR_results.txt -W1p,$MAPRcolor
gmt plot accelerometer_depth.txt -W0.5p,$accelcolor
gmt plot USBL_internal_depth.txt -W1p,$USBLcolor1
gmt plot USBL_Depth.txt -W1p,$USBLcolor2

gmt basemap $profile_region_depth_time -JX${scale}/${plotscale}i -B0 








echo "Adding Legend"
speedcolor=$(awk 'NR==3 {print $2}' paired.cpt)
tensioncolor=$(awk 'NR==10 {print $2}' paired.cpt)

cat << EOF > ProfileLegend.txt
S 0.1i - 0.1i $MAPRcolor 0.7p,$MAPRcolor 0.25i MAPR Depth
G 0.95l
S 0.1i - 0.1i $USBLcolor1 0.7p,$USBLcolor1 0.25i USBL Internal Depth
G 0.95l
S 0.1i - 0.1i $USBLcolor2 0.7p,$USBLcolor2 0.25i USBL Sampled Depth
G 0.95l
S 0.1i - 0.1i $accelcolor 0.7p,$accelcolor 0.25i Accelerometer Depth
G 0.95l
S 0.1i - 0.1i $winchcolor 0.7p,$winchcolor 0.25i Wire Out
#G 0.95l
D 0.05 0.5p,black
#G 0.95l
S 0.1i - 0.1i $tensioncolor 0.7p,$tensioncolor 0.25i Winch Tension
G 0.95l
S 0.1i - 0.1i $speedcolor 0.7p,$speedcolor 0.25i Ship Speed
#G 0.95l
D 0.05 0.5p,black
#G 0.95l
S 0.1i - 0.1i red 0.7p,red 0.25i Tilt X
G 0.95l
S 0.1i - 0.1i green 0.7p,green 0.25i Tilt Y
G 0.95l
S 0.1i - 0.1i blue 0.7p,blue 0.25i Tilt Z
#G 0.95l
D 0.05 0.5p,black
#G 0.95l
S 0.1i - 0.1i orange 0.7p,orange 0.25i USBL Distance
EOF
gmt legend ProfileLegend.txt -DJRM+o0.1i/0+w1.25i/${plotscale}i -F+gwhite+p1.5p --FONT_ANNOT_PRIMARY=6p







echo "Adding Speed and Tension plot"
  #winch tension
  #Ship speed

echo " - Extracting: Winch Tension"
awk '$4>1000 {print $1, $4}' Winch_results.txt > winch_tension.txt
#head -n 1 winch_tension.txt
#gmt plot winch_tension.txt -W0.5p,goldenrod


speedtensionHeight=1   #plot height
offsetPF2=$(echo "-1*($speedtensionHeight + 0.0)" | bc -l)

minTension_bound=$(echo "$(datamash -t' ' min 2 < winch_tension.txt ) - 2000" | bc -l)
maxTension_bound=$(echo "$(datamash -t' ' max 2 < winch_tension.txt ) + 2000" | bc -l)
tension_region=$(echo "${startTime}/${endTime}/$minTension_bound/$maxTension_bound")
#echo "Tension region: $tension_region"


echo "Plotting Winch Tension"
gmt basemap $tension_region -JX${scale}/${speedtensionHeight}i -Xc -Y${offsetPF2}i -BWtl -Bpxa30Mf15Mg30M -Bya2000f1000+l"Tension (lbs)" \
    --FONT_LABEL=10p --MAP_ANNOT_OFFSET=3p --FONT_ANNOT_PRIMARY=6p --FORMAT_DATE_MAP="o dd" \
    --FORMAT_CLOCK_MAP=hh:mm --FORMAT_DATE_MAP=yyyy-mm-dd 
gmt plot winch_tension.txt -W1p,$tensioncolor
gmt basemap $tension_region -JX${scale}/${speedtensionHeight}i -B0



echo " - Extracting: Ship Speed"
awk '{print $1, $5, NR}' Winch_results.txt > Ship_speed_raw.txt
paste <(awk '{print $1}' Ship_speed_raw.txt) <(awk '{print $3, $2}' Ship_speed_raw.txt | gmt filter1d -Fg10 -E | awk '{print $2}') > Ship_speed.txt
awk '{print $5}' Winch_results.txt > Ship_speed_raw_minmax.txt

speed_min=$(echo "$(datamash -t' ' min 1 < Ship_speed_raw_minmax.txt) - 0.25" | bc -l )
speed_max=$(echo "$(datamash -t' ' max 1 < Ship_speed_raw_minmax.txt) + 0.25" | bc -l )
speed_region="${startTime}/${endTime}/${speed_min}/${speed_max}"

gmt basemap $speed_region -JX${scale}/${speedtensionHeight}i -Xc -Y0i -Bya1f0.5+l"Speed (kts)" -BE \
  --FONT_LABEL=10p --MAP_ANNOT_OFFSET=3p --FONT_ANNOT_PRIMARY=6p 
gmt plot Ship_speed.txt -W1p,$speedcolor
gmt basemap $speed_region -JX${scale}/${speedtensionHeight}i -B0







echo "Adding Tilt XYZ plot"


accelHeight=0.5   #plot height
offsetPF3=$(echo "-1*($accelHeight + 0.0)" | bc -l)

echo " - Extracting: Accelerometer XYZ Data"
#Output: accelerometer_results_dt.txt: DateTtime, Temp, Depth, X, Y, Z, EAL, roll
if [ -s "accelerometer_results_dt.txt" ]; then
  # File exists and is not empty
  awk '{print $1, $4}' accelerometer_results_dt.txt > accelerometer_X.txt
  awk '{print $1, $5}' accelerometer_results_dt.txt > accelerometer_Y.txt
  awk '{print $1, $6}' accelerometer_results_dt.txt > accelerometer_Z.txt

  accelerationXYZ_bounds=$(gmt info -I1 accelerometer_X.txt accelerometer_Y.txt accelerometer_Z.txt)
  accelerationXYZ_region=$(echo "$accelerationXYZ_bounds" | awk -F'/' '{print $1 "/" $2 "/" $3-10 "/" $4+10}')
  accel_min=$(echo "$accelerationXYZ_region" | awk -F'/' '{print $3}')
  accel_max=$(echo "$accelerationXYZ_region" | awk -F'/' '{print $4}')

  accelXYZ_region="${startTime}/${endTime}/${accel_min}/${accel_max}"
else
  # File does not exist
  echo "Accelerometer file does not exist OR is empty."
  accelXYZ_region="${startTime}/${endTime}/-1/1"
fi
#gmt info -I1 accelerometer_X.txt accelerometer_Y.txt accelerometer_Z.txt




#echo $accelXYZ_region
#head -n 1 accelerometer_depth.txt
#accelcolor=$(awk 'NR==4 {print $2}' paired.cpt)



echo "Plotting Acceleration XYZ"
gmt basemap $accelXYZ_region -JX${scale}/${accelHeight}i  -Xc -Y${offsetPF3}i -BWtbr -Bpxa30Mf15Mg30M -Bya50f25g50+l"Tilt (@\260)"+u"@\260" \
    --FONT_LABEL=6p --MAP_ANNOT_OFFSET=3p --FONT_ANNOT_PRIMARY=4p --FORMAT_DATE_MAP="o dd" \
    --FORMAT_CLOCK_MAP=hh:mm --FORMAT_DATE_MAP=yyyy-mm-dd 

gmt plot accelerometer_X.txt -W0.5p,red
gmt plot accelerometer_Y.txt -W0.5p,blue  
gmt plot accelerometer_Z.txt -W0.5p,green

gmt basemap $accelXYZ_region -JX${scale}/${accelHeight}i -B0







echo "Adding USBL Distance-Time plot"

USBLDTHeight=0.5   #plot height
offsetPF4=$(echo "-1*($USBLDTHeight + 0.0)" | bc -l)

#Attempting to create usbl dist v time
gmt mapproject USBLDredgeLocation_depth_DT.txt -R$region2 -LUSBL_Line.txt | awk '{print $6, $7, $4}'  | \
    gmt mapproject -R$region2 -G${startPt}+i+ue > USBL_dist_location_DT.txt  #USBL projected location, distance along track, DateTtime


awk '{print $3, $4}' USBL_dist_location_DT.txt > USBL_DT_dist.txt
USBL_DistTime_bounds=$(gmt info USBL_DT_dist.txt -I1)
endDist=$(echo "$USBL_DistTime_bounds" | awk -F'/' '{print $4+100}')
USBL_region=$(echo "${startTime}/${endTime}/0/$endDist")

gmt basemap $USBL_region -JX${scale}/${USBLDTHeight}i -Xc -Y${offsetPF4}i -BWtlr -Bpxa30Mf15Mg30M -Bya500f100+l"Distance (m)" \
  --FONT_LABEL=6p --MAP_ANNOT_OFFSET=3p --FONT_ANNOT_PRIMARY=4p 
gmt plot USBL_DT_dist.txt -W0.5p,orange


#Replot time below axis
gmt basemap $USBL_region -JX${scale}/${USBLDTHeight}i -BSlrt -Bpxa30Mf15Mg30M \
  --FONT_LABEL=6p --MAP_ANNOT_OFFSET=3p --FONT_ANNOT_PRIMARY=6p  \
  --FORMAT_DATE_MAP="o dd" --FORMAT_CLOCK_MAP=hh:mm --FORMAT_DATE_MAP=yyyy-mm-dd  #--MAP_TICK_LENGTH=3p







echo Creating Legend

#adding ifs for if usbl is empty.
if [ -s "USBLDredgeLocation.txt" ]; then
  # File exists and is not empty
  #setting up variables for legend (based on USBL)
  read startLon startLat <<< $(head -n 1 USBLDredgeLocation.txt)
  read endLon endLat <<< $(tail -n 1 USBLDredgeLocation.txt)
  startLon=$(awk -v val="$startLon" 'BEGIN {printf "%.5f", val}') # Round to 5 decimal places using awk
  startLat=$(awk -v val="$startLat" 'BEGIN {printf "%.5f", val}')
  endLon=$(awk -v val="$endLon" 'BEGIN {printf "%.5f", val}')
  endLat=$(awk -v val="$endLat" 'BEGIN {printf "%.5f", val}')

  startDepth=$(head -n 1 USBL_Depth.txt | awk '{printf "%.0f", -$2}')
  endDepth=$(tail -n 1 USBL_Depth.txt | awk '{printf "%.0f", -$2}')
  maxdist=$(gmt spatial USBL_Line.txt -Qe | awk '{print $3}')

else
  echo "USBL file does not exist OR is empty."

  read startLon startLat <<< $(awk -F';' '{print $14, $13}' dredgeinfo.txt)
  read endLon endLat <<<$(awk -F';' '{print $20, $19}' dredgeinfo.txt)
  startLon=$(awk -v val="$startLon" 'BEGIN {printf "%.5f", val}') # Round to 5 decimal places using awk
  startLat=$(awk -v val="$startLat" 'BEGIN {printf "%.5f", val}')
  endLon=$(awk -v val="$endLon" 'BEGIN {printf "%.5f", val}')
  endLat=$(awk -v val="$endLat" 'BEGIN {printf "%.5f", val}')

  startDepth=$(awk -F';' '{print $14, $13}' dredgeinfo.txt | gmt grdtrack -Af -G$ComboBathy25 | awk '{printf "%.0f", -$3}')
  endDepth=$(awk -F';' '{print $20, $19}' dredgeinfo.txt | gmt grdtrack -Af -G$ComboBathy25 | awk '{printf "%.0f", -$3}')
  maxdist=$(cat <(awk -F';' '{print $14, $13}' dredgeinfo.txt) <(awk -F';' '{print $20, $19}' dredgeinfo.txt) | gmt spatial -Qe | awk '{print $3}')
fi

usblDepth=$(awk -F';' '{print $7}' dredgeinfo.txt)
MAPRDepth=$(awk -F';' '{print $8}' dredgeinfo.txt)
profileDist=$(printf "%.0f" "$maxdist")
maxTension=$(datamash -t' ' max 2 < winch_tension.txt)



#echo "This is an unmarked header record not starting with #" > info.txt
#echo "H 24p,Helvetica Dredge $dredgenumber (Dredge ID: $dredgename)" > dredgeinfolegend.txt
echo "H 24p,Helvetica Dredge $dredgenumber" > dredgeinfolegend.txt
echo "G 0.5l" >> dredgeinfolegend.txt
echo "D 0.1i 1p,black" >> dredgeinfolegend.txt
echo "T Start Lat: $startLat, Start Lon: $startLon" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T End Lat: $endLat, End Lon: $endLon" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T Start Depth: ${startDepth}m, End Depth: ${endDepth}m, Track Length: ${profileDist}m" >> dredgeinfolegend.txt
echo "G 1.5l" >> dredgeinfolegend.txt
echo "T USBL: ${usblDepth}m, MAPR: ${MAPRDepth}m, Tension: ${maxTension}lbs" >> dredgeinfolegend.txt

offset5=$(echo "($mapheight1 + $mapheight2 + $plotscale + $speedtensionHeight + $accelHeight + $USBLDTHeight + 1.75)" | bc -l)

scale_no_i="${scale//i/}"
legendscale=$(echo "($scale_no_i + 2)" | bc -l)

gmt basemap -R0/1/0/1 -JX${legendscale}i/1.75i -B0 -Xc -Y${offset5}i
gmt legend dredgeinfolegend.txt -R0/1/0/1 -JX${legendscale}i/1.75i -DjMC+w${legendscale}i --FONT_ANNOT_PRIMARY=16p -Vq -Y-0.25i


#cat dredgeinfolegend.txt



gmt end $show

# cleanup
echo Removing excess files...
#general
rm -f gmt.conf gmt.history tmp.txt DredgeTriangleBackup.def boxlabel.txt
mv DredgeRAW.csv $datapath/LocationData/ChainDredges/

rm -f z.cpt paired.cpt zoom1.cpt
rm -f ProfileLegend.txt dredgeinfolegend.txt MapLegend.txt
rm -f accelerometer_results_dt.txt accelerometer_depth.txt accelerometer_X.txt accelerometer_Y.txt accelerometer_Z.txt
rm -f dredgeinfo.txt dredgeline.txt dredgemidpoint.txt dredgetri.txt
rm -f MAPR_results.txt
rm -f Ship_speed_raw_minmax.txt Ship_speed_raw.txt Ship_speed.txt
rm -f USBL_Depth.txt USBL_internal_depth.txt USBL_Line.txt USBLDredgeLocation_depth_DT.txt USBLDredgeLocation_depth.txt USBLDredgeLocation.txt
rm -f Winch_results.txt winch_tension.txt winch_wire.txt
rm -f USBL_dist_location_DT.txt USBL_DT_dist.txt 
rm -f pie.cpt camembert_raw.txt pie_chart.txt pie_chart_SN.txt
rm -f deform.cpt camembert_raw_def.txt pie_chart_def.txt pie_chart_def_SN.txt
rm -f pielegend.txt pielegend_text.txt piedeflegend.txt piedeflegend_text.txt

echo All done!
