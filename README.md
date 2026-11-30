# dotFileConfig — Ubuntu workstation starter

Captured from Ubuntu 26.10 x86_64 / GNOME 51. Run from your normal desktop account. Ubuntu 26.04 LTS and 26.10 x86_64 have release profiles; 26.04 is not runtime-tested. Existing repo files should be merged on a separate branch, not overwritten blindly.

## Usage

```bash
./bootstrap.sh --check
./bootstrap.sh
./bootstrap.sh --tags terminal
./bootstrap.sh -e use_ghostty_ppa=true
./bootstrap.sh -e install_vendor_apps=true
./bootstrap.sh -e install_fingerprint=true --tags hardware
```

Check mode is partial: it previews supported package/file tasks, skips network operations and configuration writes. Install ansible-core first. Default uses Ubuntu Ghostty, not PPA; opt in for captured PPA. Vendor applications are opt-in; bundled public keyrings are checked against fingerprints captured from the existing workstation and installed before APT sources. Independently verify vendor fingerprints before enabling this option. Do not disable signature verification. Upstream Starship 1.27.0 and Nerd Fonts 3.4.0 download URLs are not live verified; font version is a chosen baseline, not recovered. Review release artifacts and checksums before execution. Snap installs may need manual intervention. No AWS CLI, Docker, Terraform, or Kubernetes tools added.

GNOME dconf is merged, not reset. Desktop task requires logged-in GNOME session; skip with `-e apply_desktop=false`. V-Shell preferences are captured but its extension must be installed manually if desired and is not enabled by automation. Built-in extension activation is left to Ubuntu. Monitor XML is reference-only (redacted); configure displays manually. Fingerprint role installs packages only; enroll manually and use pam-auth-update if needed. Original exact PAM settings are not applied. Default browser restored if Chrome installed; Codex protocol handler left to app registration.

VS Code theme and icon theme use built-in fallbacks because captured extensions do not include the original themes. Fonts use JetBrainsMono Nerd Font; paste warning restored to auto; machine-specific Mac path removed. Shell guards missing plugins and AWS completion. Neovim files and lockfile retained, including upstream license; plugin restoration optional via `-e restore_nvim_plugins=true`. Existing files backed up before copy, but GNOME settings are only backed up on first run and no full rollback is implemented. Some commands report changes even when already configured; full idempotency not established.

`./scripts/backup.sh` creates a private snapshot. Review before publishing; never commit snapshot wholesale. No automatic push or sync implemented. No clean OS execution has been performed. Inspect all files, keys, release sources and Ansible tasks before running. Test in VM first.

## Full profile (experimental)

After independently reviewing the third-party repository trust, use `./bootstrap.sh -e @os/ubuntu/full.yml` in a clean Ubuntu VM. This opts into vendor applications, Ghostty PPA and Neovim plugin restoration. Fingerprint remains optional. OpenAI signing key was captured locally; verify independently before enabling. Starship downloads use upstream SHA256 sidecar; Nerd Fonts 3.4.0 uses a SHA256 corroborated by Chocolatey package test logs, not independently retrieved from upstream. Starship installs in ~/.local/bin; ensure it precedes /usr/local/bin on PATH if both exist. Check mode remains partial. GNOME merge compares captured keys only; unrelated keys are retained. V-Shell installation and full rollback remain manual. Runtime and idempotency testing pending.

## Split-phase bootstrap (v1.2, experimental)

Run bootstrap from your normal desktop account. It invokes the system playbook once via interactive sudo, then the user playbook without sudo. Review and trust the entire checkout, inventory, configuration and arguments before executing the system phase as root; never run untrusted branches or use sudo on the complete bootstrap. No PAM, sudoers or sudo alternatives modifications are needed. GitHub CLI is installed with base packages; authentication remains manual.

- `./bootstrap.sh --check` previews both phases (partial check mode).
- `./bootstrap.sh --system-only --check` previews system tasks only.
- `./bootstrap.sh --user-only --check` previews user tasks only; install dependencies first for actual execution.
- `./bootstrap.sh -e @os/ubuntu/full.yml` opts into the experimental full profile after repository trust review.
- `ansible/site.yml` is now a user-only compatibility entry point; use bootstrap for both phases.

System phase stops on failure before user phase starts. Existing shell changes are skipped in check mode. Desktop-only tags may still prompt for sudo with the combined wrapper; use `--user-only --tags desktop` to avoid this. Runtime, release verification and full idempotency tests remain pending.

## Ubuntu multi-version support (v1.3, experimental)

Bootstrap detects Ubuntu 26.04 (resolute, GNOME 50) or 26.10 (stonking, GNOME 51). Both phases load the corresponding profile in `os/ubuntu/releases/`. Common packages and dotfiles are shared; release-specific extra packages and Ghostty PPA definitions are separate. Ubuntu repository Ghostty remains the default. Third-party repositories remain opt-in and require independent trust review. On 26.04 the GNOME 51 Mutter and shell-extension configuration groups are intentionally not restored; other captured GNOME preferences are candidates for compatibility testing. Use `-e apply_desktop=false` to skip desktop settings. Never reuse a different Ubuntu release's APT suite. The original captured PPA source is retained as a reference only. Existing unrelated APT sources are not removed or migrated by this script. APT package versions follow the selected OS repositories; exact application versions may differ. Pop!_OS uses separate experimental playbooks documented below. Clean VM installation and idempotency tests are pending for both Ubuntu releases; 26.10 v1.2 passed partial check mode.

## Pop!_OS 26.04 LTS (experimental)

Separate localhost playbooks are available for Pop!_OS
26.04 LTS x86_64 with COSMIC desktop.

Playbook execution order:

1. ansible/pop-os-system.yml — privileged base package installation.
2. ansible/pop-os-terminal.yml — normal user terminal configuration.
3. ansible/pop-os-development.yml — normal user development tools.
4. ansible/pop-os-vscode-system.yml — privileged VS Code installation.
5. ansible/pop-os-vscode-user.yml — normal user VS Code configuration.

Install ansible-core before running these playbooks.
Review the entire checkout before execution. Run privileged
playbooks only from a trusted, reviewed, preferably root-owned
snapshot. Never execute an untrusted repository as root.

Security controls:

- Pinned release archive checksums.
- Tree-sitter extracted executable checksum verification.
- Microsoft APT signing key fingerprint validation.
- Neovim plugin commit and working-tree verification.
- Configuration backups before overwriting existing files.
- Shell history protection.
- Local secret scanning with Gitleaks.

Neovim plugin restoration is optional:
-e restore_nvim_plugins=true

VS Code exact extension versions are optional:
-e vscode_strict_extension_versions=true

Default extension handling avoids forced downgrades.
Publisher trust and security updates require separate review.

COSMIC customization, fingerprint authentication, hibernation,
additional vendor applications and endpoint security hardening
are not included in this experimental profile yet.

### Validation status

Validated on 30 November 2026:

- Pop!_OS 26.04 LTS x86_64 with COSMIC.
- All five Pop!_OS playbooks executed successfully.
- All three user-level playbooks passed repeat-run idempotency tests.
- Both privileged playbooks completed with zero changes and failures
  on the existing workstation.
- All 51 locked Neovim plugins passed the configured integrity checks.
- Microsoft signing key matched the published upstream key.
- Privileged playbooks tested from a root-owned execution snapshot.
- APT dependency checks and DPKG audit passed.
- Gitleaks reported no detected secrets.

Fresh installation testing, repeat-run privileged testing,
complete plugin provenance verification and comprehensive
software vulnerability assessment remain pending.
Secret scanning does not guarantee absence of sensitive information
or software vulnerabilities. Never publish corporate data.
