# Backlog

Pending work and adopted target constraints. Current progress and verification belong in [current.md](current.md). Completed work should leave this list once any durable conclusions have been incorporated into current knowledge; Git history preserves its evolution.

## Scope-based configuration composition

**Adopted direction. Implementation pending.** The current FP framework delivered explicit resource selection, globally readable configuration, control over native imports and fine-grained reuse. Its custom option schema also models ordinary constructor inputs, resolves references, converts fragments and assembles systems. Move resource organization, structured data construction and import selection into ordinary Nix expressions. Keep business options, definitions, merge priorities, configuration dependencies and final evaluation in the native NixOS and HM module systems. Keep flake-parts for output composition and any needed top-level instance collection. Structured results preserve facts for independent consumers and cross-instance checks without extracting data from native modules. The migration should be transparent to native implementations, with business changes made for independent reasons.

### Scope and resource construction

- Use a fixed-point scope with overlays for `hosts`, `users`, `features` and `workloads`. Build on the personal nixpkgs overlay and scope model. Prefer the generic directory aggregation in `inputs.personal-nixpkgs.lib.overlays.mkOverlays` and take dependency-injection cues from `lib.tests.mkChecks`. Use direct resource references and normal function arguments. Keep external inputs in the root flake and connect specific modules, packages and overlays through overrides or overlays.
- `callHost`, `callUser`, `callFeature` and `callWorkload` provide the common `__functor` convention. Resources are called directly. Each call returns a structured configuration object containing a legal native `module`, with no requirement that the result itself be callable or support a generic override method. Keep relevant static facts and instance data available for consumers and project them at the boundary. The four kinds can have distinct schemas. Keep constructor inputs distinct from native definitions. Avoid string-based references, universal descriptors, module-level metadata extraction and a generic instance `modules` parameter.
- Derive `hostTopology` from the complete Host resource set, including Hosts without an exported System, and keep its dependencies on Host facts acyclic. Host construction consumes scope members `baseModule` and `homeManager`, and the output boundary uses `nixosSystem`. Carry `specialArgs` provisionally on the structured Host result and retain necessary HM `extraSpecialArgs`. Preserve resource names in attribute sets. Convert to lists where native interfaces or actual ordering semantics require them.

### Selection, binding and delivery

- Organize one Feature per name with internal OS and HM contributions. Host consumes OS and User consumes HM. A side can be absent or unused, and the unused side should remain lazy. Membership in the Feature or Workload instance attribute set expresses selection. Construction contributes its native top-level enable. Call arguments normally map to native options, and a resource can interpret arguments when it needs to control imports. Let native definitions merge through the native module system. Check actual dependencies natively and preserve independent OS/HM selection without implicit imports, activation or configuration across Features. Diagnostic behavior for selecting a resource with no implementation on the requested side remains open.
- Host owns machine facts, UID reservations and OS construction. User owns personal configuration, identity and secrets and contributes HM. Host binds the UID-keyed user instances into native OS and HM user maps and composes the User HM modules. Keep canonical decimal UID keys, independent login names, home defaults and identity force semantics. Reservation names have no relationship to login names or User resource names. UID validity depends on reserved integer values, and spare reservations remain valid. User calls need no explicit UID. The regular native options carry the bound UID.
- User-specific contributions can configure selected Features, as with Agent providers, while selection stays with the instance. Host and Base consume structured User data for identity and full User secret delivery. Base OS creates `age.secrets` and projects read-only runtime paths to HM. Preserve current names, ownership, modes, identity delivery and the one-way data flow. Keep the semantics native consumers need from `host`, `hostRegistry`, `hostTopology` and `accounts` through appropriate projection. Keep business-specific data near its owners.

### Output, verification and deferred work

- Keep `nixosConfigurations` outside the scope as a collection of complete Host results, one construction per System. flake-parts may carry the collection as a lightweight option. At the output boundary, extract the native inputs and call `nixosSystem`. Retain Host-owned platform configuration and keep structured data available for global checks.
- Use constructor assertions for necessary prerequisites, native assertions for final configuration dependencies, and checks for cross-resource and cross-instance invariants. Preserve Host number uniqueness, monitor and WireGuard consistency, UID binding, unique login names, absolute home paths and secret-tree validity. Retain `lib.tests.mkChecks`, migrate meaningful tests to actual scope resources and final outputs, and retire fixtures whose only purpose is the old FP schema. Compare the four toplevel `drvPath` values, failed assertions and warnings against the official baseline and run the full flake check. Explain any behavior differences before adoption. Keep prototype, evaluation, check, build, deployment and runtime evidence at their respective scope.
- Implementation should verify callable attrset recognition, `__functor` with `callPackage` and `makeOverridable`, overlays passing updated receiver data, overlay order, nested dependency visibility, and separation of `makeScope` management attributes from resource enumeration. Exercise Host and User binding, Niri monitors and OS/HM selection, Agent provider contributions, a topology-dependent Workload and laziness of an unused Feature side. Choose signatures, override semantics, layout, projections and diagnostic details from that evidence.
- Defer `callClosure`, scope-owned System collections, extraction of a shared public API, generic output extraction and arbitrary instance module parameters. A separate fragment language, extra generic resource or secret registries, and a renewed secret selection tree are outside the adopted direction. Master Identity policy, secret management, MateBook trust and the other backlog items remain independent.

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
