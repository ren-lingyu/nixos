# Backlog

Pending work and adopted target constraints. Current progress and verification belong in [current.md](current.md). Completed work should leave this list once any durable conclusions have been incorporated into current knowledge; Git history preserves its evolution.

## Scope-based configuration composition

Resource and instance migration is committed. See [architecture.md](architecture.md#construction-semantics-and-layer-boundaries) for the current model and [current.md](current.md#committed-scope-based-configuration-composition) for the test evidence.

- Review construction semantics and restore the relevant input constraints in their owning layers. Start with Host facts (UID values, public addresses, identity and WireGuard fields), monitor types for uninstantiated Hosts, login names and secret leaf paths. Keep native merge and final-state checks in the native module systems and avoid recreating the FP schema. Preserve canonical Account UIDs, spare reservations, independent login names and full User secret delivery.
- If the existing-system derivation differences need further analysis, compare structured fields, ordered native outputs and actual dependency identities against the exact baseline and final commit. Keep evaluation, build and runtime evidence separate.
- In a later phase, assess moving `nixosSystem` and the System instance collection into the scope while preserving resource ownership. Naming, input placement, constructor shape and the timing of global instance checks remain open. A universal closure constructor, arbitrary instance modules and shared API extraction remain deferred.

## Non-personal configuration in User Profiles

Review shared GPG and gpg-agent environment, general SSH client policy, Git behavior separate from personal author and signing data, and tool placement for KeePassXC and credential helpers. Prefer the existing owners where they fit. Reuse alone does not justify a Feature or structured FP option. Base reaches every managed Account, so assess placement and activation scope separately. The exact migration scope, GPG activation policy and need for a separate Feature remain undecided.

## MateBook trust boundary

Retain the goal of reducing MateBook's secret exposure while keeping the required automation and workstation fallback. Reassess the User instantiated on MateBook and its environment under full Profile secret delivery. Account for old generations, generated artifacts, runtime files and possible credential revocation before assigning lower trust.

## Secret material management and deployment

Investigate managing repository ciphertext and Master Identity policy independently of final system configurations while retaining Agenix-rekey deployment. The motivation is architectural coupling. Consider independent FP Master Identity data, supplying a management data source derived from existing domain declarations, or independent management tooling. Avoid duplicate catalogs. A global Secret Registry, derived inventory, replacement delivery mechanism and custom CLI remain unadopted.

## Independent follow-ups

- Verification follow-up: native intermediary registration and nine-file source re-encryption are committed. All four SSH backups now have X25519 and piv-p256 stanzas, but successful YubiKey-only decryption of these backups and Nix evaluation/build have not been established. Validate evaluated declarations and each SSH backup manually or with explicit authorization. Host rekey skips intermediaries and cannot validate these backups. Do not deploy real identities or rotate actual keys.
- See [Secret material management and deployment](#secret-material-management-and-deployment) for the independent Master Identity and management questions.
- Deferred: assess recovery/deployment workflows and retention of ignored legacy SOPS backups when explicitly requested. Login password hashes and actual SSH/WireGuard key rotation remain outside the present task.

## Deferred SSH trust policy

- Establish a managed SSH login authentication path that can be maintained long term, without reliance on unmanaged user keys or temporary trust relationships. The authentication mechanism is undecided.
- Defer a separate known-hosts file or additional server trust isolation. The present benefit does not justify the extra complexity. Revisit it in a future system-wide review of SSH trust.

These are deferred design questions. The unified target implementation is complete.
