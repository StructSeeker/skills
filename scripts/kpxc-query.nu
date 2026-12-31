#!/usr/bin/env nu
# kpxc-query.nu — dual-use: run it, or `use kpxc-query.nu *` to import.

export def get-keepassxc-credential [
    --url: string          # required
    --selector: cell-path  # optional field/path
    --totp                 # query TOTP instead of credential
] {
    let raw = if $totp {
        ($"url=($url)\n" | git-credential-keepassxc totp --json)
    } else {
        ($"url=($url)\n" | git-credential-keepassxc get --json --advanced-fields)
    }

    if ($selector | is-empty) {
        $raw | str trim
    } else {
        let obj = ($raw | from json)
        let val = ($obj | get $selector)      # supports a.b.c paths
        if (($val | describe) == "string") { $val } else { $val | to json --raw }
    }
}

# Script entry point — only used when the file is executed as a script.
def main [
    --url: string
    --selector: cell-path
    --totp
] {
    if ($url | is-empty) { error make { msg: "--url is required" } }
    if ($selector | is-empty) {
        get-keepassxc-credential --url $url --totp=$totp
    } else {
        get-keepassxc-credential --url $url --selector $selector --totp=$totp
    }
}