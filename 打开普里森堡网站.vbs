Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")
launcher = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "版本2.0\打开普里森堡网页.vbs")
shell.Run "wscript.exe " & Chr(34) & launcher & Chr(34), 0, False
