# ncsa_pac_files

Proxy auto-config (PAC) files for use in NCSA environments

See https://wiki.ncsa.illinois.edu/display/SecOps/HowTo+Tunnel+Connections+Using+SSH

## Linting

PAC files (`*.pac`), hosts files (`hosts*`), and the helper scripts are
validated for syntax and style on every push and on merge/pull requests:

- PAC files: ESLint (see `ci/eslint.config.mjs`)
- hosts files: `scripts/lint_hosts.py`
- shell scripts: [shellcheck](https://www.shellcheck.net/)
- PowerShell scripts: [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer)

CI runs on both GitLab ([`.gitlab-ci.yml`](.gitlab-ci.yml)) and GitHub
Actions ([`.github/workflows/lint.yml`](.github/workflows/lint.yml)).

To run the same checks locally (the npm/ESLint tooling lives in `ci/`):

    cd ci
    npm install
    npm run lint          # PAC + hosts files
    npm run lint:pac      # PAC files only
    npm run lint:hosts    # hosts files only
    cd ..
    shellcheck scripts/*.sh
    pwsh -NoProfile -Command "Invoke-ScriptAnalyzer -Path scripts/reload_pac_windows.ps1 -Severity Error,Warning"

The hosts linter has no dependencies and can also be run directly:

    python3 scripts/lint_hosts.py

## Scripts

Force the local machine to re-read the PAC file after it changes (e.g.
after pushing to the raw URL the system points at). Each script bounces
the automatic proxy setting off and back on:

- `scripts/reload_pac_macos.sh` — every active macOS network service
  that has an automatic proxy configured.
- `scripts/reload_pac_linux.sh` — the GNOME system proxy (gsettings). On
  other desktops (KDE, XFCE, ...) proxy settings are stored elsewhere
  and applications usually need a restart.
- `scripts/reload_pac_windows.ps1` — the per-user `AutoConfigURL`
  registry value, then notifies WinINet. Run it with:
  `powershell -ExecutionPolicy Bypass -File scripts\reload_pac_windows.ps1`