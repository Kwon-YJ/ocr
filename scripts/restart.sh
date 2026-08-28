#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PORT="${OCR_SERVER_PORT:-8015}"

cd "$PROJECT_ROOT"

PIDS=$(pgrep -f "ocr_server.main:app|ocr-server" || true)

if [ -n "$PIDS" ]; then
    echo "OCR 서버가 실행 중입니다. 재시작합니다."
    echo "$PIDS" | while read -r PID; do
        [ -n "$PID" ] || continue
        kill "$PID" 2>/dev/null || true
    done
    sleep 2
    echo "$PIDS" | while read -r PID; do
        [ -n "$PID" ] || continue
        if kill -0 "$PID" 2>/dev/null; then
            kill -9 "$PID" 2>/dev/null || true
        fi
    done
    sleep 1
else
    echo "OCR 서버가 실행 중이 아닙니다. 시작합니다."
fi

# 포트가 완전히 해제될 때까지 잠시 대기
for _ in {1..20}; do
    if ! lsof -Pi ":$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
        break
    fi
    sleep 0.5
done

if command -v uv >/dev/null 2>&1; then
    nohup uv run ocr-server > "$PROJECT_ROOT/server.log" 2>&1 &
else
    nohup "$PROJECT_ROOT/.venv/bin/ocr-server" > "$PROJECT_ROOT/server.log" 2>&1 &
fi

NEW_PID=$!
sleep 2
if kill -0 "$NEW_PID" 2>/dev/null; then
    echo "OCR 서버가 시작되었습니다 (PID: $NEW_PID)."
else
    echo "OCR 서버 시작에 실패했습니다. 로그: $PROJECT_ROOT/server.log"
    exit 1
fi
