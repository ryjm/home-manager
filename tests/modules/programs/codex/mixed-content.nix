{
  programs.codex = {
    enable = true;
    skills = {
      inline-skill = ''
        # Inline skill

        This skill is defined inline.
      '';
      path-skill = ./skills/test-skill.md;
    };
  };

  nmt.script = ''
    assertFileExists home-files/.codex/skills/inline-skill.md
    assertFileExists home-files/.codex/skills/path-skill.md
    assertFileContent \
      home-files/.codex/skills/inline-skill.md \
      ${builtins.toFile "inline-skill.md" ''
        # Inline skill

        This skill is defined inline.
      ''}
    assertFileContent \
      home-files/.codex/skills/path-skill.md \
      ${./skills/test-skill.md}
  '';
}
