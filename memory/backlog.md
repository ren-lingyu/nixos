# Backlog

Pending work and adopted target constraints. Current progress and verification belong in [current.md](current.md). Completed work should leave this list once any durable conclusions have been incorporated into current knowledge; Git history preserves its evolution.

## Scope-based configuration composition

- Host audit candidates: move the monitor value to assembly first. Then capture Host identity and WireGuard facts in dedicated native module contributions, retaining lazy optional branches, required identity checks and final nftables assertion. Confirm targeted coverage for absent optional identity, enabled/disabled WireGuard and final config before migration. Keep reservation lookup available independently of selected accounts. For machine user declarations pass the resolved reservation or a narrow reservation interface; retain merged login/home reads and verify with a reassigned UID and a distinct login name, checking that WSL still targets the same users.users entry, before changing machine wiring. Existing constructor/override, host-registry and firewall tests cover facts and network behavior; they do not establish all machine-level outcomes. No blanket self.host option or removal decision has been adopted.

- Candidate from account audit: import identity and ordinary secret delivery per selected UID alongside accountModule, keep cross-account checks in callHost and resolve HM paths from final OS config. Remove the accounts injection and replace fixture metadata assertions with observable outputs. No production consumer requires a global accounts option.

Resource migration and Closure-based System composition are committed. See [architecture.md](architecture.md#construction-semantics-and-layer-boundaries) for the current model and [current.md](current.md#committed-closure-scope-and-system-output-projection) for the Closure verification evidence.

- Review the remaining construction constraints for Host identity, monitor types for uninstantiated Hosts, login names and secret leaf paths. Keep native merge and final-state checks in the native module systems and preserve canonical Account UIDs, spare reservations, independent login names and full User secret delivery.
- If the earlier Registry-to-scope derivation differences need further analysis, compare structured fields, ordered native outputs and actual dependency identities against the exact baseline and final commit. Keep evaluation, build and runtime evidence separate.
- Global instance check placement, arbitrary instance modules and shared API extraction remain deferred.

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
