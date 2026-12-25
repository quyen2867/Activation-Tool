$ErrorActionPreference = "Stop"
$host.UI.RawUI.WindowTitle = "Freddy Activation Menu"
Clear-Host
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "      QUYEN'S ACTIVATION SCRIPT          " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host " [1] Kich hoat Windows (Vinh vien)"
Write-Host " [2] Kich hoat Office (Vinh vien)"
Write-Host " [3] Kich hoat Ca Windows va Office"
Write-Host " [0] Thoat"
Write-Host "==========================================" -ForegroundColor Cyan
$choice = Read-Host "Chon chuc nang cua ban (1, 2, 3 hoac 0)"

if ($choice -eq "0") { return }
if ($choice -eq "1") { $masArgs = "/HWID" }
elseif ($choice -eq "2") { $masArgs = "/Ohook" }
elseif ($choice -eq "3") { $masArgs = "/HWID /Ohook" }
else {
    Write-Host "[!] Lua chon khong hop le. Chi chon 1, 2, 3 hoac 0." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

Write-Host "[*] Dang tai MAS moi nhat..." -ForegroundColor Yellow

$url = "https://raw.githubusercontent.com/quyen2867/Activation-Tool/main/MAS/All-In-One-Version-KL/MAS_AIO.upstream.cmd"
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

if (-not $response -or $response.Length -lt 100000) {
    Write-Host "[!] Noi dung tai ve khong hop le (qua ngan hoac rong)." -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}

if ($response -notmatch '@set masver=') {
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
if ($file.Length -lt 100000) {
    Write-Host ("[!] File ghi ra khong hop le (" + $file.Length + " bytes).") -ForegroundColor Red
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}
Write-Host ("[*] Tai thanh cong (" + $file.Length + " bytes). Dang chay...") -ForegroundColor Green

try { Unblock-File -LiteralPath $temp -ErrorAction Stop } catch { }

$cmdExe = Join-Path (Join-Path $env:SystemRoot 'System32') 'cmd.exe'
try {
    Start-Process -FilePath $cmdExe -ArgumentList ('/c "' + $temp + '" ' + $masArgs) -Verb RunAs -Wait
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
