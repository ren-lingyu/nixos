{ lib }:
let
  validateTree =
    tree:
    assert builtins.isAttrs tree;
    lib.mapAttrs (
      name: node:
      assert lib.assertMsg (
        builtins.match "[A-Za-z0-9_-]+" name != null && name != "rekeyFile"
      ) "Invalid secret path component `${name}`.";
      assert builtins.isAttrs node;
      if node ? rekeyFile then
        assert lib.assertMsg (
          builtins.attrNames node == [ "rekeyFile" ] && builtins.isPath node.rekeyFile
        ) "Invalid secret leaf `${name}`.";
        node
      else
        validateTree node
    ) tree;
in
lib.types.mkOptionType {
  name = "secretTree";
  description = "User secret declaration tree";
  check = builtins.isAttrs;
  merge = loc: defs: validateTree (lib.options.mergeOneOption loc defs);
}
