#Requires -Version 5.1
<#
.SYNOPSIS
    Silent Midnight Sleep Alarm (无声睡觉弹窗提醒)
.DESCRIPTION
    Displays a silent, topmost WPF popup reminder at midnight (00:00) without playing any sound.
    Supports snoozing (e.g., 5/10/15 minutes) and direct dismissal.
#>
[CmdletBinding()]
param(
    [switch]$Test,
    [int]$SnoozeMinutes = 0,
    [string]$Title = "夜深了，该睡觉啦 🌙",
    [string]$Message = "现在已经晚上 12 点了，放下手头的事，早点休息保护好身体。"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Ensure STA apartment state for WPF
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    $scriptPath = $MyInvocation.MyCommand.Path
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-STA', '-File', "`"$scriptPath`"")
    if ($Test) { $argList += '-Test' }
    if ($SnoozeMinutes -gt 0) { $argList += @('-SnoozeMinutes', $SnoozeMinutes) }
    $argList += @('-Title', "`"$Title`"", '-Message', "`"$Message`"")
    Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -WindowStyle Hidden
    exit 0
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

function Start-SnoozeTimer {
    param([int]$Minutes)
    $scriptPath = $MyInvocation.MyCommand.Path
    if (-not $scriptPath) { $scriptPath = $PSCommandPath }
    $escapedScript = $scriptPath.Replace("'", "''")
    $cmd = "Start-Sleep -Seconds $($Minutes * 60); & '$escapedScript' -SnoozeMinutes $Minutes"
    Start-Process -FilePath 'powershell.exe' -ArgumentList @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-WindowStyle', 'Hidden',
        '-STA',
        '-Command', $cmd
    ) -WindowStyle Hidden
}

function Show-SilentSleepPopup {
    param(
        [string]$PopupTitle,
        [string]$PopupMessage,
        [bool]$IsTest,
        [int]$FromSnooze
    )

    $nowStr = (Get-Date).ToString('HH:mm')
    $badgeText = if ($IsTest) {
        "测试预览 · 完全静音"
    } elseif ($FromSnooze -gt 0) {
        "稍后提醒已到 · 完全静音"
    } else {
        "每日 00:00 定时提醒 · 完全静音"
    }

    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="睡觉提醒"
        Width="440"
        Height="290"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        Topmost="True"
        ShowInTaskbar="True"
        ResizeMode="NoResize">
    <Border CornerRadius="18"
            Background="#F7161B2E"
            BorderBrush="#406384FF"
            BorderThickness="1.2"
            Margin="14">
        <Border.Effect>
            <DropShadowEffect Color="#000000" BlurRadius="24" ShadowDepth="6" Opacity="0.55"/>
        </Border.Effect>
        <Grid Margin="24,20,24,20">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- Top Bar: Badge & Time -->
            <DockPanel Grid.Row="0" Margin="0,0,0,12">
                <Border Background="#263B5998" CornerRadius="10" Padding="10,4" DockPanel.Dock="Left">
                    <TextBlock x:Name="BadgeText" Foreground="#A5C0FF" FontSize="12" FontWeight="SemiBold"/>
                </Border>
                <TextBlock x:Name="ClockText"
                           DockPanel.Dock="Right"
                           HorizontalAlignment="Right"
                           VerticalAlignment="Center"
                           Foreground="#8D9BB9"
                           FontSize="13"
                           FontFamily="Consolas"/>
            </DockPanel>

            <!-- Title -->
            <TextBlock x:Name="TitleText"
                       Grid.Row="1"
                       Foreground="#F4F7FF"
                       FontSize="22"
                       FontWeight="Bold"
                       FontFamily="Microsoft YaHei UI"
                       TextWrapping="Wrap"
                       Margin="0,0,0,10"/>

            <!-- Message -->
            <TextBlock x:Name="MessageText"
                       Grid.Row="2"
                       Foreground="#C6D0E8"
                       FontSize="14.5"
                       LineHeight="22"
                       FontFamily="Microsoft YaHei UI"
                       TextWrapping="Wrap"
                       VerticalAlignment="Top"/>

            <!-- Buttons -->
            <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
                <Button x:Name="Snooze5Btn"
                        Content="5分钟后再提醒"
                        Height="36"
                        Padding="14,0"
                        Margin="0,0,8,0"
                        Background="#28334E"
                        Foreground="#DCE6FF"
                        BorderBrush="#3D4E76"
                        BorderThickness="1"
                        FontFamily="Microsoft YaHei UI"
                        FontSize="13"
                        Cursor="Hand"/>
                <Button x:Name="Snooze15Btn"
                        Content="15分钟后"
                        Height="36"
                        Padding="14,0"
                        Margin="0,0,10,0"
                        Background="#28334E"
                        Foreground="#DCE6FF"
                        BorderBrush="#3D4E76"
                        BorderThickness="1"
                        FontFamily="Microsoft YaHei UI"
                        FontSize="13"
                        Cursor="Hand"/>
                <Button x:Name="DismissBtn"
                        Content="知道了，去睡觉"
                        Height="36"
                        Padding="18,0"
                        Background="#4F7CFF"
                        Foreground="#FFFFFF"
                        BorderThickness="0"
                        FontFamily="Microsoft YaHei UI"
                        FontSize="13"
                        FontWeight="SemiBold"
                        Cursor="Hand"/>
            </StackPanel>
        </Grid>
    </Border>
</Window>
"@

    $reader = New-Object System.Xml.XmlNodeReader ([xml]$xaml)
    $window = [Windows.Markup.XamlReader]::Load($reader)

    $window.FindName('BadgeText').Text = $badgeText
    $window.FindName('ClockText').Text = $nowStr
    $window.FindName('TitleText').Text = $PopupTitle
    $window.FindName('MessageText').Text = $PopupMessage

    # Allow dragging the frameless window
    $window.Add_MouseLeftButtonDown({
        if ($_.ButtonState -eq [System.Windows.Input.MouseButtonState]::Pressed) {
            $window.DragMove()
        }
    })

    $script:selectedSnooze = 0

    $window.FindName('DismissBtn').Add_Click({
        $script:selectedSnooze = 0
        $window.Close()
    })

    $window.FindName('Snooze5Btn').Add_Click({
        $script:selectedSnooze = 5
        $window.Close()
    })

    $window.FindName('Snooze15Btn').Add_Click({
        $script:selectedSnooze = 15
        $window.Close()
    })

    # Press Escape to close silently
    $window.Add_KeyDown({
        param($sender, $e)
        if ($e.Key -eq [System.Windows.Input.Key]::Escape) {
            $script:selectedSnooze = 0
            $window.Close()
        }
    })

    # Activate silently (no SystemSounds, no beep)
    $window.Add_Loaded({
        $window.Activate() | Out-Null
    })

    $null = $window.ShowDialog()

    if ($script:selectedSnooze -gt 0) {
        Start-SnoozeTimer -Minutes $script:selectedSnooze
    }
}

Show-SilentSleepPopup -PopupTitle $Title -PopupMessage $Message -IsTest:$Test -FromSnooze $SnoozeMinutes
