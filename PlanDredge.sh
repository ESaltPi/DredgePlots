#!/bin/bash

#12/16/2026
#This script is used to plot a plan of a dredge. The basis of this script was created on Cruise RR2509 by Evan Saltman.

#Usage: bash PlanDredge.sh <dredge number>

#Set Script Path
ScriptPath=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/SupportScripts
export ScriptPath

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

plan_file="Data/DredgeLocations/DredgePlan.csv"
bathymetry_file="Data/Bathymetry/Chain25m_blend.grd"
EOF
fi

#export $(xargs < $defaultsFile)  #Get all variables in the defaults file
set -a
source "$defaultsFile"
set +a

bash $ScriptPath/checkDredgeExist.sh || exit 1 #Checks if dredge plan file exists. Exits if not.