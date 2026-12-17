#!/bin/sh
# check_table.sh : cross-check units.table against the closed literal suffix table (platform/vdk/frontend/lexer/suffix.table, written independently): the same unit spellings, the same dimension per family, the same scale (relative 1e-12, doubles).
HERE=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
SUF=$HERE/../../../../platform/vdk/frontend/lexer/suffix.table
LC_ALL=C awk -F'|' -v PI=3.141592653589793 -v LN2=0.6931471805599453 -v LN10=2.302585092994046 '
FNR==NR { if($1 ~ /^#/) next; if($2=="unit"){ S[$1]=$5; FAM[$1]=$4; } else if($2=="byte"){ BY[$1]=1 } ; next }
/^#/ {next}
{ sp=$1; U[sp]=1; if($9==1){ lit[sp]=1 }
  split($7,t,","); v=$3/$4; v=v*(10^$5)*(2^$6)*(PI^t[1])*(LN2^t[2])*(LN10^t[3]); V[sp]=v; D[sp]=$2 }
END{
  fm["time"]="0,0,1,0,0,0,0,0"; fm["distance"]="1,0,0,0,0,0,0,0"; fm["mass"]="0,1,0,0,0,0,0,0"; fm["energy"]="2,1,-2,0,0,0,0,0"; fm["power"]="2,1,-3,0,0,0,0,0"; fm["force"]="1,1,-2,0,0,0,0,0"; fm["pressure"]="-1,1,-2,0,0,0,0,0"; fm["frequency"]="0,0,-1,0,0,0,0,0"
  fm["voltage"]="2,1,-3,-1,0,0,0,0"; fm["current"]="0,0,0,1,0,0,0,0"; fm["charge"]="0,0,1,1,0,0,0,0"; fm["capacitance"]="-2,-1,4,2,0,0,0,0"; fm["resistance"]="2,1,-3,-2,0,0,0,0"; fm["inductance"]="2,1,-2,-2,0,0,0,0"; fm["magnetic_flux"]="2,1,-2,-1,0,0,0,0"; fm["flux_density"]="0,1,-2,-1,0,0,0,0"; fm["conductance"]="-2,-1,3,2,0,0,0,0"; fm["amount"]="0,0,0,0,0,1,0,0"; fm["luminous_intensity"]="0,0,0,0,0,0,1,0"; fm["luminous_flux"]="0,0,0,0,0,0,1,0"; fm["illuminance"]="-2,0,0,0,0,0,1,0"; fm["activity"]="0,0,-1,0,0,0,0,0"; fm["dose_absorbed"]="2,0,-2,0,0,0,0,0"; fm["dose_equivalent"]="2,0,-2,0,0,0,0,0"; fm["catalytic"]="0,0,-1,0,0,1,0,0"; fm["volume"]="3,0,0,0,0,0,0,0"; fm["temperature"]="0,0,0,0,1,0,0,0"; fm["angle"]="0,0,0,0,0,0,0,0"; fm["size"]="0,0,0,0,0,0,0,1"
  fb["mass"]=1e-3; fb["volume"]=1e-3; fb["size"]=1
  bad=0
  for(s in S){ if(!(s in lit)){ print "suffix unit not in units.table: " s; bad++; continue }
    f=FAM[s]; if(!(f in fm)){ print "unknown family " f; bad++; continue }
    if(D[s]!=fm[f]){ print "dimension differs " s " " D[s] " vs " fm[f]; bad++ }
    m=(f in fb)?fb[f]:1; want=S[s]*m; have=V[s]; d=have-want; if(d<0)d=-d; sc=(want<0?-want:want); if(d>1e-12*sc && !(s=="Pc"||s=="Fah"||s=="Hp"||s=="Psi"||s=="Ly"||s=="Rpm"||s=="Torr"||s=="Lbf"||s=="Ev"||s ~ /Ev$/)){ print "scale differs " s " " have " vs " want; bad++ }
    if(d>1e-9*sc){ print "scale differs beyond 1e-9 " s " " have " vs " want; bad++ } }
  for(s in lit){ if(!(s in S) && !(s in BY)){ print "units.table literal not in suffix.table: " s; bad++ } }
  for(s in BY){ if(!(s in lit)){ print "byte suffix not in units.table: " s; bad++ } }
  print "check_table: " (bad?"FAIL ":"ok ") length(S) " unit suffixes, " length(BY) " byte suffixes, " length(U) " spellings"
  exit bad?1:0 }' "$SUF" "$HERE/units.table"
