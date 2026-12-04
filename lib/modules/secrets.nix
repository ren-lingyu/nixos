{ lib }: rec {
  userAgeSecretName = uid: "identity.user.${toString uid}.age";

  userSecretName = uid: path: "secrets.user.${toString uid}.${lib.concatStringsSep "." path}";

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
