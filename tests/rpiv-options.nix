# Exercise opt-ins without Home Manager activation or an installed Pi tree.
{lib}: let
  names = ["rpiv-todo" "rpiv-btw" "rpiv-ask-user-question" "rpiv-skill-changelog" "rpiv-skill-create-handoff"];
  registry = lib.genAttrs names (name: {
    inherit name;
    package = name;
  });
  run = packages: pi: let
    c =
      (lib.evalModules {
        specialArgs.pkgs.piPackages = packages;
        modules = [
          ../modules/home-manager/rpiv.nix
          {
            options = {
              badwater.ai.pi.enable = lib.mkEnableOption "Pi";
              badwater.ai.pi.packages = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
              assertions = lib.mkOption {
                type = lib.types.listOf lib.types.attrs;
                default = [];
              };
            };
            config.badwater.ai.pi = pi;
          }
        ];
      }).config;
  in {
    selected = map (p: p.name) c.badwater.ai.pi.packages;
    valid = lib.all (a: a.assertion) c.assertions;
  };
  withPi = rpiv:
    run registry {
      enable = true;
      inherit rpiv;
    };
in
  assert run (throw "disabled RPIV forced packages") {}
  == {
    selected = [];
    valid = true;
  };
  assert withPi {todo.enable = true;}
  == {
    selected = ["rpiv-todo"];
    valid = true;
  };
  assert withPi {btw.enable = true;}
  == {
    selected = ["rpiv-btw"];
    valid = true;
  };
  assert withPi {
    ask-user-question.enable = true;
    skills.create-handoff.enable = true;
  }
  == {
    selected = ["rpiv-ask-user-question" "rpiv-skill-create-handoff"];
    valid = true;
  };
  assert withPi {skills.changelog.enable = true;}
  == {
    selected = ["rpiv-skill-changelog"];
    valid = true;
  };
  assert !(run registry {rpiv.todo.enable = true;}).valid;
  assert !(run {} {
    enable = true;
    rpiv.todo.enable = true;
  }).valid;
  assert !(run registry {
    enable = true;
    packages = [{name = "pi-btw";}];
    rpiv.btw.enable = true;
  }).valid; true
