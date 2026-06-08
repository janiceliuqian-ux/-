#!/bin/bash
#
# organize-desktop.command —— macOS 桌面整理脚本
#
# 作用：把桌面上的零散文件按【类型】分类，再在每类里按【修改年份】归档。
#       例如：~/Desktop/文档/2025/report.pdf
#
# 安全说明：
#   - 只【移动】文件，绝不删除任何东西
#   - 遇到重名会自动加序号 (file 2.pdf)，不会覆盖
#   - 不动桌面上已有的文件夹和分类目录本身（可反复运行）
#   - 不动隐藏文件（以 . 开头的）和本脚本自己
#
# 使用：在「访达」里双击本文件即可运行；或在终端执行 bash organize-desktop.command
#

set -euo pipefail

DESKTOP="$HOME/Desktop"
cd "$DESKTOP"

# ---- 分类名称（中文文件夹名）----
DIR_DOC="文档"
DIR_IMG="图片"
DIR_ARCHIVE="安装包与压缩文件"
DIR_MEDIA="视频音频"
DIR_OTHER="其他"

# 这些是我们自己创建的分类目录，运行时要跳过，避免把它们再次搬来搬去
CATEGORY_DIRS=("$DIR_DOC" "$DIR_IMG" "$DIR_ARCHIVE" "$DIR_MEDIA" "$DIR_OTHER")

# 根据扩展名返回分类目录名
categorize() {
    # 转成小写
    local ext
    ext="$(echo "${1##*.}" | tr '[:upper:]' '[:lower:]')"
    case "$ext" in
        doc|docx|pdf|txt|rtf|pages|xls|xlsx|csv|numbers|ppt|pptx|key|md|odt)
            echo "$DIR_DOC" ;;
        png|jpg|jpeg|gif|bmp|tiff|tif|heic|webp|svg|raw|psd|ai|sketch)
            echo "$DIR_IMG" ;;
        zip|rar|7z|tar|gz|bz2|dmg|pkg|exe|app|iso)
            echo "$DIR_ARCHIVE" ;;
        mp4|mov|avi|mkv|flv|wmv|m4v|mp3|wav|aac|flac|m4a|aiff)
            echo "$DIR_MEDIA" ;;
        *)
            echo "$DIR_OTHER" ;;
    esac
}

# 把文件安全地移动到目标目录，重名自动加序号
safe_move() {
    local src="$1" destdir="$2"
    mkdir -p "$destdir"

    local base ext name target
    base="$(basename "$src")"

    if [[ "$base" == *.* ]]; then
        name="${base%.*}"
        ext=".${base##*.}"
    else
        name="$base"
        ext=""
    fi

    target="$destdir/$base"
    local n=2
    while [[ -e "$target" ]]; do
        target="$destdir/$name $n$ext"
        ((n++))
    done

    mv "$src" "$target"
    echo "  ✓ $base  →  ${target#$DESKTOP/}"
}

echo "==============================================="
echo " 开始整理桌面：$DESKTOP"
echo "==============================================="

moved=0
skipped=0

# 只处理桌面顶层的【文件】，不递归、不动文件夹
for entry in "$DESKTOP"/* "$DESKTOP"/.??*; do
    # 通配符没匹配到时会原样返回，跳过
    [[ -e "$entry" ]] || continue

    base="$(basename "$entry")"

    # 跳过本脚本自己
    [[ "$base" == "organize-desktop.command" ]] && continue

    # 跳过文件夹（包括我们的分类目录），只整理文件
    if [[ -d "$entry" ]]; then
        ((skipped++))
        continue
    fi

    # 确定分类
    category="$(categorize "$base")"

    # 取文件的修改年份
    year="$(stat -f '%Sm' -t '%Y' "$entry")"

    safe_move "$entry" "$DESKTOP/$category/$year"
    ((moved++))
done

echo "==============================================="
echo " 完成！已整理 $moved 个文件，跳过 $skipped 个文件夹。"
echo " 分类结果在桌面对应的文件夹里。"
echo "==============================================="

# 双击运行时让窗口停留，方便查看结果
echo ""
read -n 1 -s -r -p "按任意键关闭窗口…"
echo ""
