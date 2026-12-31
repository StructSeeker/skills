#!/usr/bin/env pwsh
# kpxc-query.ps1 — dual-use: run it, or dot-source it (`. .\kpxc-query.ps1`).

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$Url,

    [string]$Selector,

    [switch]$Totp
)


function Get-KeepassxcCredential {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Url,
        [string] $Selector,
        [switch] $Totp
    )

    $cliArgs = if ($Totp) { @('totp', '--json') } else { @('get', '--advanced-fields', '--json') }
    $json = "url=$Url`n" | & git-credential-keepassxc @cliArgs
    if (-not $json) { return }

    if (-not $Selector) {
        $json                     # raw JSON, unchanged
        return
    }

    $obj = $json | ConvertFrom-Json

    # support dotted paths like 'string_fields.attribute'
    $val = $obj
    foreach ($part in $Selector.Split('.')) { $val = $val.$part }

    if ($val -is [string]) {
        $val
    } else {
        $val | ConvertTo-Json -Compress -Depth 100
    }
}


function Main {
    if ($Selector) {
        Get-KeepassxcCredential -Url $Url -Selector $Selector -Totp:$Totp
    } else {
        Get-KeepassxcCredential -Url $Url -Totp:$Totp
    }
}

# Run Main only when executed directly, not when dot-sourced
if ($MyInvocation.InvocationName -ne '.') {
    Main
}
else {
    Write-Host 'kpxc-query.ps1 dot-sourced: call Get-KeepassxcCredential -Url <URL> [-Selector <path>] [-Totp] to query (Main is not run).'
}


# A "KPH: attribute" entry field is returned as string_fields.attribute.