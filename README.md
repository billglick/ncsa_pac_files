# ncsa_pac_files

Proxy auto-config (PAC) files for use in NCSA environments

See https://wiki.ncsa.illinois.edu/display/SecOps/HowTo+Tunnel+Connections+Using+SSH

## Linting

All PAC files (`*.pac`) and hosts files (`hosts*`) are validated for syntax
and style on every push and on merge/pull requests:

- GitLab CI: [`.gitlab-ci.yml`](.gitlab-ci.yml)
- GitHub Actions: [`.github/workflows/lint.yml`](.github/workflows/lint.yml)

To run the same checks locally:

    npm install
    npm run lint          # everything
    npm run lint:pac      # PAC files only (ESLint, configured in eslint.config.mjs)
    npm run lint:hosts    # hosts files only

The hosts linter has no dependencies and can also be run directly:

    python3 scripts/lint_hosts.py