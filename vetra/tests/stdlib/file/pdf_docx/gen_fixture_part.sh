#!/bin/sh
# gen_fixture_part.sh NAME FILE : writes NAME.part, a test unit prefix ($lang, imports, one static byte table fx_NAME) holding the bytes of FILE.
# Fixtures are made by host tools (see FIXTURES in docs/.vetra/std/file/pdf_docx/GAPS.md): pdftocairo re-writes of a hand written file, pdfunite, and zip/unzip.
set -e
n=$1; f=$2
sz=$(wc -c < "$f")
{
    echo '$lang: 9;'
    echo '$import: $tk::testkit;'
    echo '$import: $sf::pdf_docx;'
    echo "\$static: Arr[uint8:$sz] fx_$n <- ["
    xxd -i < "$f" | sed 's/^ *//; $ s/,$//'
    echo '];'
} > "$(dirname "$0")/$n.part"
