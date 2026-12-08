#Requires -Version 5.1
<#
.SYNOPSIS
    Remove the SilentMidnightSleepAlarm task from Windows Task Scheduler.
#>
[CmdletBinding()]
param(
    [string]$TaskName = "SilentMidnightSleepAlarm"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$existing = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($null -eq $existing) {
    Write-Host "未找到定时任务：$TaskName（无需卸载）" -ForegroundColor Yellow
    exit 0
}

Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
Write-Host "🗑️ 已卸载定时任务：$TaskName" -ForegroundColor Green
