# Bluetooth Volume Guard

防止藍牙耳機音量意外過大，保護你的聽力。

當音量超過設定的閾值時，自動調降到安全音量。採用**事件驅動**機制，即時響應，幾乎零延遲。

## 功能特點

- **即時保護**：監聽 PulseAudio/PipeWire 音量變化事件，一旦超標立即調降
- **低資源消耗**：事件驅動，不是定時輪詢，幾乎不佔用 CPU
- **開機自啟**：透過 systemd user service 管理
- **可自訂**：輕鬆修改最大音量和安全音量閾值

## 系統需求

- Linux（PulseAudio 或 PipeWire）
- systemd
- `pactl` 命令（通常已預裝）

## 安裝步驟

### 1. 找到你的藍牙耳機 MAC 地址

```bash
# 列出已配對的藍牙裝置
bluetoothctl devices
```

輸出範例：
```
Device A8:37:59:13:B5:FA HUAWEI FreeBuds 6
Device D8:5A:28:2B:AF:4F MX Master 3S
```

記下你耳機的 MAC 地址（例如 `A8:37:59:13:B5:FA`）。

### 2. 確認耳機的 sink 名稱

連接耳機後，執行：

```bash
pactl list sinks short | grep bluez
```

輸出範例：
```
1105    bluez_output.A8:37:59:13:B5:FA    PipeWire    float32le 2ch 48000Hz    RUNNING
```

sink 名稱格式為 `bluez_output.<MAC地址>`（冒號保留）。

### 3. 下載並設定腳本

```bash
# 建立目錄
mkdir -p ~/.local/bin

# 下載腳本
curl -o ~/.local/bin/bluetooth-volume-guard.sh \
  https://raw.githubusercontent.com/123hi123/bluetooth-volume-guard/main/bluetooth-volume-guard.sh

# 設定執行權限
chmod +x ~/.local/bin/bluetooth-volume-guard.sh
```

### 4. 修改腳本中的設定

編輯 `~/.local/bin/bluetooth-volume-guard.sh`：

```bash
# 改成你的耳機 MAC 地址
DEVICE_MAC="A8:37:59:13:B5:FA"

# 最大允許音量（超過此值會觸發調降）
MAX_VOLUME=30

# 安全音量（觸發後調降到此值）
SAFE_VOLUME=15
```

### 5. 安裝 systemd 服務

```bash
# 建立 systemd user 目錄
mkdir -p ~/.config/systemd/user

# 下載 service 檔案
curl -o ~/.config/systemd/user/bluetooth-volume-guard.service \
  https://raw.githubusercontent.com/123hi123/bluetooth-volume-guard/main/bluetooth-volume-guard.service
```

**重要**：編輯 service 檔案，將 `ExecStart` 路徑改成你的用戶名：

```bash
# 編輯檔案
nano ~/.config/systemd/user/bluetooth-volume-guard.service

# 將 ExecStart 改成：
ExecStart=/home/你的用戶名/.local/bin/bluetooth-volume-guard.sh
```

### 6. 啟用服務

```bash
# 重新載入 systemd
systemctl --user daemon-reload

# 啟用並立即啟動
systemctl --user enable --now bluetooth-volume-guard.service

# 確認狀態
systemctl --user status bluetooth-volume-guard.service
```

## 使用方式

安裝完成後，服務會在每次登入時自動啟動。

### 測試

```bash
# 把音量調高（例如 35%）
pactl set-sink-volume bluez_output.你的MAC地址 35%

# 應該會立即被調回安全音量
pactl get-sink-volume bluez_output.你的MAC地址
```

### 管理指令

```bash
# 查看服務狀態
systemctl --user status bluetooth-volume-guard.service

# 查看即時日誌
journalctl --user -u bluetooth-volume-guard.service -f

# 暫時停止
systemctl --user stop bluetooth-volume-guard.service

# 重新啟動
systemctl --user start bluetooth-volume-guard.service

# 完全停用（開機不再自啟）
systemctl --user disable bluetooth-volume-guard.service
```

## 運作原理

```
┌─────────────────────────────────────────────────────────┐
│                    PulseAudio/PipeWire                  │
│                                                         │
│  使用者調整音量 ──► 觸發 sink change 事件               │
│                           │                             │
│                           ▼                             │
│              pactl subscribe 監聽到事件                 │
│                           │                             │
│                           ▼                             │
│              檢查目前音量是否 > MAX_VOLUME              │
│                           │                             │
│              是 ──► 調降到 SAFE_VOLUME                  │
│              否 ──► 不做任何事                          │
└─────────────────────────────────────────────────────────┘
```

## 為什麼選擇事件驅動？

| 方式 | 延遲 | CPU 使用 |
|------|------|----------|
| 定時輪詢（每 10 秒） | 最多 10 秒 | 較高 |
| **事件驅動** ✓ | **即時**（< 0.5 秒） | **極低** |

事件驅動不會錯過任何音量變化，而且幾乎不消耗系統資源。

## 授權

MIT License
