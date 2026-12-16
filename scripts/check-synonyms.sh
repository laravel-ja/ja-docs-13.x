#!/usr/bin/env bash
#
# 用語の禁止表記（別表記）を検査する。pre-commit から呼ばれる。
#
# 用語ファイルの行形式: 統一用語 : 禁止表現1, 禁止表現2, …
#   - 空白を含む複数語の禁止表現も、語間の空白・ハイフン・コロン・スラッシュを
#     許容して一致する（旧版は空白を除去していたため複数語が永久に一致しなかった）
#   - 大小文字は区別しない（文頭の大文字も検出する）
#   - コード（フェンス・インデント行・行頭<・インラインコード・リンクURL・{{…}}）は対象外
#   - 日本語（KIND=ja）は語境界を付けずに部分一致で見る（語間空白が無いため）
#
# 実行: bash scripts/check-synonyms.sh（リポジトリ直下で）

set -uo pipefail
cd "$(dirname "$0")/.." || exit 2
export LC_ALL=C.UTF-8

TERMS="日本語用語統一.txt"
TDIR="translation-ja"
KIND="ja"     # space（pt/es/en の語順言語）か ja

if [ ! -f "$TERMS" ]; then
    echo "用語ファイルがありません: $TERMS" >&2
    exit 2
fi
if [ ! -d "$TDIR" ]; then
    echo "訳文ディレクトリがありません: $TDIR" >&2
    exit 2
fi

pattern_file="$(mktemp)"
filtered="$(mktemp)"
trap 'rm -f "$pattern_file" "$filtered"' EXIT

gawk -v kind="$KIND" -f scripts/find-synonyms.awk "$TERMS" > "$pattern_file" || exit 2

pattern="$(cat "$pattern_file")"
if [ -z "$pattern" ]; then
    echo "用語の禁止表記: 指定なし（$TERMS に実ルール 0 件。辞書照合はハーネスの terms-check.php が行う）"
    exit 0
fi

gawk -f scripts/prose-lines.awk "$TDIR"/*.md > "$filtered"

if hits="$(grep -n -i -P -e "$pattern" "$filtered")"; then
    echo "$hits"
    echo
    echo "禁止表記（別表記）が含まれています。$TERMS の統一用語へ直してください。"
    exit 1
fi

rules="$(grep -v '^[[:space:]]*#' "$TERMS" | grep -c ':' || true)"
echo "用語の禁止表記: なし（$TERMS の ${rules} ルール）"
exit 0
