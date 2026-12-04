{ lib, llib }:
uid: account:
{ config, ... }:
let
  ageIdentity = account.profile.identity.keys.age;
  secretLeaves = llib.modules.secrets.flattenTree account.secrets;
  secretName = llib.modules.secrets.userSecretName uid;
  ownership = {
    owner = account.username;
    group = "root";
    mode = "0400";
  };
in
{
  age.secrets =
    lib.optionalAttrs ((ageIdentity.private.key or null) != null) {
      ${llib.modules.secrets.userAgeSecretName uid} =
        ownership
        // {
          rekeyFile =
            assert lib.assertMsg (builtins.isPath ageIdentity.private.key)
              "User `${account.profile.name}` age identity must reference an encrypted file.";
            ageIdentity.private.key;
        }
        // lib.optionalAttrs (ageIdentity.private.path != null) { inherit (ageIdentity.private) path; };
    }
    // builtins.listToAttrs (
      map (
        secret: lib.nameValuePair (secretName secret.path) (ownership // { inherit (secret) rekeyFile; })
      ) secretLeaves
    );

  home-manager.users.${uid}.self.secrets = lib.foldl' lib.recursiveUpdate { } (
    map (
      secret:
      lib.setAttrByPath secret.path { inherit (config.age.secrets.${secretName secret.path}) path; }
    ) secretLeaves
  );
}
