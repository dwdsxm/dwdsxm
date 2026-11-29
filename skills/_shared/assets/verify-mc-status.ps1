# verify-mc-status.ps1 - Minecraft Server List Ping (handshake + status)
# Usage: powershell -File verify-mc-status.ps1 -Target <host> -Port 25565 [-Protocol 769] [-TimeoutMs 8000]
param(
    [Parameter(Mandatory=$true)][string]$Target,
    [int]$Port = 25565,
    [int]$Protocol = 769,      # 769 = 1.21.1
    [int]$TimeoutMs = 8000
)
function Write-VarInt([System.IO.Stream]$s, [int]$v) {
    $bytes = New-Object System.Collections.Generic.List[byte]
    do { $b = $v -band 0x7F; $v = $v -shr 7; if ($v -ne 0) { $b = $b -bor 0x80 }; $bytes.Add([byte]$b) } while ($v -ne 0)
    $s.Write($bytes.ToArray(), 0, $bytes.Count)
}
function Send-Packet([System.IO.Stream]$s, [byte[]]$payload) {
    Write-VarInt $s $payload.Length
    $s.Write($payload, 0, $payload.Length)
    $s.Flush()
}
try {
    $client = New-Object System.Net.Sockets.TcpClient
    $client.Connect($Target, $Port)
    $stream = $client.GetStream()
    $stream.ReadTimeout = $TimeoutMs
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([byte]0x00); Write-VarInt $ms $Protocol
    $hb = [System.Text.Encoding]::UTF8.GetBytes($Target)
    Write-VarInt $ms $hb.Length; $ms.Write($hb, 0, $hb.Length)
    $bw.Write([uint16]$Port); Write-VarInt $ms 1; $bw.Flush()
    Send-Packet $stream $ms.ToArray()
    Send-Packet $stream ([byte[]]@(0x00))
    Start-Sleep -Milliseconds 300
    $buf = New-Object byte[] 8192
    $n = $stream.Read($buf, 0, $buf.Length)
    $client.Close()
    if ($n -le 0) { Write-Output "NO_RESPONSE"; exit 2 }
    $text = [System.Text.Encoding]::UTF8.GetString($buf, 0, $n)
    $json = [regex]::Match($text, '\{.*\}').Value
    if (-not $json) { Write-Output "UNPARSEABLE"; exit 3 }
    $o = $json | ConvertFrom-Json
    Write-Output ("OK version=" + $o.version.name + " players=" + $o.players.online + "/" + $o.players.max)
    exit 0
} catch {
    Write-Output ("FAIL " + $_.Exception.Message)
    exit 1
}