#!/bin/bash
# Fabrique Versecraft-vX.YY-source.zip : le code + le moteur LÖVE officiel + un lanceur.
# Les binaires viennent directement des versions officielles (LÖVE 11.5, Zstandard 1.5.6),
# et leurs empreintes SHA-256 sont vérifiées avant d'être mises dans le zip.
# Usage : tools/make-source-pack.sh <version>   (depuis la racine du dépôt)
set -euo pipefail
VER=${1:?version, ex. 0.61}
ROOT=$(pwd); WORK=$(mktemp -d); OUT="Versecraft-v$VER-source"
mkdir -p "$WORK/$OUT/runtime"
curl -sSfL -o "$WORK/love.zip" https://github.com/love2d/love/releases/download/11.5/love-11.5-win64.zip
curl -sSfL -o "$WORK/zstd.zip" https://github.com/facebook/zstd/releases/download/v1.5.6/zstd-v1.5.6-win64.zip
(cd "$WORK" && unzip -q love.zip && unzip -q zstd.zip)
check() { echo "$2  $1" | sha256sum -c --quiet - || { echo "empreinte inattendue : $1"; exit 1; }; }
L="$WORK/love-11.5-win64"
check "$L/love.exe"      6f97b94fb0193b0a04080a069af5c0c04a47d92886379a4cb85d8905ebff93ce
check "$L/love.dll"      f8d5d7e976ecc0ecf1870b5fcf4d25cdf9bd3621445a8b8fea54cb4ad5d79816
check "$L/lua51.dll"     94fb3e3d4b1f6acce0110e46aadf1ecab1fa17c4ed1ab34caef3c5c2121c208e
check "$L/SDL2.dll"      986acccbab7c997da26c494868008b25ee829af215b55cdf467487e483fbe358
check "$L/OpenAL32.dll"  d328341339ed44cbbfc9203d4cb8110db0cca3ad8ce1247fe160cf411d130240
check "$L/mpg123.dll"    895664c5b5a7f4fe8dbd9e5ba8946296d0d42c2ef31b36a35bd9431c566fb772
check "$L/msvcp120.dll"  2abf0aab5a3c5ae9424b64e9d19d9d6d4aebc67814d7e92e4927b9798fef2848
check "$L/msvcr120.dll"  ad32240bb1de55c3f5fcac8789f583a17057f9d14914c538c2a7a5ad346b341c
Z="$WORK/zstd-v1.5.6-win64/dll/libzstd.dll"
check "$Z"               4d540a749823e5b8a6eb56deca5715150442d45f1e8863dd185fc31002b9b5d1
cp "$L"/love.exe "$L"/*.dll "$WORK/$OUT/runtime/"
cp "$L/license.txt" "$WORK/$OUT/runtime/LOVE-license.txt"
git archive HEAD | tar -x -C "$WORK/$OUT" --exclude=docs --exclude=tools/make-source-pack.sh --exclude=.gitignore
cp "$Z" "$WORK/$OUT/app/bin/libzstd.dll"
cp tools/source-pack/* "$WORK/$OUT/"
(cd "$WORK" && find "$OUT" -exec touch -d "2026-01-01 00:00" {} + && zip -qr -X "$ROOT/$OUT.zip" "$OUT")
rm -rf "$WORK"; echo "$OUT.zip"
