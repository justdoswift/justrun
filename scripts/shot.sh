#!/bin/sh
set -eu

# 后台截一屏：不把 Godot 带到前台，截完自动退出。
# 用法: scripts/shot.sh <street|school> <stage> [输出路径] [帧数]
#   scripts/shot.sh street netbar /tmp/netbar.png
#   scripts/shot.sh school hidden /tmp/hidden.png

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
GODOT_APP=${GODOT_APP:-/Applications/Godot.app}

RUN=${1:-street}
STAGE=${2:-start}
OUT=${3:-/tmp/justrun-shot.png}
FRAMES=${4:-24}

rm -f "$OUT"

# -g 不抢前台；-n 强制新实例（否则会激活已开着的 Godot）；-W 等到截完退出
open -g -n -W -a "$GODOT_APP" --args \
	--path "$ROOT" --position 2000,0 -- \
	--run="$RUN" --stage="$STAGE" --shot="$OUT" --frames="$FRAMES"

if [ ! -f "$OUT" ]; then
	echo "截图失败：$OUT" >&2
	exit 1
fi
echo "SHOT $OUT"
