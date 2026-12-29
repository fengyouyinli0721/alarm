Option Explicit

Dim shell, files, alarm, command
Set shell = CreateObject("WScript.Shell")
Set files = CreateObject("Scripting.FileSystemObject")
alarm = files.BuildPath(files.GetParentFolderName(WScript.ScriptFullName), "sleep-alarm.ps1")
command = """%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe""" & _
          " -NoProfile -NonInteractive -ExecutionPolicy Bypass -STA -File """ & alarm & """"
If WScript.Arguments.Named.Exists("daily") Then
    ' Ignore delayed starts. Existing tasks with a bare /daily mean midnight.
    Dim scheduledTime, stamp, currentTime
    scheduledTime = WScript.Arguments.Named.Item("daily") & ""
    If scheduledTime = "" Then scheduledTime = "00:00"
    stamp = Now
    currentTime = Right("0" & Hour(stamp), 2) & ":" & Right("0" & Minute(stamp), 2)
    If currentTime <> scheduledTime Then WScript.Quit 0
Else
    command = command & " -Test"
End If

' Hide the console at process creation and return the exit code to Task Scheduler.
WScript.Quit shell.Run(command, 0, True)
