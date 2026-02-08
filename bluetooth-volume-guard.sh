#!/bin/bash
# Bluetooth Volume Guard - 事件驅動版
# 監聽音量變化事件，當超過閾值時自動調降到安全音量
#
# 使用方式：
# 1. 修改下方的 DEVICE_MAC 為你的藍牙耳機 MAC 地址
# 2. 根據需要調整 MAX_VOLUME 和 SAFE_VOLUME
# 3. 設定為 systemd user service 自動啟動

# ============== 設定區域 ==============

# 你的藍牙耳機 MAC 地址（用 bluetoothctl devices 查詢）
DEVICE_MAC="A8:37:59:13:B5:FA"

# 最大允許音量（百分比，超過此值會觸發調降）
MAX_VOLUME=30

# 安全音量（百分比，觸發後調降到此值）
SAFE_VOLUME=15

# ============== 程式邏輯 ==============

SINK_NAME="bluez_output.${DEVICE_MAC}"

check_and_limit_volume() {
    # 檢查裝置是否連接
    if ! pactl list sinks short 2>/dev/null | grep -q "$SINK_NAME"; then
        return
    fi

    # 取得目前音量
    local current=$(pactl get-sink-volume "$SINK_NAME" 2>/dev/null | grep -oP '\d+%' | head -1 | tr -d '%')

    if [ -n "$current" ] && [ "$current" -gt "$MAX_VOLUME" ]; then
        pactl set-sink-volume "$SINK_NAME" "${SAFE_VOLUME}%"
        echo "$(date): 音量從 ${current}% 調降至 ${SAFE_VOLUME}%"
    fi
}

# 啟動時先檢查一次
check_and_limit_volume

# 持續監聽 sink 變化事件
pactl subscribe 2>/dev/null | while read -r line; do
    if echo "$line" | grep -q "Event 'change' on sink"; then
        check_and_limit_volume
    fi
done
