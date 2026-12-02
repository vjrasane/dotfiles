{
  config,
  lib,
  ...
}:
let
  cfg = config.corpus;
  sync = config.sync;

  active = lib.filterAttrs (name: _: builtins.elem name sync.roles) cfg.catalog;

  dirOf = role: "${sync.root}/${role}/corpus";

  preambleList = lib.concatStrings (
    lib.mapAttrsToList (name: desc: "- `${name}` (`${dirOf name}`) — ${desc}\n") active
  );

  preamble = ''

    # Knowledge corpus
    A personal markdown knowledge base, shared as memory across your machines. Active corpus dirs on this machine:
    ${preambleList}
    Read: treat it as a retrieval source, not context — never bulk-read it. When a task could draw on prior notes, decisions, or preferences, `rg` across the active corpus dirs above and read only matching files.

    Write (shared memory): on learning a durable fact, or finding a corpus note outdated, record it. Route the fact to the best-fitting active corpus dir above, using the catch-all when none fits; `rg` for an existing note and update it in place rather than duplicate, else create `<dir>/<topic>.md` as a basic-memory note — frontmatter (`title`, `tags`, `updated`), atomic observations `- [category] fact #tag`, relations `- rel [[Other Note]]`. Prefer a hub/overview note for cross-cutting synthesis; never create index or listing files. Write only inside the active corpus dirs listed above. Full conventions (version-controlled, human-owned — follow, do not edit): `~/.claude/skills/corpus-memory/CONVENTIONS.md`. Claude Code: the `corpus-memory` skill details this.
  '';
in
{
  options.corpus = {
    flushInterval = lib.mkOption {
      type = lib.types.int;
      default = 15;
      description = "Minutes between corpus auto-flushes per conversation; 0 or less falls back to 10.";
    };

    catalog = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {
        common = "shared knowledge relevant everywhere; the catch-all when nothing more specific fits";
        work = "work-scoped facts: projects, colleagues, systems, decisions";
        home = "personal and household facts";
      };
    };

    activeDirs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      internal = true;
      readOnly = true;
      default = map dirOf (lib.attrNames active);
    };

    agentPreamble = lib.mkOption {
      type = lib.types.str;
      internal = true;
      readOnly = true;
      default = preamble;
    };
  };

  config.assertions = [
    {
      assertion = lib.all (role: cfg.catalog ? ${role}) sync.roles;
      message = "sync.roles contains a role absent from corpus.catalog";
    }
  ];
}
