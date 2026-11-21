# diff_tokens_prefilter.awk : front end token dump -> the form the compiler dumps: the `$lang: N;` pragma is dropped (the driver consumes it) and the tokens of an import path are one PATH token (kind 12) before the semicolon
$3 == "$lang" { drop = 4 }
drop > 0 { drop--; next }
st == 2 { if ($1 == 6 && $3 == ";") { st = 0; print 12, pl, "PATH"; print; next } if (pl == 0) pl = $2; next }
st == 1 { if ($1 == 6 && $3 == ":") { st = 2; pl = 0 } else st = 0; print; next }
$1 == 7 && $3 == "$import" { st = 1 }
{ print }
