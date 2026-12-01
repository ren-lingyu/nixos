# Configuration scope construction experiments

Captured on 2026-12-01 UTC. These are historical experiment inputs and observations. The candidate conventions require review before they become project policy.

The project baseline is `632adc6445e3184a97c87fef4c433190e9ae6aeb`. The root lock selected Nixpkgs `2786a2a72088ecf32aea5b3ec52099e6a7cff78f`, personal-nixpkgs `6ab46798ab901e550e0c2840ae489918a3d06df9` and git-agent-workflow `af394f5afdacfa77388acceb3e2f296d5ad90242`. The experiment used Nix 2.35.6 on x86_64 Linux. It imported the baseline's real topology and Base OS secret delivery helpers with fabricated data and mock native options. The loader was the exact commit's `pkgs/lib/overlay-tree.nix`, extracted via local Git archive. The personal-nixpkgs root export lacks `lib.overlays`. The project prototype's test wiring imports the same loader file from the locked input.

## Selection and fidelity

| Retained paths under files/ | Purpose and provenance |
| --- | --- |
| `scope.nix`, `experiments.nix`, `supplement.nix` | Actual executed temporary constructor and test expressions. These are original bytes, outside the project commit. |
| `fixtures/*/*/overlay.nix` | Six original files preserving the actual loader directory hierarchy. |
| `run.py` | Original driver for the primary cases. |
| `observations.json`, `supplement-observations.json` | Derived JSON records of actual per-case exit status, result or diagnostic. The absolute experiment root was replaced with `<experiment-root>`. |

The loader, dependency sources and project tree are reproducible from pinned commits and were omitted. Cache, source snapshots, unrelated logs and actual encrypted materials were excluded. Original captures passed byte comparison against the experiment directory. The formatted project prototype was maintained separately in the working tree. The archived constructor identifies the executed experiment version, not the later formatted working-tree candidate.

## Replay

Resolve the baseline source and locked Nixpkgs path from a local clone containing the project commit. Substitute the clone's absolute path in this expression.

```sh
nix eval --offline --no-write-lock-file --impure --json --expr '
  let p = builtins.getFlake "git+file:///ABSOLUTE/PROJECT?rev=632adc6445e3184a97c87fef4c433190e9ae6aeb";
  in { project = toString p.outPath; nixpkgs = toString p.inputs.nixpkgs.outPath; }'
```

From a personal-nixpkgs clone containing the locked commit, extract the loader source into a separate replay directory. Set `project`, `nixpkgs` and `loader` to absolute Nix paths from those two steps. Choose a case from the corresponding observations file. For the supplemental cases use `supplement.nix`. The optional driver writes observations beside itself, so run it from a scratch copy of `files/`.

```sh
git -C "$personal_checkout" archive 6ab46798ab901e550e0c2840ae489918a3d06df9 pkgs/lib |
  tar -x -C "$replay_directory"
case_name=B_overlays
nix eval --offline --no-write-lock-file --json --file ./files/experiments.nix \
  --apply "f: f { project = $project; nixpkgs = $nixpkgs; loader = $loader; caseName = \"$case_name\"; }"
```

Primary archive replay covered `A_builtinArgs`, `B_overlays`, `C_native`, `C_missingSide`, `D_bind` and `E_topology`. Supplemental replay covered `D_headless` and `E_collision`. These replays matched the recorded JSON projections or the expected errors and exit statuses. Across both record files, twelve cases returned values and fourteen produced the intended error. A replay failure should be assessed against the original recorded diagnostic.

## Findings and limits

- A. Nixpkgs treats the callable value as a function and recovers its argument signature. The builtins distinguish it from a lambda. Automatic and explicit arguments and the upstream override were observed. Native evaluation attempted to call an accidentally imported resource with module arguments and gave the expected argument mismatch.
- B. The directory loader provides nested scopes. A dependency added in a root overlay reached nested callPackage injection without becoming a direct member of that nested scope. `hosts.overrideScope` updated both the native Host result and a User's cross-namespace dependency. `hosts.packages hosts` enumerated only declared Host resources in this fixture.
- C. Native merge produced before/plain/after and the forced value. Unknown and invalid values received native diagnostics. A plain false enable conflicted with selection; forced false worked. An absent OS side produced an explicit diagnostic and an unused throwing HM side stayed lazy. A missing peer expressed as a native assertion did not cause automatic import.
- D. UID keys bind independently of reservation names or usernames. The same User produced distinct homes and selections. Base OS delivered the mock secret at mode 0400 and selected Agent consumed its projected HM path. Monitor wiring reached both scopes. Supplemental evaluation covered Greeter with a default monitor, a headless Host, and a selected Greeter without a default.
- E. The topology consumed the uninstantiated Host and its changed number altered the Workload endpoint. The supplemental uniqueness check rejected a duplicate number without invoking system evaluation. Output projection used a mock system constructor.

The separately formatted project prototype passed its standalone evaluation and the root offline flake check. Four whole-system toplevel derivation paths and the projected warnings and failed assertions matched the committed baseline. These experiments did not run real system builds, activation, deployment or secret operations. The native tests model the OS/HM boundary rather than instantiating full HM systems through the new scope.
