# 用語統一ファイル（統一用語 : 禁止表現1, 禁止表現2, …）から、
# 訳文を検査するための正規表現（PCRE。grep -P で使う）を1行の選択肢として出力する。
#
# - 禁止表現は正規表現メタ文字をエスケープする
# - kind=space（pt/es/en）: 語境界を付け、複数語は語間の空白・ハイフン・コロン・
#   スラッシュを許容する（例: base de dados → base[[:space:]:/-]+de[[:space:]:/-]+dados）
# - kind=ja: 語境界は付けない（日本語に語間空白が無い）。ただし禁止表現が
#   統一用語の一部（例: ユーザ ⊂ ユーザー）のときは、残りの部分を前後読みで除外する

function escape_re(s,   i, c, out) {
    out = ""
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (index("\\.^$*+?()[]{}|/", c) > 0) {
            out = out "\\"
        }
        out = out c
    }
    return out
}

function make_pattern(v, canonical,   body, pos, before, after) {
    body = escape_re(v)
    if (kind == "ja") {
        pos = index(canonical, v)
        if (pos > 0) {
            before = substr(canonical, 1, pos - 1)
            after = substr(canonical, pos + length(v))
            if (before != "") {
                body = "(?<!" escape_re(before) ")" body
            }
            if (after != "") {
                body = body "(?!" escape_re(after) ")"
            }
        }
        return body
    }
    gsub(/[ \t]+/, "[[:space:]:/-]+", body)
    return "(?<![\\p{L}\\p{N}_])" body "(?![\\p{L}\\p{N}_])"
}

/^[ \t]*#/ { next }
/^[ \t]*$/ { next }

{
    if (index($0, ":") == 0) {
        next
    }
    canonical = $1
    gsub(/^[ \t]+/, "", canonical)
    gsub(/[ \t]+$/, "", canonical)
    rest = $0
    sub(/^[^:]*:/, "", rest)
    n = split(rest, variants, ",")
    for (i = 1; i <= n; i++) {
        v = variants[i]
        gsub(/^[ \t]+/, "", v)
        gsub(/[ \t]+$/, "", v)
        if (v == "") {
            continue
        }
        count++
        patterns[count] = make_pattern(v, canonical)
    }
}

END {
    out = ""
    for (i = 1; i <= count; i++) {
        out = out (i > 1 ? "|" : "") "(?:" patterns[i] ")"
    }
    if (out != "") {
        print out
    }
}
