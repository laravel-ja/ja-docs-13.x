# 訳文ファイルを「検査対象の散文」だけに絞って出力する。
# 各行を「ファイル名:行番号:本文」の形で出し、grep -f で用語検査する。
#
# 対象外: コードフェンス内・インデントコード（行頭4スペース/タブ）・行頭<・
#         インラインコード・リンクURL・{{…}}・HTMLタグ

FNR == 1 { fence = 0 }

{
    line = $0
    if (line ~ /^[ \t]*(```|~~~)/) {
        fence = !fence
        next
    }
    if (fence) {
        next
    }
    if (line ~ /^(    |\t)/) {
        next
    }
    if (line ~ /^[ \t]*</) {
        next
    }
    gsub(/`[^`]*`/, " ", line)
    gsub(/\]\([^)]*\)/, "] ", line)
    gsub(/\{\{[^}]*\}\}/, " ", line)
    gsub(/<[^>]*>/, " ", line)
    print FILENAME ":" FNR ":" line
}
