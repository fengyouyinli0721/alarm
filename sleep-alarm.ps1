#Requires -Version 5.1
<#
.SYNOPSIS
    Silent Midnight Sleep Alarm (无声睡觉表情包弹窗提醒)
.DESCRIPTION
    Displays a silent, topmost WPF popup reminder at midnight (00:00) with a meme image
    from the configured folder without playing any sound.
    Supports snoozing (5/15 minutes), switching meme images, and direct dismissal.
#>
[CmdletBinding()]
param(
    [switch]$Test,
    [int]$SnoozeMinutes = 0,
    [string]$Title = "夜深了，该睡觉啦 🌙",
    [string]$Message = "现在已经晚上 12 点了，放下手头的事，早点休息保护好身体。",
    [string]$MemeDir = "C:\Users\64868\Documents\galgame表情包",
    [string]$MemeFile = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Start-AlarmProcess {
    param([string[]]$ArgumentList)
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $info.Arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -STA ' + ($ArgumentList -join ' ')
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    [System.Diagnostics.Process]::Start($info).Dispose()
}

# Ensure STA apartment state for WPF
if ([System.Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    $scriptPath = $MyInvocation.MyCommand.Path
    $argList = @('-File', "`"$scriptPath`"")
    if ($Test) { $argList += '-Test' }
    if ($SnoozeMinutes -gt 0) { $argList += @('-SnoozeMinutes', $SnoozeMinutes) }
    $argList += @('-Title', "`"$Title`"", '-Message', "`"$Message`"", '-MemeDir', "`"$MemeDir`"")
    if (-not [string]::IsNullOrWhiteSpace($MemeFile)) {
        $argList += @('-MemeFile', "`"$MemeFile`"")
    }
    Start-AlarmProcess -ArgumentList $argList
    exit 0
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

function Get-MemeFiles {
    param([string]$Directory)
    if ([string]::IsNullOrWhiteSpace($Directory) -or -not (Test-Path -LiteralPath $Directory)) {
        return @()
    }
    $exts = @('.png', '.jpg', '.jpeg', '.webp', '.bmp', '.gif')
    return @(
        Get-ChildItem -LiteralPath $Directory -File -ErrorAction SilentlyContinue |
        Where-Object { $exts -contains $_.Extension.ToLowerInvariant() } |
        Sort-Object Name
    )
}

function Select-MemeImagePath {
    param(
        [string]$Directory,
        [string]$SpecificFile,
        [string]$ExcludePath = ""
    )

    if (-not [string]::IsNullOrWhiteSpace($SpecificFile) -and (Test-Path -LiteralPath $SpecificFile)) {
        return $SpecificFile
    }

    $files = @(Get-MemeFiles -Directory $Directory)
    if ($files.Count -eq 0) {
        return $null
    }

    if ($files.Count -gt 1 -and -not [string]::IsNullOrWhiteSpace($ExcludePath)) {
        $candidates = @($files | Where-Object { $_.FullName -ne $ExcludePath })
        if ($candidates.Count -gt 0) {
            return ($candidates | Get-Random).FullName
        }
    }

    return ($files | Get-Random).FullName
}

function Load-BitmapImage {
    param([string]$ImagePath)
    if ([string]::IsNullOrWhiteSpace($ImagePath) -or -not (Test-Path -LiteralPath $ImagePath)) {
        return $null
    }
    try {
        $bitmap = New-Object System.Windows.Media.Imaging.BitmapImage
        $bitmap.BeginInit()
        $bitmap.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $bitmap.UriSource = New-Object System.Uri($ImagePath, [System.UriKind]::Absolute)
        $bitmap.EndInit()
        $bitmap.Freeze()
        return $bitmap
    } catch {
        return $null
    }
}

function Start-SnoozeTimer {
    param(
        [int]$Minutes,
        [string]$Dir,
        [string]$File
    )
    $scriptPath = $PSCommandPath
    $escapedScript = $scriptPath.Replace("'", "''")
    $escapedDir = $Dir.Replace("'", "''")
    $fileArg = ""
    if (-not [string]::IsNullOrWhiteSpace($File)) {
        $escapedFile = $File.Replace("'", "''")
        $fileArg = " -MemeFile '$escapedFile'"
    }
    $cmd = "Start-Sleep -Seconds $($Minutes * 60); & '$escapedScript' -SnoozeMinutes $Minutes -MemeDir '$escapedDir'$fileArg"
    Start-AlarmProcess -ArgumentList @('-Command', "`"$cmd`"")
}

function Show-SilentSleepPopup {
    param(
        [string]$PopupTitle,
        [string]$PopupMessage,
        [bool]$IsTest,
        [int]$FromSnooze,
        [string]$Dir,
        [string]$SpecificFile
    )

    $nowStr = (Get-Date).ToString('HH:mm')
    $badgeText = if ($IsTest) {
        "测试预览 · 完全静音"
    } elseif ($FromSnooze -gt 0) {
        "稍后提醒已到 · 完全静音"
    } else {
        "每日 00:00 定时提醒 · 完全静音"
    }

    $script:currentMemePath = Select-MemeImagePath -Directory $Dir -SpecificFile $SpecificFile
    $initialBitmap = Load-BitmapImage -ImagePath $script:currentMemePath
    $hasImage = ($null -ne $initialBitmap)

    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="睡觉提醒"
        Width="480"
        SizeToContent="Height"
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
        <Grid Margin="22,18,22,20">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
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

            <!-- Meme Image Container -->
            <Border x:Name="MemeContainer"
                    Grid.Row="1"
                    CornerRadius="12"
                    Background="#101526"
                    BorderBrush="#334F7CFF"
                    BorderThickness="1"
                    Padding="4"
                    Margin="0,0,0,14"
                    MaxHeight="280">
                <Image x:Name="MemeImage"
                       Stretch="Uniform"
                       MaxHeight="270"
                       HorizontalAlignment="Center"
                       VerticalAlignment="Center"
                       RenderOptions.BitmapScalingMode="HighQuality"
                       Cursor="Hand"
                       ToolTip="点击换一张表情包"/>
            </Border>

            <!-- Title -->
            <TextBlock x:Name="TitleText"
                       Grid.Row="2"
                       Foreground="#F4F7FF"
                       FontSize="20"
                       FontWeight="Bold"
                       FontFamily="Microsoft YaHei UI"
                       TextWrapping="Wrap"
                       Margin="0,0,0,6"/>

            <!-- Message -->
            <TextBlock x:Name="MessageText"
                       Grid.Row="3"
                       Foreground="#C6D0E8"
                       FontSize="14"
                       LineHeight="21"
                       FontFamily="Microsoft YaHei UI"
                       TextWrapping="Wrap"
                       Margin="0,0,0,16"/>

            <!-- Buttons -->
            <DockPanel Grid.Row="4">
                <Button x:Name="NextMemeBtn"
                        DockPanel.Dock="Left"
                        Content="换一张"
                        Height="36"
                        Padding="12,0"
                        Background="#222C45"
                        Foreground="#A9BEFF"
                        BorderBrush="#364770"
                        BorderThickness="1"
                        FontFamily="Microsoft YaHei UI"
                        FontSize="12.5"
                        Cursor="Hand"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                    <Button x:Name="Snooze5Btn"
                            Content="5分钟后"
                            Height="36"
                            Padding="12,0"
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
                            Padding="12,0"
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
                            Padding="16,0"
                            Background="#4F7CFF"
                            Foreground="#FFFFFF"
                            BorderThickness="0"
                            FontFamily="Microsoft YaHei UI"
                            FontSize="13"
                            FontWeight="SemiBold"
                            Cursor="Hand"/>
                </StackPanel>
            </DockPanel>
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

    $memeContainer = $window.FindName('MemeContainer')
    $memeImage = $window.FindName('MemeImage')
    $nextMemeBtn = $window.FindName('NextMemeBtn')

    if ($hasImage) {
        $memeImage.Source = $initialBitmap
    } else {
        $memeContainer.Visibility = [System.Windows.Visibility]::Collapsed
        $nextMemeBtn.Visibility = [System.Windows.Visibility]::Collapsed
    }

    $switchMeme = {
        $nextPath = Select-MemeImagePath -Directory $Dir -SpecificFile "" -ExcludePath $script:currentMemePath
        $nextBmp = Load-BitmapImage -ImagePath $nextPath
        if ($null -ne $nextBmp) {
            $script:currentMemePath = $nextPath
            $memeImage.Source = $nextBmp
            $memeContainer.Visibility = [System.Windows.Visibility]::Visible
        }
    }

    $nextMemeBtn.Add_Click($switchMeme)
    $memeImage.Add_MouseLeftButtonUp({
        param($sender, $e)
        $e.Handled = $true
        & $switchMeme
    })

    # Allow dragging the frameless window (ignore clicks on buttons/image)
    $window.Add_MouseLeftButtonDown({
        param($sender, $e)
        if ($e.ButtonState -eq [System.Windows.Input.MouseButtonState]::Pressed -and $e.OriginalSource -ne $memeImage) {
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
        Start-SnoozeTimer -Minutes $script:selectedSnooze -Dir $Dir -File $SpecificFile
    }
}

Show-SilentSleepPopup -PopupTitle $Title -PopupMessage $Message -IsTest:$Test -FromSnooze $SnoozeMinutes -Dir $MemeDir -SpecificFile $MemeFile
