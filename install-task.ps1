#Requires -Version 5.1
<#
.SYNOPSIS
    Install or update the daily 00:00 silent sleep alarm in Windows Task Scheduler.
.DESCRIPTION
    Registers a Windows Scheduled Task for the current user that runs sleep-alarm.ps1
    every day at 00:00 (midnight) with zero audio output and hidden console window.
#>
[CmdletBinding()]
param(
    [string]$TaskName = "SilentMidnightSleepAlarm",
    [string]$TriggerTime = "00:00"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$alarmScript = Join-Path $scriptDir "sleep-alarm.ps1"

$launcher = Join-Path $scriptDir "launch-alarm.vbs"
foreach ($path in @($alarmScript, $launcher)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "未找到闹钟脚本：$path"
    }
}

$parsedTime = [datetime]::ParseExact($TriggerTime, "HH:mm", [System.Globalization.CultureInfo]::InvariantCulture)

$argument = "//B //NoLogo `"$launcher`" /daily:$TriggerTime"
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\wscript.exe" -Argument $argument
$trigger = New-ScheduledTaskTrigger -Daily -At $parsedTime
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable:$false `
    -WakeToRun:$false `
    -MultipleInstances IgnoreNew `
    -ExecutionTimeLimit (New-TimeSpan -Hours 1)

$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Principal $principal `
    -Description "每天 $TriggerTime 无声弹窗提醒睡觉（不播放任何声音）" `
    -Force | Out-Null

Write-Host "✅ 已安装/更新定时任务：$TaskName" -ForegroundColor Green
Write-Host "   触发时间：每天 $TriggerTime"
Write-Host "   执行脚本：$alarmScript"
Write-Host "   音频模式：完全静音（仅置顶弹窗）"
