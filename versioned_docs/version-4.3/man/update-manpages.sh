#!/bin/sh

set -e

if test $# -ne 1; then
	echo "Usage: $(basename "$0") <rabbitmq-server>"
	exit 1
fi

umbrella="$1"

if test -z "$MAKE"; then
	if command -v gmake; then
		MAKE=gmake
	else
		MAKE=make
	fi
fi

if test -z "$TIDY5_BIN"; then
	if command -v tidy5; then
		TIDY5_BIN=tidy5
	else
		echo "Missing required tidy5"
		exit 1
	fi
fi

rabbit="$umbrella/deps/rabbit"
$MAKE -C "$rabbit" web-manpages
			
srcdir="$rabbit/docs"
destdir=$(dirname "$0")

for src in "$srcdir"/*.html; do
	name=$(basename "$src" .html)
	dest="$destdir/$name.md"
	echo "src=$src" "dest=$dest" "name=$name"

	cat <<EOF > "$dest"
---
title: $name
---
EOF

	$TIDY5_BIN -qi --wrap 0 \
		-asxhtml \
		--show-body-only yes \
		--drop-empty-elements yes \
		--drop-empty-paras yes \
		--enclose-block-text yes \
		--enclose-text yes "$src" \
		| \
	awk '
	/<h[1-6]/ {
		if ($0 ~ /<h1/) {
			level = "#";
		} else if ($0 ~ /<h2/) {
			level = "##";
		} else if ($0 ~ /<h3/) {
			level = "###";
		} else if ($0 ~ /<h4/) {
			level = "####";
		} else if ($0 ~ /<h5/) {
			level = "#####";
		} else if ($0 ~ /<h6/) {
			level = "######";
		}

		id = $0;
		sub(/.*(id|name)="/, "", id);
		sub(/".*/, "", id);

		title = $0;
		sub(/ *<\/.*/, "", title);
		sub(/.*> */, "", title);

		if (id == "SEE_ALSO") {
			inject_echopid = 1;
		}

		print level, title, "{#" id "}";
		next;
	}
	/dt id="/ {
		id = $0;
		sub(/.*(id|name)="/, "", id);
		sub(/".*/, "", id);

		line = $0;
		sub(/id="[^"]*"/, "", line);
		print line;

		next;
	}
	/a class="permalink"/ {
		title = $0;
		sub(/ *<a [^>]*>/, "", title);
		sub(/<\/a>/, "", title);
		sub(/<br[^>]*>/, "", title);
		gsub(/>\*</, ">\\&ast;<", title);

		print level "#", title, "{#" id "}";
		next;
	}
	inject_echopid {
		inject_echopid = 0;
		line = $0
		sub(/<\/p>/, ", <a class=\"Xr\" href=\"rabbitmq-echopid.8\">rabbitmq-echopid(8)</a></p>", line);
		print line;
		next;
	}
	{
		line = $0;
		gsub(/{/, "\\&lcub;", line);
		gsub(/<li>/, "<li>\n", line);
		gsub(/<\/li>/, "\n</li>", line);
		gsub(/<\/ul>/, "</ul>\n", line);
		gsub(/<br[^>]*>/, "<br/>", line);
		gsub(/<\/div>]/, "</div>\n]", line);
		gsub(/style="[^"]*"/, "", line);
		print line;
		next;
	}
	' > "$dest"
done
