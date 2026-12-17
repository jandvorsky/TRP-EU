<#
.SYNOPSIS
    Lokalny simulator SONET Payment Application (ECR3) pre TRP-EU.
    Umoznuje otestovat integraciu bez fyzickeho terminalu, karty a hosta.

.DESCRIPTION
    Pocuva na 127.0.0.1:1823, cita ramec <4B big-endian dlzka><UTF-8 JSON>,
    odpoveda rovnakym formatom. Suma 666.00 => result.code = "Failed",
    ostatne => "Approved". Podporuje sale, void, refund, status, settlement.
    Oficialny nastroj od SONET-u je PaySim (Android); tento skript je len
    rychla lokalna pomocka, nie certifikacny nastroj.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -NoProfile -File Other\ECR3_sim.ps1 -Port 1823
#>
param(
    [int]$Port = 1823,
    [string]$LogPath = (Join-Path $env:TEMP 'ECR3_sim.log')
)
$ErrorActionPreference = 'Stop'
"START $(Get-Date -Format o) port=$Port" | Set-Content -LiteralPath $LogPath -Encoding UTF8

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $Port)
$listener.Start()
"LISTENING" | Add-Content -LiteralPath $LogPath

function Read-Exact($stream, [byte[]]$buf, [int]$n) {
    $got = 0
    while ($got -lt $n) {
        $r = $stream.Read($buf, $got, $n - $got)
        if ($r -le 0) { return $false }
        $got += $r
    }
    return $true
}
function Send-Frame($stream, [string]$json) {
    $b = [Text.Encoding]::UTF8.GetBytes($json)
    $l = [BitConverter]::GetBytes([int]$b.Length)
    [Array]::Reverse($l)
    $stream.Write($l, 0, 4)
    $stream.Write($b, 0, $b.Length)
    $stream.Flush()
}

$count = 0
try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $lenBuf = New-Object byte[] 4
        if (-not (Read-Exact $stream $lenBuf 4)) { $client.Close(); continue }
        [Array]::Reverse($lenBuf)
        $len = [BitConverter]::ToInt32($lenBuf, 0)
        if ($len -le 0 -or $len -gt 1000000) { $client.Close(); continue }
        $jb = New-Object byte[] $len
        if (-not (Read-Exact $stream $jb $len)) { $client.Close(); continue }
        $json = [Text.Encoding]::UTF8.GetString($jb)
        $req = $json | ConvertFrom-Json
        $reqId = [string]$req.header.requestID
        $count++
        "[$count] REQ len=$len $json" | Add-Content -LiteralPath $LogPath

        $isStatus = ($null -ne $req.request.status)
        $tx = if ($isStatus) { 'status' } else { [string]$req.request.financial.transaction }
        $ecr = if ($isStatus) { '' } else { [string]$req.request.financial.id.ecr }
        $amt = if ($isStatus) { 0 } else { [double]$req.request.financial.amounts.base }
        $code = if ($amt -eq 666) { 'Failed' } else { 'Approved' }
        $msg = if ($code -eq 'Approved') { 'Approved' } else { 'CARD_DECLINED' }

        if ($isStatus) {
            $resp = [ordered]@{
                header = [ordered]@{ requestID = $reqId; version = '02' }
                response = [ordered]@{
                    config = [ordered]@{ applicationVersion = '5.0.12'; profileId = 'JVE00001'; serialNumber = '23CKKD4J3184' }
                    status = [ordered]@{ code = 'idle'; message = 'idle'; messageEnglish = 'idle' }
                }
            }
        }
        else {
            $resp = [ordered]@{
                header = [ordered]@{ requestID = $reqId; version = '02' }
                response = [ordered]@{
                    financial = [ordered]@{
                        amounts = [ordered]@{ base = $amt; currencyCode = 'EUR'; total = $amt }
                        dateTime = '241112134347'
                        id = [ordered]@{
                            batch = '000010'
                            card = [ordered]@{ cardInterface = 'contactlessEMV'; name = 'VISA'; pan = '************9606' }
                            merchant = '99912345678'
                            terminal = '55555573'
                            authorization = '133989'
                            ecr = $ecr
                            invoice = '790700'
                        }
                        result = [ordered]@{ code = $code; message = $msg; messageEnglish = $msg; terminalResponse = 'APPR' }
                        texts = [ordered]@{ header = @('SONET test profile', 'Line 2'); footer = @('Thank you', '') }
                        transaction = $tx
                    }
                }
            }
        }
        $respJson = $resp | ConvertTo-Json -Depth 12 -Compress
        Send-Frame $stream $respJson
        "[$count] RESP $respJson" | Add-Content -LiteralPath $LogPath
        $client.Close()
    }
}
catch { "SIM END: $($_.Exception.Message)" | Add-Content -LiteralPath $LogPath }
finally { $listener.Stop(); "STOP" | Add-Content -LiteralPath $LogPath }
