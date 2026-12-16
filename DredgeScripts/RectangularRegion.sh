function rectreg(){
    # Usage: rectreg proj scale clon clat wid hgt [unit] [bnds]
    # unit = c (cm, default) or i (inches)	

	# Where	
    #           proj	= map projection in GMT format (e.g. m for Mercator)
	#			scale	= map scale (e.g. 1:1000000)
	#			clon	= central longitude (degrees East)
	#			clat	= central latitude (degrees North)
	#			wid     = width of map (cm)
	#			hgt 	= height of map (cm)
    #           unit = c (cm, default) or i (inches)	
	#			bnds	= optional maximum domain to perform calculations on [-Rg]

    # Returns
    # -Rbllon/bllat/trlon/trlat+r

    #Initialize local vars
    local unit="${7:-c}"
	local bnds="${8:-"-Rg"}"
    local w=${5}
    local h=${6}

    # Convert inches to cm (GMT map units are cm)
    if [[ "$unit" == "i" ]]; then
        w=$(awk -v x="$w" 'BEGIN{print x*2.54}')
        h=$(awk -v x="$h" 'BEGIN{print x*2.54}')
    fi  
    
    gmt mapproject -J${1}${2} ${bnds} <<- END | awk -v w=$w -v h=$h \
		'{printf("%f\t%f\n%f\t%f\n", $1-w/2, $2-h/2, $1+w/2, $2+h/2)}' | \
		gmt mapproject -J${1}${2} ${bnds} -I	| awk '
			(NR==1){ printf("-R%f/%f/", $1, $2);}
			(NR==2){ printf("%f/%f+r\n", $1, $2);}'
	${3}		${4}
	END
}


function rectreg2(){
    # Usage: rectreg proj scale wid hgt
    #
    proj="${1}"         # Map projection in GMT format (e.g. m for Mercator).
    scale="${2}"        # Map scale (e.g. 1:1000000).
    wid="${3}"          # Width of map (cm).
    hgt="${4}"          # Height of map (cm).

    projreg=$(echo "${scale##*:}" "${wid}" "${hgt}" | \
		awk '{printf("-R%f/%f+ue", $1*$2/200, $1*$3/200)}')
    gmt mapproject -J${proj}${scale} ${projreg} -WO
}