#!/bin/bash
# HOME.IP 飞牛客户端守护进程
# 服务端从 CF-Connecting-IP 读取设备公网 IP，客户端只负责定期上报设备名称与 MAC。

set -u

CONFIG_FILE="${TRIM_PKGETC:-/tmp/home-ip-client}/client.conf"
PID_FILE="${TRIM_PKGVAR:-/tmp/home-ip-client}/app.pid"
LOG_FILE="${TRIM_PKGVAR:-/tmp/home-ip-client}/info.log"
STATUS_FILE="${TRIM_PKGVAR:-/tmp/home-ip-client}/status.json"

SERVER_URL=""
DEVICE_NAME="fnos"
PASSWORD=""
INTERVAL=300

log_msg() {
    mkdir -p "${TRIM_PKGVAR:-/tmp/home-ip-client}" 2>/dev/null
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "${LOG_FILE}"
}

# 配置文件由 cmd/install_callback 写入，格式为 KEY="value"，可直接 source
load_config() {
    if [ -f "${CONFIG_FILE}" ]; then
        # shellcheck disable=SC1090
        . "${CONFIG_FILE}"
    fi
    if [ -z "${SERVER_URL:-}" ] || [ -z "${PASSWORD:-}" ]; then
        log_msg "配置缺失或未填写服务端地址/访问密码，请先在应用设置中补全"
        exit 1
    fi
    INTERVAL="${INTERVAL:-300}"
    case "${INTERVAL}" in
        ''|*[!0-9]*) INTERVAL=300 ;;
    esac
}

# 转义 JSON 字符串字面量中的特殊字符
json_escape() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    printf '%s' "${value}"
}

# 默认路由出口网卡的 MAC；取不到时退回第一张非 lo 网卡
get_mac() {
    local iface=""
    iface=$(ip route show default 2>/dev/null | awk '/^default/ {print $5; exit}' || true)
    if [ -z "${iface}" ] || [ ! -d "/sys/class/net/${iface}" ]; then
        iface=$(ls /sys/class/net 2>/dev/null | grep -v '^lo$' | head -n 1 || true)
    fi
    if [ -n "${iface}" ] && [ -r "/sys/class/net/${iface}/address" ]; then
        cat "/sys/class/net/${iface}/address" 2>/dev/null || true
    fi
}

report_once() {
    local mac payload code body now
    mac=$(get_mac)
    payload=$(printf '{"deviceName":"%s","mac":"%s"}' \
        "$(json_escape "${DEVICE_NAME}")" "$(json_escape "${mac}")")
    body=$(mktemp)
    code=$(curl -sS --max-time 20 -o "${body}" -w '%{http_code}' \
        -H 'Content-Type: application/json' \
        -H "Authorization: Bearer ${PASSWORD}" \
        --data "${payload}" \
        "${SERVER_URL%/}/api/ip" 2>>"${LOG_FILE}" || true)
    now=$(date '+%Y-%m-%dT%H:%M:%S%z')
    case "${code}" in
        200)
            log_msg "上报成功：${DEVICE_NAME}（IP 由服务端记录）"
            ;;
        401)
            log_msg "上报失败：访问密码错误（401），请在应用设置中核对"
            ;;
        403)
            log_msg "上报失败：被服务端拒绝（403），可能不在地区白名单或 IP 已被封禁"
            ;;
        000)
            log_msg "上报失败：无法连接服务端 ${SERVER_URL}"
            ;;
        *)
            log_msg "上报失败：HTTP ${code} $(head -c 200 "${body}" 2>/dev/null | tr -d '\n')"
            ;;
    esac
    rm -f "${body}"
    printf '{"lastReportAt":"%s","httpCode":"%s","deviceName":"%s"}\n' \
        "${now}" "${code}" "$(json_escape "${DEVICE_NAME}")" > "${STATUS_FILE}" 2>/dev/null || true
}

main() {
    load_config
    mkdir -p "${TRIM_PKGVAR:-/tmp/home-ip-client}" 2>/dev/null
    log_msg "守护进程启动：设备 ${DEVICE_NAME}，间隔 ${INTERVAL} 秒，服务端 ${SERVER_URL}"
    while true; do
        report_once
        sleep "${INTERVAL}"
    done
}

main "$@"
