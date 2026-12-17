#!/bin/sh
# The provider step in front of the Java front end: java_class/provide_class.sh <Name.java> <directory>
# Runs the installed javac with annotation processing off and writes the class files into the directory. Nothing is executed.
set -eu
JAVAC=${JAVAC:-javac}
IN=${1:?usage: provide_class.sh <Name.java> <directory> [javac options]}
OUT=${2:?usage: provide_class.sh <Name.java> <directory> [javac options]}
shift 2
"$JAVAC" -proc:none -implicit:none -g:none -d "$OUT" "$@" "$IN"
