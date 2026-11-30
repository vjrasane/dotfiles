# Per-host config split — design

## Intent
Move versioned, machine-varying home-manager config out of the untracked `local.nix` into tracked `hosts/<id>.nix`, selected per machine, with a **pure** flake eval and no host argument in daily use. Today `local.nix` is gitignored, mixes work-role config with a plaintext secret, and the flake is impure (`getEnv "USER"`/`"HOME"`, `currentSystem`). The result: per-host config is versioned and shared, secrets route through age, and `hms` still Just Works after a one-time bootstrap.

## Why
- `local.nix` is unversioned — per-host config is neither backed up nor diffable.
- It holds `GITLAB_PERSONAL_ACCESS_TOKEN` in plaintext.
- The impure single-config pattern can't cache eval across machines and hides which machine a build targets.

## Goals
- Versioned `hosts/<id>.nix` per machine; `work-thinkpad`, `home-thinkpad`, `home-wsl` to start.
- Pure flake eval: drop `getEnv`, `currentSystem`, `--impure`.
- Daily `hms` stays nameless — the per-host identity is baked into the alias at build time; only a virgin machine needs one explicit bootstrap command.
- Token moves to the existing `secrets.zsh.age` → `~/.secrets.zsh` (sourced at `zsh.nix:127`).

## Non-goals / deferred
- Extracting shared work-role config into `work.nix` or a role module — the "common logic extracted later" step. For now the full work config lives in `work-thinkpad.nix`; duplication across future work hosts is accepted until extraction.
- VM/ansible hosts (A1, E2) — not home-manager.
- Filling real config for `home-thinkpad` / `home-wsl` — stubbed; owner fills.

## Anti-goals
- Reintroducing a host argument into the daily switch (`hms` must stay a bare command after bootstrap).
- Breaking a non-work machine (no work-role config leaks into the base or home hosts).

## Constraints
- `user` = `ville`, `homeDir` = `/home/ville`, `system` = `x86_64-linux` on all three HM machines (literals are safe).
- `dotfiles` must keep pointing at the live working tree (`/home/ville/dotfiles`), not the nix store — modules read files from it at eval and for `home.file.source`.
- No git; jj only. New files must be `jj st`-snapshotted before the flake sees them.

## Approaches (selection mechanism)
Settled in conversation:
- **A — `local.nix` stub imports the host file:** explicit, zero magic, keeps the untracked seam. Rejected: still impure flake; manual per-machine stub.
- **B — `/etc/hostname` read in eval + hostname→file map:** automatic, but keeps eval impure and fragile (WSL quirks, ugly keys).
- **C (chosen) — pure enumerated flake + self-baking `hms`:** `homeConfigurations."ville@<host>"` enumerated with literals; the selected entry bakes its own `#ville@<host>` target into the `hms` alias. Pure eval, no `/etc/hostname`, no state file to drift, automatic after one bootstrap. The host decision lives in the bootstrap command, then is compiled into the generated alias.

Why C: the only way to get both pure eval and a nameless daily switch is to move the host decision out of eval and bake it into the generated launcher. "Record the argument at runtime" is strictly worse than baking — a mutable state file can drift on a half-applied switch.

## Design

### flake.nix
Replace the impure single-config with an enumerated, pure set:

```nix
let
  user = "ville";
  mkHost = { host, system ? "x86_64-linux" }:
    home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.${system};
      extraSpecialArgs = {
        inherit user host kubectl ghostty;
        agenix-cli = agenix.packages.${system}.default;
        homeDir = "/home/${user}";
        dotfiles = "/home/${user}/dotfiles";
      };
      modules = baseModules ++ [ ./hosts/${host}.nix ];
    };
  baseModules = [ agenix.homeManagerModules.default ./home.nix ./modules/*.nix (as today) ];
in {
  homeConfigurations = {
    "${user}@work-thinkpad" = mkHost { host = "work-thinkpad"; };
    "${user}@home-thinkpad" = mkHost { host = "home-thinkpad"; };
    "${user}@home-wsl"      = mkHost { host = "home-wsl"; };
  };
}
```

- Drop `system = builtins.currentSystem`, `username = getEnv "USER"`, the `getEnv "HOME"` uses, and the conditional `local.nix` import.
- The host file replaces `local.nix` in the module list.

### local.nix
Retired on this machine (its content moves to `hosts/work-thinkpad.nix`). Keep the file gitignored as a genuine machine-local, non-VCS escape hatch only if still wanted; the flake no longer imports it. Decision: **drop the flake's `local.nix` import**; reintroduce an escape hatch only if a real non-VCS need appears.

### hosts/work-thinkpad.nix
The current `local.nix` content, verbatim, minus the token line:
- `sync.roles = [ "common" "work" ]`
- `home.packages = [ openbao ]`
- `programs.mcp.servers` (kubernetes, gitlab, linear)
- `programs.git.settings` insteadOf
- `programs.ssh.settings` (all provision/ceph/ussw1 hosts)
- `programs.zsh.shellAliases.vault`, `initContent` (vault env) — **without** the `GITLAB_PERSONAL_ACCESS_TOKEN` export
- `home.file` baologin / harborlogin

### hosts/home-thinkpad.nix, hosts/home-wsl.nix
Minimal stubs: `sync.roles = [ "common" "home" ]` and nothing else. Owner fills real config later.

### hms alias (zsh.nix)
`zsh.nix` gains `user`, `host` args (from `extraSpecialArgs`). Line 66 changes from:

```nix
hms = "home-manager switch --impure --flake ${dotfiles}";
```

to:

```nix
hms = "home-manager switch --flake ${dotfiles}#${user}@${host}";
```

Pure; target baked per host.

### Token → age
Add `export GITLAB_PERSONAL_ACCESS_TOKEN="…"` to `secrets/secrets.zsh.age` (agenix edit), decrypted to `~/.secrets.zsh`, already sourced. Remove the plaintext line from the migrated config.

### Bootstrap
One command on a virgin machine (then `hms` forever):

```
home-manager switch --flake ~/dotfiles#ville@<host>
```

Record it in `README` or a `just bootstrap host=<host>` recipe.

## Risks
- A wrong/missing host key fails the switch loudly — acceptable, surfaces immediately.
- Hardcoded `homeDir`/`system` break if a future HM machine differs (e.g. aarch64 or non-`ville` user) — add an `mkHost` arg then; out of scope now.
- Editing `secrets.zsh.age` needs the machine's age identity present — it is (`sops.nix` activation writes it; keys.nix lists recipients).

## Left to builder
- Exact `baseModules` list = today's modules minus `./modules/*` ordering unchanged; `work.nix` stays always-loaded (path-scoped, harmless on home hosts).
- Whether `just bootstrap` recipe is added now or just a README line.
- Real contents of the two home host files (owner).
