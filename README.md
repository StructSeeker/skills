# git-credential-keepassxc skill

An agent skill for retrieving an existing KeePassXC credential or TOTP code with `git-credential-keepassxc`. See [SKILL.md](./SKILL.md) for the agent instructions. This file is for humand user.

## Installation

Install this skill from GitHub with the [`skills`](https://skills.sh) CLI:

```shell
npx skills add structseeker/git-credential-keepassxc-query
```

The repository has a root `SKILL.md`, so its skill (`git-credential-keepassxc-query`) is discovered automatically. Common options:

```shell
# Install globally (user-level) instead of project-level
npx skills add structseeker/git-credential-keepassxc-query -g
# Install to specific agents
npx skills add structseeker/git-credential-keepassxc-query --agent claude-code cursor
# Install to all detected agents without prompts
npx skills add structseeker/git-credential-keepassxc-query --all
# List available skills in the repository without installing
npx skills add structseeker/git-credential-keepassxc-query --list
```

## Environment requirements

- `git-credential-keepassxc` must already be installed and available on `PATH`.
- Configure `git-credential-keepassxc` for KeePassXC browser integration: enable browser integration in KeePassXC, associate the helper with KeePassXC (for example with `git-credential-keepassxc configure`), and keep the matching KeePassXC database available. The helper queries KeePassXC over the browser-integration socket, so browser integration must be enabled for queries to work. This skill does not install software, unlock or configure databases, or set up browser integration.
- Open (unlock) the KeePassXC database before querying. If the database is locked or not open, the helper cannot authenticate or return entries (for example `DatabaseNotOpened`). This skill does not unlock or open the database itself.
- Provide the exact service URL whose credential is needed. A matching entry must exist and be available through the helper's configured KeePassXC filters.
- Run helper commands from this skill's root directory, or adjust the relative `scripts/` path accordingly.

## Shell requirements

Use the helper for the shell available in the agent environment:

| Helper | Runtime | Additional requirement |
| --- | --- | --- |
| `scripts/kpxc-query.ps1` | PowerShell | PowerShell 7 (`pwsh`) |
| `scripts/kpxc-query.sh` | Bash, including Git Bash on Windows | `jq` is required for `--selector`; without it, use the Git credential protocol output and `sed` as shown below |
| `scripts/kpxc-query.nu` | Nushell | Selector arguments use Nushell `cell-path` syntax, such as `string_fields.attribute` |

The underlying binary accepts Git credential input on standard input and supports JSON output for `get` and `totp` requests. If the matching shell helper is unavailable, use that interface and parse the response without displaying secrets.

## KeePassXC advanced string fields

Advanced string attributes whose names begin with `KPH: ` are returned in the JSON `string_fields` object, with the `KPH: ` prefix removed from the key. For example, an entry attribute named `KPH: attribute` is available as `string_fields.attribute`.

Retrieve it with a field selector and capture the result rather than printing it:

```powershell
$attribute = & .\scripts\kpxc-query.ps1 -Url 'https://example.test' -Selector string_fields.attribute
```

```bash
attribute=$(bash scripts/kpxc-query.sh --url 'https://example.test' --selector '.string_fields.attribute')
```

If `jq` is unavailable, use the non-JSON protocol output and `sed` to select the `attribute=` line. This checks lookup success and field presence without printing the value:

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

This fallback requires `sed` and a single-line protocol field. If the advanced field is missing, confirm it exists on the matching KeePassXC entry and that KeePassXC returns advanced fields. Do not change KeePassXC settings as part of this skill.

`KPH: git` is a special helper filter: a value of `false` excludes an entry from Git credential results. It is not an ordinary custom field.

## TOTP codes

`git-credential-keepassxc totp` returns a time-based one-time code for the matching entry. Its JSON response contains `url` and `totp`. TOTP codes are short-lived secrets, so capture the value without printing it, just like a credential:

```powershell
$totp = & .\scripts\kpxc-query.ps1 -Url 'https://example.test' -Totp -Selector totp
```

```bash
totp=$(bash scripts/kpxc-query.sh --url 'https://example.test' --totp --selector '.totp')
```

```nu
let totp = (nu scripts/kpxc-query.nu --url 'https://example.test' --totp --selector totp)
```

Without `jq` in Bash, use the non-JSON protocol output and `sed -n 's/^totp=/found:/p'` against `git-credential-keepassxc totp`.

## Security and behavior constraints

- These helpers retrieve credentials and TOTP codes only; do not use `store`, `erase`, or configuration commands as part of this skill.
- Credential and TOTP responses contain secrets. Select and capture only the required field, avoid printing it, and never place it in chat, logs, source files, or command-line arguments.
- Do not enable shell tracing for credential queries.
- A missing entry, inaccessible database, or helper error requires the user to resolve access or clarify the URL. Do not broaden the lookup or change KeePassXC configuration.
- Use credentials only for the user's authorized task and retain them only as long as needed.

The `https://example.test` URL used in examples and local checks is for dummy data; replace it with the user-confirmed service URL when needed.
