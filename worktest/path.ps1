$p = 'C:\worktest\Übung mit Leerzeichen'; $exe = 'C:\worktest\app\ferris-idea.exe'
$c = "$env:USERPROFILE\.config\ferris-idea"; New-Item -ItemType Directory -Force $c | Out-Null
Set-Content "$c\agent-permissions.toml" "[[workspace]]`npath = '$p'`nallow = [`"run`"]`n"
& $exe trust add $p
function Term([string]$cmd) { "> $cmd"; & $exe call $p terminal_command (@{ command = $cmd; dry_run = $false; timeout = 60 } | ConvertTo-Json -Compress) 2>&1 | Out-String }
New-Item -ItemType Directory -Force C:\tool-console, C:\tool-later | Out-Null
Set-Content C:\tool-console\from-console.cmd '@echo from-console found'; Set-Content C:\tool-later\from-later.cmd '@echo from-later found'
'== 1. PATH prepared in the console, program started from it'
$old = $env:Path; $env:Path = "C:\tool-console;$old"; $env:MYVAR = 'set-in-console'; from-console
Term 'from-console; Write-Output $env:MYVAR; git --version; (Get-Command git).Source'
$env:Path = $old
'== 2. a tool put on the user PATH after sign-in; this console does not know it'
[Environment]::SetEnvironmentVariable('Path', "$([Environment]::GetEnvironmentVariable('Path', 'User'));C:\tool-later", 'User')
if (Get-Command from-later -ErrorAction SilentlyContinue) { 'the console finds it' } else { 'the console does not find it' }
Term 'from-later'
'== 3. a Python environment, activated in the console'
python -m venv C:\venv; & C:\venv\Scripts\Activate.ps1; "console: $((Get-Command python).Source)"
Term '(Get-Command python).Source; Write-Output $env:VIRTUAL_ENV'
