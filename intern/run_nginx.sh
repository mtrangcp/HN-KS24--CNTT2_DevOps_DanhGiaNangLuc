#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
set -eu

site_dir=$(CDPATH= cd -- "$(dirname -- "$0")/site" && pwd)
if command -v cygpath >/dev/null 2>&1; then
    site_dir=$(cygpath -m "$site_dir")
fi
if docker container inspect nginx-tinh >/dev/null 2>&1; then
    docker rm -f nginx-tinh
fi

MSYS2_ARG_CONV_EXCL='*' docker run -d --name nginx-tinh --restart always \
    -p 8083:80 --mount "type=bind,source=$site_dir,target=/usr/share/nginx/html,readonly" \
    nginx:1.26-alpine
