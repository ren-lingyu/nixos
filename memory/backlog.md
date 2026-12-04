# Backlog

Pending work and adopted target constraints. Current progress and verification belong in [current.md](current.md). Completed work should leave this list once any durable conclusions have been incorporated into current knowledge; Git history preserves its evolution.

## Scope-based configuration composition

Resource migration, Closure composition and adopted static-data follow-ups are committed through `ed0137d4a8b99a8340f55e5d229080a40ac92d92`. See [architecture.md](architecture.md#construction-semantics-and-layer-boundaries) for the current model and [current.md](current.md#cumulative-architecture-audit-evidence) for the cumulative comparison and evidence boundaries.

- Complete the final source-level consistency review of the transition from `f49cf4367d3826a1db8130f9f91d6ecb2bc5182e` (including its direct child 7e5cbaf) to the fixed candidate ed0137d. Review the architecture contracts, scope and Closure composition, Host/User/Account constructors, ownership of data and constraints, native OS/HM wiring, override propagation, tests and README. Check the old/current UID, login, identity, monitor and full secret-delivery contracts against implementation. The prior uninstantiated Host monitor validation gap has been addressed; do not treat it as pending implementation. Open follow-ups for confirmed defects rather than introducing speculative abstractions. Consolidate intentional changes, regressions and evidence limitations before closing the audit.
- Deferred supplementary audit experiments: compare recursive derivation dependency graphs at f49cf43 and ed0137d (input identities, edges, builder/environment changes and propagation); finish content-level attribution for unresolved generated artifacts and ordered native outputs; optionally retain exact summed `narSize` values and explicit failed-assertion counts. Use the existing Phase I archive and earlier content comparisons if available. The four later checkpoint derivation/output maps already match, both principal endpoint realization requests succeeded, the actual reference-closure sets were compared and final flake checks passed. Do not redo these established experiments without a concrete need. Direct input-name equality and equal closure counts do not establish recursive graph equivalence. If supplementary evidence is deferred further, explicitly preserve that limitation in the closeout rather than claiming exhaustive equivalence.
- Activation and runtime verification are separate from architecture and evaluation evidence. No new activation or comprehensive runtime checks were performed by Phase I. Assess any targeted runtime follow-up independently; do not rotate keys, rekey secrets or activate systems merely to close the source audit.
- Optional test dependency review: reduce use of production resources in `tests/default.nix` and individual suites when synthetic values express the same test contract. Retain actual native implementations as subjects of integration tests. Use synthetic Host facts for the scope projection check. Preserve meaningful coverage. This work is independent of the final architecture audit.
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
