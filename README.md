# ru-cert-sandbox

Some Russian banks and public services now use TLS certificates issued by the
Russian Ministry of Digital Development (Mintsifry), and ordinary browsers refuse to open
them. **`ru-cert-sandbox` is a small tool for anyone who ran into this problem:** it lets
you add those certificates easily and open those sites, safely, without making your
system or your main browser trust them.

It runs a separate Chromium-based browser inside a
[bubblewrap](https://github.com/containers/bubblewrap) sandbox. Only that sandboxed browser's
private certificate store trusts the Russian Trusted Root CA. Your main browser, your
system CA bundle and your other programs are never touched.

Works on desktop Linux and on headless or agent machines (bots, CI runners, VMs).

## Quick start

1. **Install.** Open a terminal, paste this line and press Enter (no administrator password needed):

   ```sh
   curl -fsSL https://raw.githubusercontent.com/Mitroshenkov87/ru-cert-sandbox/main/install.sh | sh
   ```

   Prefer to look before you run? Download and run it yourself:

   ```sh
   curl -fsSLO https://raw.githubusercontent.com/Mitroshenkov87/ru-cert-sandbox/main/install.sh
   less install.sh
   sh install.sh
   ```

   Add `--desktop-icon` (`sh install.sh --desktop-icon`, or pipe to `sh -s -- --desktop-icon`)
   to also get a launcher on your Desktop.

2. **Open.** Find **Russian Sites Browser** in your applications menu and click it.
   It opens a separate browser window where Russian sites with Mintsifry certificates work.

3. **Remove.** Right-click **Russian Sites Browser** in the menu and choose
   **Remove Russian Sites Browser**, or run `~/.local/bin/ru-cert-sandbox uninstall`.

If a program is missing, the installer tells you exactly which command installs it.

## For AI agents / automation

Everything is non-interactive; no prompts, no root.

```sh
# install (downloads the program, copies it to ~/.local/bin, sets up sandbox + menu entry)
curl -fsSL https://raw.githubusercontent.com/Mitroshenkov87/ru-cert-sandbox/main/install.sh | sh
# or from a clone / release archive:
sh install.sh

~/.local/bin/ru-cert-sandbox status                 # exit 0; prints "state: not installed" if absent
~/.local/bin/ru-cert-sandbox open https://www.sberbank.ru   # launches the sandboxed browser (GUI)
~/.local/bin/ru-cert-sandbox open URL -- --headless=new --dump-dom   # extra flags after --
~/.local/bin/ru-cert-sandbox check www.sberbank.ru  # exit 0 = valid, 2 = not valid
~/.local/bin/ru-cert-sandbox update-certs
~/.local/bin/ru-cert-sandbox uninstall              # removes sandbox, menu entry and icon
```

Exit codes: `0` success, `1` error (missing dependency, fingerprint mismatch, bad usage,
profile not installed), `2` from `check` when the site's certificate is not valid against
the sandbox store. `install.sh` exits `1` if a dependency is missing and prints the
distro install commands. Overrides: `RCS_BIN_DIR` (install dir), `RCS_HOME` (sandbox dir),
`RCS_NO_DESKTOP=1` (skip the menu entry). A certificate error is not the same as a
geo-block: sites that refuse foreign IP addresses stay blocked.

## Why

Many Russian banks and public services moved to certificates issued by the
Russian Trusted Root CA, which mainstream browsers and operating systems do not trust.
The usual advice is to add that root to the system store, which makes every program on the
machine trust it. This tool keeps the trust inside one disposable browser profile instead.

## What it does

- Downloads the Russian Trusted Root CA and Sub CA certificates from the official source
  (gosuslugi / gu-st.ru) and checks them against pinned SHA-256 fingerprints.
- Creates a private home for the sandbox with its own NSS database (`~/.pki/nssdb`)
  that trusts only those roots in addition to the browser's built-in ones.
- Launches Chrome or Chromium through bubblewrap: read-only system, private home,
  private `/tmp`, separate PID, IPC and UTS namespaces. The browser cannot see your
  real home directory, other browser profiles or password managers.
- Never edits `/etc/ssl`, `/usr/local/share/ca-certificates` or your main browser profile.

## What it does not do

- It does not bypass geo-blocking. Sites that refuse foreign IP addresses stay blocked.
- It is not a full security boundary. The sandbox has network access and shares the kernel.
- It does not install any vendor browser (for example Yandex Browser).

## Requirements

- Linux with user namespaces enabled
- `bwrap` (bubblewrap), `certutil` (`libnss3-tools` / `nss-tools`), `curl`, `openssl`
- Google Chrome or Chromium

## Usage

```sh
ru-cert-sandbox install          # create the sandbox and import verified certificates
ru-cert-sandbox open [URL]       # launch the sandboxed browser
ru-cert-sandbox update-certs     # re-download, verify fingerprints, refresh the store
ru-cert-sandbox status           # show sandbox path, browser, imported certificates and expiry
ru-cert-sandbox check HOST       # verify a site's chain against the sandbox store only
ru-cert-sandbox uninstall        # delete the sandbox, menu entry and icon
```

Also: `ru-cert-sandbox remove` asks for confirmation, then uninstalls (used by the menu).

Options: `--browser chrome|chromium`, `--profile NAME` (several isolated profiles), `--desktop-icon`,
`--home DIR` (sandbox location, default `~/.local/share/ru-cert-sandbox`).

Notes:

- The 2024 Sub CA is embedded in the script (its official download server often refuses non-Russian IP addresses), so `install` works from anywhere. It is still fingerprint-checked and must chain to the pinned root. Optional overrides: `RCS_SUBCA2024_FILE=/path/to/subca.crt` (PEM or DER), or `RCS_SUBCA2024_CDP=1` to try the official download first and fall back to the embedded copy.
- `open URL -- FLAGS` passes extra flags to the browser, e.g. `open https://example.ru -- --headless=new`.
- Any fingerprint mismatch aborts before anything is imported.
- `check` works on a throwaway copy of the sandbox database and adds only the site's leaf certificate. The sandbox database holds only the Russian CAs (the browser's built-in public roots are not in it), so `check github.com` reports "issuer is not recognized" by design: `check` answers "does the Russian chain validate this site?", not "is the site valid in general". Exit code 0 = valid, 2 = not valid.
- `install` adds the menu entry **Russian Sites Browser** (`~/.local/share/applications/ru-cert-sandbox.desktop`) and its icon. It is never registered as the default browser or as a URL handler. The menu entry is created only for the default profile and the default sandbox location.
- Tests: `sh tests/run.sh` (uses a temporary `--home`, runs shellcheck if present).

## Pinned fingerprints (SHA-256)

| Certificate | Valid until | Fingerprint |
|---|---|---|
| Russian Trusted Root CA | 2032-02-27 | `D26D2D0231B7C39F92CC738512BA54103519E4405D68B5BD703E9788CA8ECF31` |
| Russian Trusted Sub CA | 2027-03-06 | `BBBDE2103E790B999EC62BD03CF625A5A2E7C316E10AFE6A490EEDEAD8B3FD9B` |
| Russian Trusted Sub CA (2024) | 2029-07-19 | `2155785036C900DBB5F1BB2A1569C80C55595BD6BF94867A29BBDDBC7D88A3F2` |

## License

MIT, see [LICENSE](LICENSE).
