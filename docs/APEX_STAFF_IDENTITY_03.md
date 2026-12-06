# Bridge 0.3 — Professional Identity (candidate)

Base: main `2e13042ab5a42d9918761d674339ec06f1e027cd` (Bridge 0.2, PR #233, post-merge FAST 47696285957 PASS).

## Contract
- Preserve legacy market, staff effects, payroll, contracts, save path and physics. Add only `staff_identity_registry` in the existing Garage team record after successful hire/release/payroll; no second save file. No read-side migration write; existing contracted staff are projected on inspection and captured at the next successful transaction, including their final salary or release.
- Identity is independent of the current role and contract. For legacy catalog instances only, derive `apex:legacy:v1:` + SHA-256 of the JSON pair `[origin_team_key, legacy_catalog_id]`. Origin is immutable, not the future employer. Distinct teams may already have cloned catalog IDs; never silently collapse them. The registry is stored at the origin in this stage. Cross-team reassignment and global directory integration are not yet implemented; later migration must preserve IDs and resolve provenance explicitly.
- Keep names and specialties already observed; no fabricated prior history, personality ratings, new skills, salary estimates or automatic multipliers. Departed identities remain without an active assignment; historical employers before the first observable contract are unknown. Active roles are projected from the authoritative roster, not duplicated in storage.
- Unknown schemas, malformed registries and ambiguous active identity profiles block the identity projection/update; do not overwrite opaque data. The legacy operation continues with unchanged authority. Read-only output is detached. JSON schema integer/float equality is normalized only for the known schema, never used to rewrite unknown payloads.
- Existing Garage transaction persistence semantics are unchanged (including pre-existing save-failure behavior). No newly invented atomic guarantee. No automatic transfers, exclusive global hiring, new professions, simulated learning, historical public figures or Atlantic UI activation in this stage.

## Verification gates
24 real candidate/origin combinations, deterministic distinct IDs, no writes on read or rejected duplicate, release/re-hire/expiry and reload, legacy migration, malformed/unknown schema, profile conflict. Preserve the original 0.6.5.0 fingerprint and full factory checks; verify the new registry independently against observed contracts at every historical checkpoint. FAST and native preflight still required. No release before acceptance.
