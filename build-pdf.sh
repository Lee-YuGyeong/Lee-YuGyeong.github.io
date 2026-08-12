#!/usr/bin/env bash
# index.html 을 그대로 포트폴리오 PDF로 뽑는다.
# 사이트가 원본이고 PDF는 파생물 — 사이트를 고칠 때마다 이걸 다시 돌리면 내용이 어긋나지 않는다.
#
#   ./build-pdf.sh
#
# 브라우저에서 직접 뽑고 싶으면: index.html?print=1 을 연 뒤 ⌘P → "배경 그래픽" 체크.
set -euo pipefail

cd "$(dirname "$0")"

OUT="이유경_포트폴리오.pdf"
PORT=8747
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

[ -x "$CHROME" ] || { echo "Chrome을 찾을 수 없습니다: $CHROME" >&2; exit 1; }

# file:// 로 열면 폰트·이미지 로딩이 불안정해서 임시 서버를 띄운다
python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 &
SERVER_PID=$!
trap 'kill $SERVER_PID 2>/dev/null || true' EXIT

for _ in $(seq 1 40); do
	curl -sf -o /dev/null "http://127.0.0.1:$PORT/index.html" && break
	sleep 0.25
done

[ -f "$OUT" ] && cp "$OUT" "$OUT.bak"

# ?print=1 — 접힌 프로젝트 상세를 미리 펼쳐 lazy 이미지까지 로드시킴
"$CHROME" --headless --disable-gpu --no-pdf-header-footer \
	--virtual-time-budget=30000 \
	--print-to-pdf="$OUT" \
	"http://127.0.0.1:$PORT/index.html?print=1" 2>/dev/null

PAGES=$(python3 -c "
import re,sys
d=open('$OUT','rb').read()
print(len(re.findall(rb'/Type\s*/Page[^s]',d)))
")

echo "생성 완료: $OUT (${PAGES}쪽, $(du -h "$OUT" | cut -f1))"
[ -f "$OUT.bak" ] && echo "이전 파일은 $OUT.bak 로 백업했습니다."
