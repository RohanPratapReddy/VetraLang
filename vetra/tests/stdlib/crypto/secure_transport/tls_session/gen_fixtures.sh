#!/bin/sh
# gen_fixtures.sh OUTDIR : regenerate the Ed25519 fixtures of pki_fixture.vtra with OpenSSL (the independent producer of every certificate and key used by the tls_session tests).
# Output: OUTDIR/pki_fixture.vtra (kit/pki_fixture.vtra is the output of this script run once) (hex of the DER certificates and of the 32 byte private seeds). The fixture file in this folder is the output of this script run once; keys are test keys with no value.
set -e
O=${1:?usage: gen_fixtures.sh OUTDIR}
mkdir -p "$O"; cd "$O"
NB=20200101000000Z; NA=21201231235959Z
for k in ca leaf old other rogue; do openssl genpkey -algorithm ed25519 -out $k.key 2>/dev/null; done
printf 'basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n' > ca.ext
printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost,DNS:*.example.test,IP:127.0.0.1,IP:::1\n' > leaf.ext
printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature\nsubjectAltName=DNS:other.test\n' > other.ext
openssl req -new -key ca.key -subj "/CN=Test Root CA" -out ca.csr
openssl x509 -req -in ca.csr -signkey ca.key -not_before $NB -not_after $NA -extfile ca.ext -out ca.pem 2>/dev/null
openssl req -new -key rogue.key -subj "/CN=Rogue CA" -out rogue.csr
openssl x509 -req -in rogue.csr -signkey rogue.key -not_before $NB -not_after $NA -extfile ca.ext -out rogue.pem 2>/dev/null
for n in leaf old other; do openssl req -new -key $n.key -subj "/CN=localhost" -out $n.csr; done
openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -not_before $NB -not_after $NA -out leaf.pem -extfile leaf.ext 2>/dev/null
openssl x509 -req -in old.csr -CA ca.pem -CAkey ca.key -CAcreateserial -not_before 20190101000000Z -not_after 20200101000000Z -out old.pem -extfile leaf.ext 2>/dev/null
openssl x509 -req -in other.csr -CA ca.pem -CAkey ca.key -CAcreateserial -not_before $NB -not_after $NA -out other.pem -extfile other.ext 2>/dev/null
openssl x509 -req -in leaf.csr -CA rogue.pem -CAkey rogue.key -CAcreateserial -not_before $NB -not_after $NA -out rogue_leaf.pem -extfile leaf.ext 2>/dev/null
{
echo '$lang: 1;'
echo '# pki_fixture : Ed25519 certificates and keys generated with OpenSSL (see gen_fixtures.sh in this folder); values are hex of DER, keys are the 32 byte seeds.'
for f in ca leaf old other rogue rogue_leaf; do echo "\$fn:\"fx_cert_$f\"() -> &[uint8] { \$ret \"$(openssl x509 -in $f.pem -outform DER | od -An -tx1 | tr -d ' \n')\"; }"; done
for f in ca leaf old other rogue; do echo "\$fn:\"fx_seed_$f\"() -> &[uint8] { \$ret \"$(openssl pkey -in $f.key -outform DER | tail -c 32 | od -An -tx1 | tr -d ' \n')\"; }"; done
} > pki_fixture.vtra
