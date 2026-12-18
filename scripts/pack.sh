#!/usr/bin/env bash
# 构建飞牛应用包：package/ -> dist/home-ip-client-<version>.fpk + sha256
set -euo pipefail
cd "$(dirname "$0")/.."

manifest_get() {
    awk -F= -v key="$1" '
        $0 ~ "^"key"[[:space:]]*=" {
            value = $2
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
            print value
            exit
        }
    ' package/manifest
}

APPNAME=$(manifest_get appname)
VERSION=$(manifest_get version)
FNPACK_VERSION="${FNPACK_VERSION:-1.3.3}"
TOOLS=tools

if [ -z "${APPNAME}" ] || [ -z "${VERSION}" ]; then
    echo "无法从 package/manifest 读取 appname/version" >&2
    exit 1
fi

mkdir -p dist

if [ ! -x "${TOOLS}/fnpack" ]; then
    PLATFORM=$(uname -s | tr 'A-Z' 'a-z')
    ARCH=$(uname -m)
    case "${PLATFORM}-${ARCH}" in
        darwin-arm64)   target=darwin-arm64 ;;
        darwin-x86_64) target=darwin-amd64 ;;
        linux-arm64)   target=linux-arm64 ;;
        linux-x86_64)  target=linux-amd64 ;;
        *)
            echo "不支持的平台：${PLATFORM}-${ARCH}" >&2
            exit 1
            ;;
    esac
    mkdir -p "${TOOLS}"
    echo "下载 fnpack ${FNPACK_VERSION} (${target})"
    curl -fsSL -o "${TOOLS}/fnpack" "https://static2.fnnas.com/fnpack/fnpack-${FNPACK_VERSION}-${target}"
    chmod +x "${TOOLS}/fnpack"
fi

# fnpack 将 .fpk 输出到当前工作目录
( cd dist && ../"${TOOLS}/fnpack" build -d "../package" --nosign )

mv "dist/${APPNAME}.fpk" "dist/${APPNAME}-${VERSION}.fpk"
if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "dist/${APPNAME}-${VERSION}.fpk" > "dist/${APPNAME}-${VERSION}.fpk.sha256"
else
    sha256sum "dist/${APPNAME}-${VERSION}.fpk" > "dist/${APPNAME}-${VERSION}.fpk.sha256"
fi

echo "生成完成：dist/${APPNAME}-${VERSION}.fpk"
