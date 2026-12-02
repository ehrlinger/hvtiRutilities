# `dev/specs`

Design notes, implementation plans, findings and meeting handoffs for
`hvtiRutilities`. Not shipped — `dev` is in `.Rbuildignore`.

Each file is written to be self-contained: it assumes no memory of the session
that produced it, and it says what it decided rather than what was discussed.

**Naming:** `YYYY-MM-DD-topic-KIND.md`, where `KIND` is one of

| kind | what it is |
|---|---|
| `design` | what to build and why, with the alternatives and their costs |
| `plan` | how to build it — the steps, the tests, the order |
| `findings` | what was discovered, usually a defect or a defect class |
| `handoff` | what a meeting decided, captured before it evaporates |

A `handoff` is raw material. It becomes a `design` before anything is built.

---

## Index

Newest first. Where a note carries a `**Status:**` line, the status below
condenses it; `plan` files carry none.

| date | note | status |
|---|---|---|
| 2026-12-02 | [Correcting a delivered study checkpoint: plan](2026-12-02-checkpoint-correction-plan.md) | plan for the design below; 8 tasks; records 4 spec amendments; not started |
| 2026-12-02 | [Correcting a delivered study checkpoint](2026-12-02-checkpoint-correction-design.md) | design; decisions C1 to C6 taken 2026-12-02; not built; spans qhsprograms (Part C delivery, folder split) |
| 2026-12-01 | [Reproducible at submission: verify, then freeze](2026-12-01-submission-reproducibility-design.md) | design; approved 2026-12-01, amended the same day (revision thaw, `study_restore()`; the submitted manuscript checked for by hash, never committed); not built; spans hvtiR (package-side guard, `doctor()` line) |
| 2026-10-23 | [Working-read gate: implementation plan](2026-10-23-working-read-gate-plan.md) | plan for the design below; Part A here (four tasks), Part B in hvtiRtemplates (four tasks) |
| 2026-10-23 | [The working-read gate: draft or final, not the folder](2026-10-23-working-read-gate-design.md) | design; approved 2026-10-23, section 7 included; amends decision 5 of the one-version-scheme design; not built |
| 2026-10-13 | [One version scheme: implementation plan (deprecation release)](2026-10-13-one-version-scheme-plan.md) | plan for the design below; nine tasks; the removal release gets its own plan |
| 2026-10-13 | [One version scheme for study datasets: dated versions with provenance, and working reads](2026-10-13-one-version-scheme-design.md) | design; approved 2026-10-13; sub-project A of hvtiRtemplates' dataset-creation design; retires the 2026-09-21 release contract |
| 2026-09-25 | [Study abbreviation lists: one list per study, over a group default](2026-09-25-study-abbreviations-design.md) | design; §2 and §3 decided 2026-09-25, §8 decided 2026-09-27; built as `study_abbreviations()` and `add_abbreviation()` (1.4.2); the census-based starter list, 39 entries with spellings per entry, ships in 1.4.3 |
| 2026-09-24 | [Study checkpoints and closure to `CORR_STUDIES`](2026-09-24-study-checkpoint-design.md) | design under review (PR #147) |
| 2026-09-21 | [`hvtiRutilities` dataset release consumer plan](2026-09-21-dataset-release-consumer-plan.md) | consumer plan for the contract below |
| 2026-09-21 | [Dataset release and study adoption contract](2026-09-21-dataset-release-contract-design.md) | superseded 2026-10-13 by the one-version-scheme design, which retires it |
| 2026-09-17 | [`cache_fit()` implementation plan](2026-09-17-cache-fit-plan.md) | plan for the design below |
| 2026-09-17 | [A strict, call-keyed cache for expensive fits: `cache_fit()`](2026-09-17-cache-fit-design.md) | approved design; pending implementation plan |
| 2026-09-17 | [Porting SAS `PROC UNIVARIATE` to `proc_univariate()`](2026-09-17-proc-univariate-design.md) | approved; awaiting SAS oracle run |
| 2026-09-17 | [`proc_univariate()` SAS oracle kit plan](2026-09-17-proc-univariate-oracle-plan.md) | plan for PR A of the design above |
| 2026-09-17 | [`proc_univariate()` implementation plan](2026-09-17-proc-univariate-plan.md) | plan for PR B of the design above; runs after #118, #119, #120 merge |
| 2026-09-16 | [Porting SAS `PROC FREQ` to `proc_freq()`](2026-09-16-proc-freq-design.md) | implemented; revised after final review |
| 2026-09-16 | [`proc_freq()` — plan](2026-09-16-proc-freq-plan.md) | plan for the design above |
| 2026-09-15 | [Study setup and adoption][study-setup] | approved; implementation planned across four repositories/worktrees |
| 2026-09-15 | [Study contract implementation][study-contract-plan] | implementation plan for `hvtiRutilities` |
| 2026-09-15 | [`add_job()` and numbered layouts][add-job-plan] | implementation plan for `hvtiRtemplates` |
| 2026-09-15 | [Study API downstream migration][downstream-plan] | implementation plan for active `hvtiRdatabuild` work |
| 2026-09-15 | [`study-setup` production command][qhsprograms-plan] | implementation plan for the new qhsprograms ADO repository |
| 2026-09-08 | [Handoff — macro port coverage, and the number nobody can re-derive](2026-09-08-macro-port-coverage-handoff.md) | open; the headline "32 of 176" is unreproducible **and** over a 57% denominator |
| 2026-09-04 | [Handoff — `hvtiGraphics` documents a `label_map()` shape that no longer exists](2026-09-04-hvtigraphics-label-map-shape-handoff.md) | open; **execute in `hvtiGraphics`**, not here |
| 2026-09-02 | [Ordinal variables — the representation decision](2026-09-02-ordinal-representation-design.md) | decision note; §7 open, awaiting the statisticians |
| 2026-09-02 | [Handoff — ordinal variables](2026-09-02-ordinal-representation-handoff.md) | step 1 answered by the design note above |
| 2026-09-02 | [Labels — length, fallback, value labels, and what `r_data_types()` is doing wrong](2026-09-02-label-length-and-fallback-design.md) | approved; §7 decided (B then C); B has a plan, C does not; §4.2 (distinct labels by abbreviation) proposed 2026-09-24, built in `label_map()` (`abbreviations`, `over_cap`); §4.2.1 superseded 2026-09-25 by the study-abbreviations design |
| 2026-09-02 | [Handoff — label length, the fallback rule, and the exception that is not one](2026-09-02-label-length-and-fallback-handoff.md) | answered by the design note above |
| 2026-09-02 | [`use_value_labels` — plan for the design note's §7 option B](2026-09-02-r-data-types-value-labels-plan.md) | plan for §7 of the label design above |
| 2026-08-26 | [Job-type inventory — the level-one corpus sweep](2026-08-26-job-type-inventory-design.md) | implemented here; `hvtiRtemplates` re-export pending |
| 2026-08-26 | [Job-type inventory — plan](2026-08-26-job-type-inventory-plan.md) | plan for the design above |
| 2026-08-25 | [Read layer, dataset manifest, and lazy parquet cache](2026-08-25-read-layer-manifest-parquet-design.md) | approved in outline |
| 2026-08-25 | [Read layer, manifest, parquet — plan](2026-08-25-read-layer-manifest-parquet-plan.md) | plan for the design above |
| 2026-08-17 | [Findings: verification gates that pass without verifying](2026-08-17-verification-gates-findings.md) | one confirmed defect, plus a defect class |
| 2026-08-17 | [Study initialization — `study_init()` and `study_status()`](2026-08-17-study-init-design.md) | approved |
| 2026-08-17 | [Study initialization — plan](2026-08-17-study-init-plan.md) | plan for the design above |
| 2026-08-17 | [Provenance in `hvtiRutilities` — plan](2026-08-17-hvtirutilities-provenance-plan.md) | standalone plan, no design note |
| 2026-08-14 | [Extending `proc_means()` to the `unistats` vocabulary](2026-08-14-proc-means-unistats-design.md) | approved |
| 2026-08-14 | [`proc_means()` unistats — plan](2026-08-14-proc-means-unistats-plan.md) | plan for the design above |
| 2026-08-05 | [Port of SAS `PROC CONTENTS` and `PROC MEANS`](2026-08-05-proc-contents-means-design.md) | approved |
| 2026-08-05 | [`proc_contents()` / `proc_means()` — plan](2026-08-05-proc-contents-means-plan.md) | plan for the design above |
| 2026-07-10 | [SAS macro canonicalization (Phase 0)](2026-07-10-sas-macro-canonicalization-design.md) | shipped in 1.0.4 |
| 2026-07-10 | [SAS macro canonicalization — plan](2026-07-10-sas-macro-canonicalization-plan.md) | plan for the design above |

[study-setup]: 2026-09-15-study-setup-legacy-adoption-design.md
[study-contract-plan]: 2026-09-15-study-contract-implementation-plan.md
[add-job-plan]: 2026-09-15-add-job-numbered-layout-plan.md
[downstream-plan]: 2026-09-15-study-api-downstream-migration-plan.md
[qhsprograms-plan]: 2026-09-15-qhsprograms-study-setup-plan.md

`artifacts/` holds supporting output referenced by the notes above.
