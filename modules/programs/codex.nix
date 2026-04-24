{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf;

  cfg = config.programs.codex;

  tomlFormat = pkgs.formats.toml { };
  yamlFormat = pkgs.formats.yaml { };

  packageVersion = if cfg.package != null then lib.getVersion cfg.package else "0.2.0";
  isTomlConfig = lib.versionAtLeast packageVersion "0.2.0";
  settingsFormat = if isTomlConfig then tomlFormat else yamlFormat;
  skillSourcePath =
    content:
    if lib.isPath content then
      builtins.path {
        path = content;
        name = baseNameOf (toString content);
      }
    else
      null;
  generatedSkillsDir = pkgs.runCommandLocal "codex-skills" { } (
    ''
      mkdir -p "$out"
    ''
    + lib.concatMapStringsSep "\n" (
      { name, content }:
      if lib.isPath content && lib.pathIsDirectory content then
        ''
          mkdir -p "$out"/${lib.escapeShellArg name}
          cp -rs ${lib.escapeShellArg "${skillSourcePath content}/."} "$out"/${lib.escapeShellArg name}/
        ''
      else
        let
          targetName = "${name}.md";
          sourcePath =
            if lib.isPath content then skillSourcePath content else builtins.toFile targetName content;
        in
        ''
          ln -s ${lib.escapeShellArg (toString sourcePath)} "$out"/${lib.escapeShellArg targetName}
        ''
    ) (lib.mapAttrsToList (name: content: { inherit name content; }) cfg.skills)
  );
in
{
  meta.maintainers = [
    lib.maintainers.delafthi
  ];

  options.programs.codex = {
    enable = lib.mkEnableOption "Lightweight coding agent that runs in your terminal";

    package = lib.mkPackageOption pkgs "codex" { nullable = true; };

    settings = lib.mkOption {
      # NOTE: `yaml` type supports null, using `nullOr` for backwards compatibility period
      type = lib.types.nullOr tomlFormat.type;
      description = ''
        Configuration written to {file}`CODEX_HOME/config.toml` (0.2.0+)
        or {file}`~/.codex/config.yaml` (<0.2.0). Per default {env}`CODEX_HOME`
        defaults to ~/.codex.
        See <https://github.com/openai/codex/blob/main/codex-rs/config.md> for supported values.
      '';
      default = { };
      defaultText = lib.literalExpression "{ }";
      example = lib.literalExpression ''
        {
          model = "gemma3:latest";
          model_provider = "ollama";
          model_providers = {
            ollama = {
              name = "Ollama";
              baseURL = "http://localhost:11434/v1";
              envKey = "OLLAMA_API_KEY";
            };
          };
        }
      '';
    };
    custom-instructions = lib.mkOption {
      type = lib.types.lines;
      description = "Define custom guidance for the agents; this value is written to {file}~/.codex/AGENTS.md";
      default = "";
      example = lib.literalExpression ''
        '''
          - Always respond with emojis
          - Only use git commands when explicitly requested
        '''
      '';
    };

    skills = lib.mkOption {
      type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
      default = { };
      description = ''
        Custom skills for Codex.
        The attribute name becomes the skill filename or directory name, and the value is either:
        - Inline content as a string (creates `skills/<name>.md`)
        - A path to a file (creates `skills/<name>.md`)
        - A path to a directory (creates `skills/<name>/` with all files)
      '';
      example = lib.literalExpression ''
        {
          code-review = ./skills/code-review.md;
          data-analysis = ./skills/data-analysis;
          pdf-processing = '''
            # PDF Processing

            Use this skill when working with PDF files.
          ''';
        }
      '';
    };

    skillsDir = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Path to a directory containing skill files for Codex.
        Skill files from this directory will be symlinked to `CODEX_HOME/skills/`.
      '';
      example = lib.literalExpression "./skills";
    };
  };

  config =
    let
      useXdgDirectories = (config.home.preferXdgDirectories && isTomlConfig);
      xdgConfigHome = lib.removePrefix config.home.homeDirectory config.xdg.configHome;
      configDir = if useXdgDirectories then "${xdgConfigHome}/codex" else ".codex";
      configFileName = if isTomlConfig then "config.toml" else "config.yaml";
      skillsPath = "${configDir}/skills";
      skillsSource =
        if cfg.skillsDir != null then
          cfg.skillsDir
        else if cfg.skills != { } then
          generatedSkillsDir
        else
          null;
    in
    mkIf cfg.enable {
      assertions = [
        {
          assertion = !(cfg.skills != { } && cfg.skillsDir != null);
          message = "Cannot specify both `programs.codex.skills` and `programs.codex.skillsDir`";
        }
      ];

      home = {
        packages = mkIf (cfg.package != null) [ cfg.package ];
        file = {
          "${configDir}/${configFileName}" = lib.mkIf (cfg.settings != { }) {
            source = settingsFormat.generate "codex-config" cfg.settings;
          };
          "${configDir}/AGENTS.md" = lib.mkIf (cfg.custom-instructions != "") {
            text = cfg.custom-instructions;
          };
          "${skillsPath}" = lib.mkIf (skillsSource != null) {
            source = skillsSource;
            recursive = true;
          };
        };
        sessionVariables = mkIf useXdgDirectories {
          CODEX_HOME = "${config.xdg.configHome}/codex";
        };
      };
    };
}
