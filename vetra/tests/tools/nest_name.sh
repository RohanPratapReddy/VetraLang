# nest_name.sh : sourced by the case generators of the suites whose cases live in sub-folders (POSIX sh).
# nest_name DIR STEM  prints the path (without extension) of the case STEM below DIR: while the first underscore token of the rest names an
# existing sub-folder of DIR the token becomes a folder (heap_model_byte -> heap/model_byte); a stem without such a folder stays flat.
nest_name() {
    nn_d=$1; nn_n=$2; nn_p=""
    while :; do
        nn_t=${nn_n%%_*}
        [ "$nn_t" != "$nn_n" ] && [ -d "$nn_d/$nn_p$nn_t" ] || break
        nn_p="$nn_p$nn_t/"; nn_n=${nn_n#*_}
    done
    echo "$nn_p$nn_n"
}
# nest_install FLATDIR DIR [check]  installs every file of FLATDIR into its nested place below DIR; with "check" it compares instead and prints DRIFT <path>
nest_install() {
    ni_rc=0
    for ni_f in "$1"/*; do
        [ -f "$ni_f" ] || continue
        ni_b=${ni_f##*/}; ni_s=${ni_b%.*}; ni_e=${ni_b##*.}
        ni_t=$2/$(nest_name "$2" "$ni_s").$ni_e
        if [ "${3:-}" = check ]; then
            cmp -s "$ni_f" "$ni_t" || { echo "DRIFT ${ni_t#$2/}"; ni_rc=1; }
        else
            mkdir -p "$(dirname "$ni_t")"; cp "$ni_f" "$ni_t"
        fi
    done
    return $ni_rc
}
