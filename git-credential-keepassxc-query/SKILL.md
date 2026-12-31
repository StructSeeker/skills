---
name: git-credential-keepassxc-query
description: Retrieve an existing credential or TOTP code from KeePassXC with the already-installed git-credential-keepassxc helper. Use when a task needs a credential or TOTP code for a specific URL and the user has authorized its use.
compatibility: Requires git-credential-keepassxc to be installed and already configured with KeePassXC.
---

# Retrieve an existing credential

First identify the shell used for the task. Read **Shared rules** and only the matching environment section; ignore the instructions for other shells.

The `git-credential-keepassxc` binary must already be installed and configured with KeePassXC. Use this skill only to retrieve a credential or TOTP code for the exact URL supplied or confirmed by the user. Do not install or configure software, or create, update, or erase credentials.

## Shared rules

- Run the helper from this skill's root directory, or adjust the relative `scripts/` path.
- `https://example.test` in the examples is a placeholder; use only the URL supplied or confirmed by the user.
- The JSON response contains `username`, `password`, `url`, and `string_fields`.
- `git-credential-keepassxc totp` yields a time-based one-time code for the matching entry; its JSON contains `url` and `totp`. TOTP codes are short-lived secrets: capture only the value needed and never print them.
- `string_fields` contains advanced KeePassXC string attributes whose names start with `KPH: `; the prefix is removed from the JSON key. For example, the KeePassXC attribute `KPH: attribute` is returned as `string_fields.attribute`.
- `KPH: git` is a special filter field: a value of `false` excludes the entry from Git credential results. Do not treat it as an ordinary custom field or change it during retrieval.
- Select and capture only the value needed. Never print credentials or copy them into chat, logs, source files, or command-line arguments. Avoid shell tracing and retain values only as long as needed.
- If a `KPH: ` attribute is absent from `string_fields`, it may not exist on the matching entry or KeePassXC may not be returning advanced fields. The related Browser Integration setting is named `Return advanced string fields which start with "KPH: "`. Ask the user to check it; do not change KeePassXC settings.
- A no-match or KeePassXC connection error is not permission to broaden the lookup or change configuration. Report the error without exposing credential data and ask the user to resolve access or clarify the URL.
- The KeePassXC database is often locked or not open, which makes the helper fail with `DatabaseNotOpened` (and may surface as "no valid database associations found"). If you see this, ask the user to open/unlock the database in KeePassXC and retry. Do not attempt to unlock it or change KeePassXC configuration yourself.
- Do not invoke `store`, `erase`, `configure`, `edit`, `encrypt`, `decrypt`, or other commands that modify credentials or configuration. Use retrieved credentials only for the authorized task.

## PowerShell (`pwsh`)

Use `scripts/kpxc-query.ps1`. `-Selector` accepts dotted JSON paths; capture values rather than emitting them:

```powershell
$url = 'https://example.test'
$username = & .\scripts\kpxc-query.ps1 -Url $url -Selector username
$password = & .\scripts\kpxc-query.ps1 -Url $url -Selector password
$attribute = & .\scripts\kpxc-query.ps1 -Url $url -Selector string_fields.attribute
$totp = & .\scripts\kpxc-query.ps1 -Url $url -Totp -Selector totp
```

## Bash (including Git Bash)

Use `scripts/kpxc-query.sh`. Its `--selector` option requires `jq`:

```bash
url='https://example.test'
username=$(bash scripts/kpxc-query.sh --url "$url" --selector '.username')
password=$(bash scripts/kpxc-query.sh --url "$url" --selector '.password')
attribute=$(bash scripts/kpxc-query.sh --url "$url" --selector '.string_fields.attribute')
totp=$(bash scripts/kpxc-query.sh --url "$url" --totp --selector '.totp')
```

If `jq` is unavailable, query the Git credential protocol output (not JSON) and use `sed` to select the exact `attribute=` line. Check command success and field presence; do not print the captured value:

```bash
set -o pipefail
url='https://example.test'
if ! attribute_record=$(
  printf 'url=%s\n' "$url" |
    git-credential-keepassxc get --advanced-fields |
    sed -n 's/^attribute=/found:/p'
); then
  printf 'Credential lookup failed\n' >&2
  exit 1
fi
if [[ $attribute_record != found:* ]]; then
  printf 'KPH: attribute was not returned\n' >&2
  exit 1
fi
attribute=${attribute_record#found:}
```

The fallback requires `sed` and the field to be emitted as a single protocol line. For TOTP without `jq`, use the same pattern with `git-credential-keepassxc totp` and `sed -n 's/^totp=/found:/p'`.

## Nushell (`nu`)

Use `scripts/kpxc-query.nu`. Selectors are Nushell cell paths:

```nu
let url = 'https://example.test'
let username = (nu scripts/kpxc-query.nu --url $url --selector username)
let password = (nu scripts/kpxc-query.nu --url $url --selector password)
let attribute = (nu scripts/kpxc-query.nu --url $url --selector string_fields.attribute)
let totp = (nu scripts/kpxc-query.nu --url $url --totp --selector totp)
```

## If the shell helper is unavailable

Send a Git credential input-format request to `git-credential-keepassxc get` (or `git-credential-keepassxc totp` for a TOTP code), capture and parse its response in the current shell, and avoid displaying secrets. Use only the user-confirmed URL.
