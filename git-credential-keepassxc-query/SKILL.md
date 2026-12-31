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
- Select and capture only the value needed. Never print credentials or copy them into chat, logs, source files, or command-line arguments. Avoid shell tracing and retain values only as long as needed. Plaintext temporary-file persistence is allowed only under the explicit long-running-task exception below.
- If a `KPH: ` attribute is absent from `string_fields`, it may not exist on the matching entry or KeePassXC may not be returning advanced fields. The related Browser Integration setting is named `Return advanced string fields which start with "KPH: "`. Ask the user to check it; do not change KeePassXC settings.
- A no-match or KeePassXC connection error is not permission to broaden the lookup or change configuration. Report the error without exposing credential data and ask the user to resolve access or clarify the URL.
- The KeePassXC database is often locked or not open, which makes the helper fail with `DatabaseNotOpened` (and may surface as "no valid database associations found"). If you see this, ask the user to open/unlock the database in KeePassXC and retry. Do not attempt to unlock it or change KeePassXC configuration yourself.
- Do not invoke `store`, `erase`, `configure`, `edit`, `encrypt`, `decrypt`, or other commands that modify credentials or configuration. Use retrieved credentials only for the authorized task.

## Long-running tasks and temporary persistence

Do not persist a retrieved credential by default. If a task may outlive the shell session and needs the credential afterward, first prefer a supported secret store or re-authentication. Use a plaintext temporary file only when all of the following hold:

- The user explicitly authorizes plaintext temporary storage for this task, including the exact URL, purpose, and maximum retention period. Authorization to use a credential is not authorization to persist it.
- The file is necessary for the task; store only the minimum required fields for that URL. Never persist TOTP codes.
- Create a randomly named, task-specific directory and file outside the workspace, repository, synced folders, shared directories, and known backup locations. Create them exclusively, reject symlinks/reparse points, and enforce and verify owner-only access before writing the credential. On POSIX systems use a directory mode of `0700` and file mode of `0600`; on Windows use an ACL limited to the current user. Require an equivalent verified restriction on other platforms. If privacy or permissions cannot be established, do not write the file.
- Keep the secret out of agent context, command output, logs, shell history, command-line arguments, and environment variables. A local process may read the file only to perform the authorized task, without emitting the contents.
- Bind the file to this task and URL, enforce the authorized retention deadline, and delete it when no longer needed, when the task ends, or when it expires. At each major task milestone, remind the user that the temporary credential file remains and that they can instruct the agent to clear it if it is no longer needed. Do not wait for the user to request cleanup once the credential is no longer needed. On session recovery, verify the task, owner, permissions, and deadline before use; if any check fails, do not read it and ask the user to reopen KeePassXC or authorize a new retrieval. Do not rely only on shell-exit cleanup.

Treat the file as plaintext while it exists. These measures do not protect it from processes running as the same user or administrators, and deletion cannot guarantee removal from backups, snapshots, or storage media. If that residual exposure is unacceptable, do not persist the credential.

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
