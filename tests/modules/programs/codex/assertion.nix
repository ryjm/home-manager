{
  programs.codex = {
    enable = true;

    skills = {
      test-skill = "test content";
    };

    skillsDir = ./skills;
  };

  test.asserts.assertions.expected = [
    "Cannot specify both `programs.codex.skills` and `programs.codex.skillsDir`"
  ];
}
