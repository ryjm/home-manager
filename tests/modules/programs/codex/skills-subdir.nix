{
  programs.codex = {
    enable = true;
    skills = {
      data-processing = ./skill-subdir;
    };
  };

  nmt.script = ''
    assertFileExists home-files/.codex/skills/data-processing/extract.md
    assertFileExists home-files/.codex/skills/data-processing/convert.md
    assertLinkExists home-files/.codex/skills/data-processing/extract.md
    assertLinkExists home-files/.codex/skills/data-processing/convert.md
    assertFileContent \
      home-files/.codex/skills/data-processing/extract.md \
      ${./skill-subdir/extract.md}
    assertFileContent \
      home-files/.codex/skills/data-processing/convert.md \
      ${./skill-subdir/convert.md}
  '';
}
