# Checks and unpacks the ZIP under test and makes a small throwaway project.
param([string]$From, [string]$Root = 'C:\worktest')
$ErrorActionPreference = 'Stop'
$zip = (Get-ChildItem "$From\*windows-x86_64-unsigned.zip").FullName
$want = ((Get-Content (Get-ChildItem "$From\*.sha256").FullName) -split ' ')[0]
$is = (Get-FileHash $zip).Hash.ToLower(); "sha256 $is"; if ($is -ne $want) { throw 'the checksum is wrong' }
New-Item -ItemType Directory -Force $Root | Out-Null
Copy-Item $zip $Root; $zip = (Get-ChildItem "$Root\*.zip").FullName
Set-Content $zip -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3"   # marked as a download
Expand-Archive $zip "$Root\app"
Move-Item "$Root\app\*\*" "$Root\app"
$p = "$Root\Übung mit Leerzeichen"; New-Item -ItemType Directory -Force "$p\src" | Out-Null
$u = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$p\crlf.txt", "eins`r`nzwei`r`ndrei`r`n", $u)
[IO.File]::WriteAllText("$p\lf.txt", "one`ntwo`nthree`n", $u)
[IO.File]::WriteAllText("$p\README.md", "# Demo`n`nA needle in the readme.`n", $u)
[IO.File]::WriteAllText("$p\src\main.rs", "fn main() {`n    println!(`"needle`");`n}`n", $u)
[IO.File]::WriteAllText("$p\src\hello.py", "def hello():`n    return `"needle`"`n", $u)
[IO.File]::WriteAllText("$p\src\lauf.py", "import sys`nprint('gelaufen', 'äöü')`nprint('Fehlertext', file=sys.stderr)`n", $u)
Set-Location $p; $ErrorActionPreference = 'Continue'
git init -q -b main .; git config user.name Tester; git config user.email tester@example.com
git config core.autocrlf false; git add .; git commit -q -m 'First'; git log --oneline
# A commit hook written as a script, as most are: it notes that it ran and refuses a message with "verboten".
[IO.File]::WriteAllText("$p\.git\hooks\commit-msg", "#!/bin/sh`necho ran >> .git/hook-ran.txt`nif grep -q verboten `"`$1`"; then echo 'the hook says no'; exit 1; fi`n", $u)
[Environment]::SetEnvironmentVariable('Path', "$([Environment]::GetEnvironmentVariable('Path', 'User'));C:\tool-later", 'User')
New-Item -ItemType Directory -Force C:\tool-later | Out-Null; Set-Content C:\tool-later\from-later.cmd '@echo from-later found'
$c = "$Root\cargo-demo"; New-Item -ItemType Directory -Force "$c\src" | Out-Null
[IO.File]::WriteAllText("$c\Cargo.toml", "[package]`nname = `"demo`"`nversion = `"0.1.0`"`nedition = `"2024`"`n", $u)
[IO.File]::WriteAllText("$c\src\main.rs", "fn helper() -> i32 {`n    42`n}`n`nfn main() {`n    println!(`"cargo sagt {}`", helper());`n}`n`n#[test]`nfn rechnet() {`n    assert_eq!(helper(), 42);`n}`n", $u)
New-Item -ItemType Directory -Force "$c\.ferris-idea" | Out-Null
[IO.File]::WriteAllText("$c\.ferris-idea\run.toml", "[[run]]`nname = `"cargo run`"`ncommand = [`"cargo`", `"run`"]`n`n[[run]]`nname = `"cargo test`"`ncommand = [`"cargo`", `"test`"]`n", $u)
$n = "$Root\npm-demo"; New-Item -ItemType Directory -Force "$n\.ferris-idea" | Out-Null
[IO.File]::WriteAllText("$n\package.json", "{`n  `"name`": `"demo`",`n  `"version`": `"1.0.0`",`n  `"scripts`": { `"start`": `"node index.js`" }`n}`n", $u)
[IO.File]::WriteAllText("$n\index.js", "console.log('npm sagt äöü');`n", $u)
[IO.File]::WriteAllText("$n\.ferris-idea\run.toml", "[[run]]`nname = `"npm start`"`ncommand = [`"npm`", `"start`"]`n", $u)
$d = "$Root\db-demo"; New-Item -ItemType Directory -Force $d | Out-Null
python -c "import sqlite3; c=sqlite3.connect(r'$d\kunden.sqlite'); c.execute('create table kunden(id integer primary key, name text)'); c.executemany('insert into kunden(name) values(?)', [('Ada',),('Grace',)]); c.commit()"
[IO.File]::WriteAllText("$d\frage.sql", "select * from kunden;`n", $u)

$j = "$Root\java-demo"; New-Item -ItemType Directory -Force $j | Out-Null
[IO.File]::WriteAllText("$j\Haupt.java", "public class Haupt {`n    public static void main(String[] args) {`n        int zahl = 42;`n        System.out.println(`"java sagt `" + zahl);`n    }`n}`n", $u)
$g = "$Root\go-demo"; New-Item -ItemType Directory -Force $g | Out-Null
[IO.File]::WriteAllText("$g\go.mod", "module demo`n`ngo 1.22`n", $u)
[IO.File]::WriteAllText("$g\main.go", "package main`n`nimport `"fmt`"`n`nfunc main() {`n`tzahl := 42`n`tfmt.Println(`"go sagt`", zahl)`n}`n", $u)
Set-Content C:\tool-later\claude.cmd '@echo stand-in for the command line tool %*'
