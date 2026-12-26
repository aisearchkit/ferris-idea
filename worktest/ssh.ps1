# A throwaway SSH server on this machine only, with keys made here. The server is MSYS2's own package.
$ErrorActionPreference = 'Continue'; $d = 'C:\worktest\ssh-demo'; $m = 'C:\msys64\usr\bin'; $u = New-Object Text.UTF8Encoding $false
New-Item -ItemType Directory -Force "$d\files" | Out-Null; New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
"msys: $(Test-Path "$m\bash.exe")"
cmd /c "$m\bash.exe -lc `"pacman -Sy --noconfirm openssh`" 2>&1" | Select-Object -Last 3
& "$m\ssh-keygen.exe" -q -t ed25519 -N '""' -f "$d\hostkey"; & "$m\ssh-keygen.exe" -q -t ed25519 -N '""' -f "$d\id"
[IO.File]::WriteAllText("$d\allowed", [IO.File]::ReadAllText("$d\id.pub"), $u)
[IO.File]::AppendAllText("$HOME\.ssh\known_hosts", "[127.0.0.1]:2222 " + (([IO.File]::ReadAllText("$d\hostkey.pub") -split ' ')[0..1] -join ' ') + "`n", $u)
[IO.File]::WriteAllText("$d\sshd_config", "Port 2222`nListenAddress 127.0.0.1`nHostKey /c/worktest/ssh-demo/hostkey`nAuthorizedKeysFile /c/worktest/ssh-demo/allowed`nPasswordAuthentication no`nStrictModes no`nPidFile none`nLogLevel DEBUG1`n", $u)
[IO.File]::WriteAllText("$d\files\notiz.txt", "erste Zeile`nzweite Zeile`n", $u)
$s = Get-ChildItem -Recurse C:\msys64\usr -Filter sshd.exe | Select-Object -First 1 -ExpandProperty FullName; "server: $s"
$old = $env:PATH; $env:PATH = "$m;C:\Windows\System32;C:\Windows"; New-Item -ItemType Directory -Force C:\msys64\var\empty | Out-Null
"check: $(& $s -t -f /c/worktest/ssh-demo/sshd_config 2>&1)"
try { Start-Process $s -ArgumentList '-D','-f','/c/worktest/ssh-demo/sshd_config','-E','/c/worktest/ssh-demo/sshd.log' -WindowStyle Hidden } catch { "start: $_" }
Start-Sleep 3; $env:PATH = $old
# The program started next finds the client of Git for Windows first.
$env:PATH = 'C:\Program Files\Git\usr\bin;' + $env:PATH
"account: $env:USERNAME"
$t = & 'C:\Program Files\Git\usr\bin\ssh.exe' -o BatchMode=yes -i C:/worktest/ssh-demo/id -p 2222 "$env:USERNAME@127.0.0.1" 'pwd -P; uname; ls /c/worktest/ssh-demo/files' 2>&1; "by hand: $t"
"log: $(Get-Content "$d\sshd.log" -ErrorAction SilentlyContinue)"
