' Xotira: terminalsiz ishga tushirish
Dim d
d = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File """ & d & "\Xotira.ps1""", 0, False
