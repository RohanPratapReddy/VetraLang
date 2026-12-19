#!/bin/bash
# a comment
set -e
NAME="world"
count=3
export PATH="$PATH:/usr/local/bin"
echo "hello $NAME ${count} $(date +%s)"
if [ -f "$file" ]; then
    echo 'single quoted' | grep -v x > out.txt
fi
for i in 1 2 3; do
    echo $i
done
while read line; do echo "$line"; done < input
result=`ls -la`
cmd --opt=1 && other || fallback
function greet { echo "hi $1"; }
