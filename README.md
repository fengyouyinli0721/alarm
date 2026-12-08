# Silent Midnight Sleep Alarm（晚上 12 点无声睡觉弹窗提醒）

一个轻量级 Windows 本地无声闹钟程序：每天 **00:00（晚上 12 点）** 准时弹出置顶提醒窗口，**全程不播放任何提示音或系统音效**，不打扰同屋/深夜环境。

## 特性

- **零依赖**：直接使用 Windows 自带 PowerShell + WPF，无需安装 Python/Node.js。
- **完全静音**：纯置顶弹窗提醒，不调用任何音频接口或系统提示音。
- **表情包弹窗**：自动从 `C:\Users\64868\Documents\galgame表情包` 随机挑选一张表情包作为弹窗主图，支持点击图片或「换一张」按钮切换，也可通过 `-MemeDir` / `-MemeFile` 指定目录或固定图片。
- **每日定时**：通过 Windows 任务计划程序（Task Scheduler）每天 `00:00` 准时触发，无需常驻后台占内存。
- **支持稍后提醒**：弹窗支持「5分钟后」「15分钟后」以及「知道了，去睡觉」（按 `Esc` 也可关闭，支持鼠标拖动窗口）。

## 文件说明

- `sleep-alarm.ps1`：无声置顶 WPF 弹窗主程序。
- `install-task.ps1` / `install.bat`：注册或更新每日 `00:00` 的 Windows 计划任务（任务名 `SilentMidnightSleepAlarm`）。
- `uninstall-task.ps1` / `uninstall.bat`：卸载该 Windows 计划任务。
- `test-popup.bat`：立即预览一次无声弹窗效果。

## 使用方法

1. **安装每日 00:00 定时任务**：双击 `install.bat`，或在 PowerShell 中运行：
   ```powershell
   .\install-task.ps1
   ```
   如需自定义提醒时间（例如 `23:30`）：
   ```powershell
   .\install-task.ps1 -TriggerTime "23:30"
   ```
2. **立即测试弹窗**：双击 `test-popup.bat`，或运行：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File .\sleep-alarm.ps1 -Test
   ```
3. **卸载定时任务**：双击 `uninstall.bat`，或运行：
   ```powershell
   .\uninstall-task.ps1
   ```
