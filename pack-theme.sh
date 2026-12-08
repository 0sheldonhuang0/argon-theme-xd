#!/usr/bin/env bash
# 打包可直接在 WordPress 后台上传的主题 zip。
#
# 输出两个包：
#   dist/argon-theme-xd.zip        标准包（功能完整，约 1.1 MB）
#   dist/argon-theme-xd-lite.zip   再瘦一档（去表情贴纸、两套小语种、后台缩略图）
#
# 体积怎么降下来的：
#   - 仓库 66M 里 .git 30M、_preview 20M 都是本地开发用的，不进包
#   - assets/vendor 里的库绝大多数已经打进 assets/argon_js_merged.js
#     （jquery / bootstrap / popper / tippy / pickr / fancybox / pjax / highlight …），
#     vendor 目录只是源码；只有少数几个是页面里硬编码 <script>/<link> 单独引用的，
#     所以按白名单保留，其余整目录不进包
#   - 合并后的 CSS 只引用 Font Awesome 字体，其余 vendor 目录纯属源码
#   - 字体只留 woff2 + woff，eot/svg/ttf/otf 老格式不要（省约 0.85M）
#   - 代码高亮后台可选的主题全部保留，避免切换皮肤后 CSS 404
#
# 用法：./pack-theme.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SLUG="argon-theme-xd"
OUT_DIR="$ROOT/dist"

# vendor 目录里真正被页面单独引用的部分（相对 assets/vendor/）
VENDOR_KEEP=(
	'font-awesome/css'                  # merged CSS 里的 @font-face + 404/邮件页
	'font-awesome/fonts'
	'jquery/jquery.min.js'              # 404 页 / 邮件退订页 / 主题设置页
	'bootstrap/bootstrap.min.js'        # 404 页 / 邮件退订页
	'nucleo/css'                        # 同上，图标字体
	'nucleo/fonts'
	'headindex/headindex.js'            # 主题设置页的目录预览
	'dragula/dragula.min.js'            # 主题设置页的拖拽排序
	'smoothscroll'                      # header.php 按设置加载 4 个变体之一
	'svg-loaders'                       # 图片懒加载占位动画 + 后台预览页
	'highlight/styles'                  # 后台可选择任意代码高亮主题
)

COMMON_EXCLUDES=(
	--exclude '/.git/'
	--exclude '/.github/'
	--exclude '/.workbuddy/'
	--exclude '/_preview/'
	--exclude '/dist/'
	--exclude '/node_modules/'
	--exclude '/assets/scss/'
	--exclude '/assets/vendor/'
	--exclude '/assets/img/theme/'
	--exclude '/assets/img/ill/'
	--exclude '/assets/img/brand/'
	--exclude '/assets/css/bootstrap/'
	--exclude '/assets/css/argon.css'
	--exclude '/gutenberg/src/'
	--exclude '/gutenberg/package*.json'
	--exclude '/languages/*.po'
	--exclude '/pack-theme.sh'
	--exclude '.DS_Store'
	--exclude '*.map'
	--exclude '*.log'
	--exclude '.gitignore'
	--exclude '.gitattributes'
)

REQUIRED_FILES=(
	style.css
	functions.php
	index.php
	front-page.php
	header.php
	footer.php
	argontheme.js
	assets/argon_css_merged.css
	assets/argon_js_merged.js
	assets/css/argon.min.css
	assets/css/site-chrome.css
	assets/css/site-content.css
	assets/css/front-page.css
	assets/js/argon.min.js
	assets/vendor/font-awesome/css/font-awesome.min.css
	assets/vendor/nucleo/css/nucleo.css
	gutenberg/dist/blocks.build.js
	gutenberg/dist/blocks.editor.build.css
	gutenberg/dist/blocks.style.build.css
	assets/vendor/highlight/styles/vs2015.css
)

pack() {
	local out="$1"
	shift

	local stage
	stage="$(mktemp -d)"
	mkdir -p "$stage/$SLUG"

	rsync -a "${COMMON_EXCLUDES[@]}" "$@" "$ROOT/" "$stage/$SLUG/"

	# ---- vendor 白名单 ----
	local item
	for item in "${VENDOR_KEEP[@]}"; do
		if [ ! -e "$ROOT/assets/vendor/$item" ]; then
			echo "警告：白名单里的 assets/vendor/$item 不存在，跳过" >&2
			continue
		fi
		mkdir -p "$stage/$SLUG/assets/vendor/$(dirname "$item")"
		cp -R "$ROOT/assets/vendor/$item" "$stage/$SLUG/assets/vendor/$item"
	done

	# ---- 字体瘦身：只留 woff2 / woff ----
	local fonts_dir
	for fonts_dir in \
		"$stage/$SLUG/assets/vendor/font-awesome/fonts" \
		"$stage/$SLUG/assets/vendor/nucleo/fonts"; do
		[ -d "$fonts_dir" ] || continue
		find "$fonts_dir" -type f ! -name '*.woff2' ! -name '*.woff' -delete >/dev/null 2>&1
		if [ -z "$(ls -A "$fonts_dir")" ]; then
			echo "错误：$fonts_dir 里没有 woff2/woff 字体" >&2
			rm -rf "$stage"
			exit 1
		fi
	done

	# ---- 后台「主题」列表缩略图：原图 1920×1444 / 114K，缩到 880 宽够看清 ----
	if [ -f "$stage/$SLUG/screenshot.png" ] && command -v sips >/dev/null 2>&1; then
		sips -Z 880 "$stage/$SLUG/screenshot.png" --out "$stage/$SLUG/screenshot.png" >/dev/null 2>&1 || true
	fi

	# ---- 自检：少一个就会白屏或没样式 ----
	local f
	for f in "${REQUIRED_FILES[@]}"; do
		if [ ! -s "$stage/$SLUG/$f" ]; then
			echo "打包中止：缺少运行文件 $f" >&2
			rm -rf "$stage"
			exit 1
		fi
	done

	mkdir -p "$OUT_DIR"
	rm -f "$out"
	(cd "$stage" && zip -r -X -q -9 "$out" "$SLUG")

	# 再确认一次压缩包里真有这些文件（排除规则容易误伤嵌套目录）
	local entries
	entries="$(unzip -Z1 "$out")"
	for f in "${REQUIRED_FILES[@]}"; do
		if ! grep -Fqx "$SLUG/$f" <<< "$entries"; then
			echo "打包校验失败：压缩包内缺少 $f" >&2
			rm -rf "$stage"
			exit 1
		fi
	done
	rm -rf "$stage"

	local bytes count
	bytes=$(wc -c < "$out" | tr -d ' ')
	count=$(printf '%s\n' "$entries" | wc -l | tr -d ' ')
	printf '%s\n  体积 %.2f MB（%s 字节），%s 个文件\n' "$out" \
		"$(echo "scale=2; $bytes/1048576" | bc)" "$bytes" "$count"
}

echo "打包标准包…"
pack "$OUT_DIR/$SLUG.zip"

echo "打包 lite 包…"
pack "$OUT_DIR/$SLUG-lite.zip" \
	--exclude '/stickers/' \
	--exclude '/screenshot.png' \
	--exclude '/languages/ru_RU.mo' \
	--exclude '/languages/zh_TW.mo'

echo
echo "先传标准包；仍报 413 就换 lite 包。"
echo "413 是 nginx 的 client_max_body_size 太小，不是主题的问题："
echo "  nginx.conf 的 http/server 段写 client_max_body_size 20m;  然后 nginx -s reload"
echo "  PHP 另外确认 upload_max_filesize / post_max_size ≥ 20M"
echo "改不了配置时的兜底：把 zip 传服务器上用文件管理器解压，覆盖 wp-content/themes/$SLUG/"
