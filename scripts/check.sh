#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}

echo "== 一局/属性/痕迹 =="
"$GODOT" --headless --path "$ROOT" --script res://scripts/tests/core_sim.gd

echo "== 口供/盘问 =="
"$GODOT" --headless --path "$ROOT" --script res://scripts/tests/verdict_sim.gd

echo "== HUD 排版 =="
"$GODOT" --headless --path "$ROOT" --script res://scripts/tests/hud_metrics.gd

echo "== 主角四向走路 =="
"$GODOT" --headless --path "$ROOT" --script res://scripts/tests/player_sim.gd

echo "== 放学一段走通 =="
"$GODOT" --headless --path "$ROOT" --script res://scripts/tests/loop_sim.gd

echo "== 早读自动跑 =="
OUT=$("$GODOT" --headless --path "$ROOT" --quit-after 6000 -- --run=school --stage=auto 2>&1 || true)
printf '%s\n' "$OUT" | grep -E "^AUTO" || true
printf '%s\n' "$OUT" | grep -q "AUTO escaped"

echo "== 放学自动跑 =="
OUT=$("$GODOT" --headless --path "$ROOT" --quit-after 9000 -- --run=street --stage=auto 2>&1 || true)
printf '%s\n' "$OUT" | grep -E "^AUTO" || true
printf '%s\n' "$OUT" | grep -q "AUTO escaped"

echo "CHECK OK"
