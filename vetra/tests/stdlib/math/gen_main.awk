# gen_main.awk : the dispatcher of gen_tables.sh: selects the unit to write by -v unit=NAME
BEGIN {
    if (unit == "int_table") unit_int()
    else if (unit == "division_table") unit_division()
    else if (unit == "numtheory_table") unit_numtheory()
    else if (unit == "counting_table") unit_counting()
    else if (unit == "prime_table") unit_primes()
    else if (unit == "bitutil_table") unit_bits()
    else { print "gen_main.awk: unknown unit " unit > "/dev/stderr"; exit 1 }
}
