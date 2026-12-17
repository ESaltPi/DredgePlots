# DredgePlots
Research cruise dredge planning and post-processing


To run (LINUX):
run once: `bash setup.sh`

A sample dredge plan sheet will appear for you in Data/DredgeLocations/DredgePlan.csv. The columns are:
Dredge,	ID,	Lon1,	Lat1,	Lon2,	Lat2,	Depth1,	Depth2

The depths and ID are not necessary, but ID is recommended. You can select your points however you want, but (Q)GIS or another software is recommended. Please use degree-decimal format: dd.xxxx.




Put your bathymetry file in Data/Bathymetry/


When ready, run `bash PlanDredge.sh <dredge number>`, although it will prompt you if you leave out the number.

# Requirements
Generic Mapping Tools (GMT, 6.5+), Python


*I'm still working on this... Will have post processing script up eventually.


# Other Packages:
https://github.com/chrisfanshier/dredge_data

