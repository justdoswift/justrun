#!/bin/sh
set -eu

# 一次构建 tools/forma 下的全部道具模板。
# 用法: tools/forma/build_props.sh [输出目录]
#   tools/forma/build_props.sh /tmp/forma-props

ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
FORMA=${FORMA:-forma}
OUT=${1:-/tmp/forma-props}

mkdir -p "$OUT"

for f in "$ROOT"/*.forma; do
	name=$(basename "$f" .forma)
	echo "== $name"
	"$FORMA" eval --strict --out "$OUT/$name.glb" --render "$OUT/$name.png" "$f"
done

echo "done: $OUT"
