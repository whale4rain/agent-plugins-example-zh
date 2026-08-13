#!/usr/bin/env bash
# collect-go-profile.sh — 采集 Go 服务的 pprof profile 并导出可读文本
#
# 用途:
#   从运行中的 Go 服务（pprof HTTP 端点）或本地 profile 文件，采集并导出
#   top / tree 文本，供后续分析。
#
# 用法:
#   ./collect-go-profile.sh <profile-type> [source] [output-dir]
#
# 参数:
#   profile-type  要采集的类型，必须是（白名单）:
#                 allocs | block | goroutine | heap | mutex | threadcreate | cpu
#   source        pprof 数据来源:
#                 - pprof HTTP 端点，如 http://localhost:6060/debug/pprof
#                   （会访问 <source>/<profile-type>；cpu 类型抓取 30 秒）
#                 - 本地 profile 文件，如 ./heap.pprof
#                 默认: http://localhost:6060/debug/pprof
#   output-dir    输出目录，默认 ./pprof-out
#
# 示例:
#   ./collect-go-profile.sh heap http://localhost:6060/debug/pprof ./pprof-out
#   ./collect-go-profile.sh goroutine http://localhost:6060/debug/pprof ./pprof-out
#   ./collect-go-profile.sh cpu http://localhost:6060/debug/pprof ./pprof-out
#   ./collect-go-profile.sh heap ./heap.pprof ./pprof-out

set -euo pipefail

usage() {
  sed -n '2,20p' "$0"
}

PROFILE_TYPE="${1:-}"
SOURCE="${2:-http://localhost:6060/debug/pprof}"
OUTPUT_DIR="${3:-./pprof-out}"

# 白名单校验 profile 类型，避免任意命令/路径注入
case "$PROFILE_TYPE" in
  allocs|block|goroutine|heap|mutex|threadcreate|cpu) ;;
  *)
    echo "错误: 未知 profile 类型 '${PROFILE_TYPE}'" >&2
    usage
    exit 1
    ;;
esac

if ! command -v go >/dev/null 2>&1; then
  echo "错误: 未找到 go 命令，请先安装 Go 工具链" >&2
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

# 判断来源是 HTTP 端点还是本地文件
TARGET="$SOURCE"
if [[ "$SOURCE" == http://* || "$SOURCE" == https://* ]]; then
  if [[ "$PROFILE_TYPE" == "cpu" ]]; then
    TARGET="$SOURCE/profile?seconds=30"
  else
    TARGET="$SOURCE/$PROFILE_TYPE"
  fi
fi

echo "采集 '$PROFILE_TYPE' <- $TARGET"

# -top 展示内存/时间占用最高的函数；-tree 展示调用树
go tool pprof -top  -nodecount=50 "$TARGET" > "$OUTPUT_DIR/$PROFILE_TYPE.top.txt"  2>&1
go tool pprof -tree -nodecount=50 "$TARGET" > "$OUTPUT_DIR/$PROFILE_TYPE.tree.txt" 2>&1

echo "已输出:"
echo "  $OUTPUT_DIR/$PROFILE_TYPE.top.txt"
echo "  $OUTPUT_DIR/$PROFILE_TYPE.tree.txt"
