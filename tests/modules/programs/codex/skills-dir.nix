{
  programs.codex = {
    enable = true;
    skillsDir = ./skills;
  };

  nmt.script = ''
    assertFileExists home-files/.codex/skills/test-skill.md
    assertLinkExists home-files/.codex/skills/test-skill.md
    assertFileContent \
      home-files/.codex/skills/test-skill.md \
      ${./skills/test-skill.md}
  '';
}
