$ErrorActionPreference = "Stop"

# Kich hoat can quyen Administrator. Windows khong the nang quyen tai cho,
# nen mo mot cua so PowerShell elevated moi va tiep tuc menu o do.
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $cmd = "iex (irm 'https://raw.githubusercontent.com/quyen2867/Activation-Tool/main/launcher.ps1')"
    # Neu duoc goi tu wrapper Vercel cu (powershell -> cmd FAT_AIO.cmd -> powershell),
    # ghi nho cua so terminal goc de cua so Admin moi dong no sau khi khoi dong.
    $closePid = 0
    try {
        $me = Get-CimInstance Win32_Process -Filter ("ProcessId=" + $PID)
        $parent = Get-CimInstance Win32_Process -Filter ("ProcessId=" + $me.ParentProcessId)
        if ($parent -and $parent.Name -match '^cmd\.exe$' -and $parent.CommandLine -match 'FAT_AIO\.cmd') {
            $grand = Get-CimInstance Win32_Process -Filter ("ProcessId=" + $parent.ParentProcessId)
            if ($grand -and $grand.Name -match '^(powershell|pwsh)\.exe$') { $closePid = [int]$grand.ProcessId }
        }
    } catch { }
    if ($closePid -gt 0) { $env:FAT_CLOSE_PID = [string]$closePid }
    $launched = $false
    try {
        Start-Process -FilePath $psExe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', ('"' + $cmd + '"') -Verb RunAs
        $launched = $true
    } catch {
        Write-Host ("[!] Khong the mo cua so Administrator: " + $_.Exception.Message) -ForegroundColor Red
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
    if ($launched -and $env:FAT_AUTO_CLOSE -eq "1") { exit }
    return
}

if ($env:FAT_CLOSE_PID) {
    try {
        $closePid = [int]$env:FAT_CLOSE_PID
        $oldProc = Get-Process -Id $closePid -ErrorAction SilentlyContinue
        if ($oldProc -and $oldProc.ProcessName -match '^(powershell|pwsh)$') {
            Stop-Process -Id $closePid -Force -ErrorAction SilentlyContinue
        }
    } catch { }
    $env:FAT_CLOSE_PID = ""
}

$host.UI.RawUI.WindowTitle = "Freddy Activation Menu"
Clear-Host
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "      QUYEN'S ACTIVATION SCRIPT          " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host " [1] Kich hoat Windows (Vinh vien)"
Write-Host " [2] Kich hoat Office (Vinh vien)"
Write-Host " [3] Check ban quyen (xem da kich hoat chua)"
Write-Host " [0] Thoat"
Write-Host "==========================================" -ForegroundColor Cyan
$choice = Read-Host "Chon chuc nang cua ban (1, 2, 3 hoac 0)"

if ($choice -eq "0") { return }
if ($choice -eq "1") {
    $url = "https://raw.githubusercontent.com/quyen2867/Activation-Tool/main/MAS/All-In-One-Version-KL/MAS_AIO.upstream.cmd"
    $masArgs = "/HWID"
}
elseif ($choice -eq "2") {
    $url = "https://raw.githubusercontent.com/quyen2867/Activation-Tool/main/MAS/All-In-One-Version-KL/MAS_AIO.upstream.cmd"
    $masArgs = "/Ohook"
}
elseif ($choice -eq "3") {
    $url = "https://raw.githubusercontent.com/quyen2867/Activation-Tool/main/MAS/Separate-Files-Version/Check_Activation_Status.cmd"
    $masArgs = ""
}
else {
    Write-Host "[!] Lua chon khong hop le. Chi chon 1, 2, 3 hoac 0." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

Write-Host "[*] Dang tai cong cu moi nhat..." -ForegroundColor Yellow

$rand = [Guid]::NewGuid().Guid
$temp = Join-Path $env:TEMP ("FAT_" + $rand + ".cmd")

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $response = Invoke-RestMethod -Uri $url
} catch {
    Write-Host ("[!] Tai MAS that bai: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host "[!] Kiem tra mang roi chay lai." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

if (-not $response -or $response.Length -lt 20000) {
    Write-Host "[!] Noi dung tai ve khong hop le (qua ngan hoac rong)." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

if ($choice -eq "3" -and $response -notmatch 'Check-Activation-Status') {
    Write-Host "[!] Noi dung tai ve khong phai Check Activation Status." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}
if ($choice -ne "3" -and $response -notmatch '@set masver=') {
    Write-Host "[!] Noi dung tai ve khong phai MAS AIO." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

try {
    $prefix = "@::: " + $rand + [Environment]::NewLine
    Set-Content -Path $temp -Value ($prefix + $response)
} catch {
    Write-Host ("[!] Khong ghi duoc file tam: " + $_.Exception.Message) -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

if (-not (Test-Path -LiteralPath $temp)) {
    Write-Host "[!] Khong tim thay file sau khi ghi. Co the antivirus da xoa file." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

$file = Get-Item -LiteralPath $temp
if ($file.Length -lt 20000) {
    Write-Host ("[!] File ghi ra khong hop le (" + $file.Length + " bytes).") -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}
Write-Host ("[*] Tai thanh cong (" + $file.Length + " bytes). Dang chay...") -ForegroundColor Green

try { Unblock-File -LiteralPath $temp -ErrorAction Stop } catch { }

$cmdExe = Join-Path (Join-Path $env:SystemRoot 'System32') 'cmd.exe'
try {
    $argLine = '/c "' + $temp + '"'
    if ($masArgs) { $argLine = $argLine + ' ' + $masArgs }
    Start-Process -FilePath $cmdExe -ArgumentList $argLine -NoNewWindow -Wait
} catch {
    $msg = $_.Exception.Message
    Write-Host ("[!] Khong mo duoc script: " + $msg) -ForegroundColor Red
    if (-not (Test-Path -LiteralPath $temp)) {
        Write-Host "[!] File tam da bien mat -> Windows Defender / antivirus dang cach ly script." -ForegroundColor Yellow
        Write-Host "[!] Vao Windows Security > Virus & threat protection > Protection history, chon Allow file nay roi chay lai." -ForegroundColor Yellow
    } elseif ($msg -match 'canceled|cancel') {
        Write-Host "[!] Ban da huy hop thoai UAC. Chay lai va bam Yes de cap quyen Administrator." -ForegroundColor Yellow
    }
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
}
