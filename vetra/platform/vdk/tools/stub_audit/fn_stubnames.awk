# fn_stubnames.awk : names of functions whose whole body is a fixed stub answer (forwarders to them are stubs too)
BEGIN{FS="\t"}
$1 !~ /^tests\// && $7 ~ /^(\*[A-Za-z_]+ <- [^;]*; )?\$ret (0 - )?[A-Z][A-Z0-9_]*(NOT_IMPL[A-Z_]*|NOT_BUILT|NYI|STUB|UNIMPL[A-Z_]*|NOSYS|NOT_SUPPORTED|UNSUPPORTED)[A-Z0-9_]*;?$/ { print $3 }
