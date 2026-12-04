{ lib }: rec {
  userAgeSecretName = uid: "identity.user.${toString uid}.age";

  userSecretName = uid: path: "secrets.user.${toString uid}.${lib.concatStringsSep "." path}";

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

  flattenTree =
    let
      walk =
        prefix: tree:
        lib.concatLists (
          lib.mapAttrsToList (
            name: node:
            if node ? rekeyFile then
              [
                {
                  path = prefix ++ [ name ];
                  inherit (node) rekeyFile;
                }
              ]
            else
              walk (prefix ++ [ name ]) node
          ) tree
        );
    in
    walk [ ];
}
