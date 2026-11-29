# portproxy.ps1 - manage Windows netsh portproxy rules (kernel-level TCP relay)
# Usage:
#   powershell -File portproxy.ps1 -Action add -ListenPort 25565 -TargetHost 192.168.1.50 -TargetPort 25565
#   powershell -File portproxy.ps1 -Action remove -ListenPort 25565
#   powershell -File portproxy.ps1 -Action show
param(
    [Parameter(Mandatory=$true)][ValidateSet('add','remove','show')][string]$Action,
    [int]$ListenPort,
    [string]$TargetHost,
    [int]$TargetPort,
    [string]$ListenAddress = '0.0.0.0'
)
switch ($Action) {
    'show' {
        netsh interface portproxy show v4tov4
    }
    'add' {
        if (-not $TargetHost -or -not $ListenPort -or -not $TargetPort) { throw "add requires -ListenPort -TargetHost -TargetPort" }
        netsh interface portproxy delete v4tov4 listenport=$ListenPort listenaddress=$ListenAddress | Out-Null
        netsh interface portproxy add v4tov4 listenaddress=$ListenAddress listenport=$ListenPort connectaddress=$TargetHost connectport=$TargetPort
        netsh advfirewall firewall delete rule name="portproxy-$ListenPort" | Out-Null
        netsh advfirewall firewall add rule name="portproxy-$ListenPort" dir=in action=allow protocol=TCP localport=$ListenPort | Out-Null
        Write-Output "added: $ListenAddress`:$ListenPort -> $TargetHost`:$TargetPort"
    }
    'remove' {
        netsh interface portproxy delete v4tov4 listenport=$ListenPort listenaddress=$ListenAddress
        netsh advfirewall firewall delete rule name="portproxy-$ListenPort" | Out-Null
        Write-Output "removed: $ListenPort"
    }
}