{ pkgs, ... }:
let
  codexPackage = pkgs.runCommand "codex-0.2.0" { } ''
    mkdir -p $out/bin
    echo '#!/bin/sh' > $out/bin/codex
    chmod +x $out/bin/codex
  '';
in
{
  home.preferXdgDirectories = true;

  programs.codex = {
    enable = true;
    package = codexPackage;
    skillsDir = ./skills;
  };

  nmt.script = ''
    assertFileContains home-path/etc/profile.d/hm-session-vars.sh \
      'export CODEX_HOME="/home/hm-user/.config/codex"'
    assertFileExists home-files/.config/codex/skills/test-skill.md
    assertLinkExists home-files/.config/codex/skills/test-skill.md
    assertFileContent \
      home-files/.config/codex/skills/test-skill.md \
      ${./skills/test-skill.md}
  '';
}
