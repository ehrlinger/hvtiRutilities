# Package index

## Data Import

Read clinical data files as stored. Type conversion is opt-in via
convert_types, because coercing a two-valued numeric to logical breaks
0/1 event and censoring flags.

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  : Read and prepare a clinical dataset in one step

## Data Type Conversion

Automatically infer and convert column types, and read back which rule
fired on which column.

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  : Automatically infer and convert data types
- [`type_conversion_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/type_conversion_report.md)
  : Read the per-column type-conversion report

## Variable Labels

Extract, look up, register and override variable labels, and declare the
code-to-text mappings for coded variables

- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  : Build a lookup map of data labels
- [`get_label()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_label.md)
  : Look up the label for a single variable
- [`get_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/get_labels.md)
  : Look up labels for multiple variables at once
- [`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md)
  : Add or update labels in a label map
- [`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)
  : Apply label overrides from a YAML file
- [`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
  : Declare value labels for coded variables from a YAML file
- [`strip_level_prefix()`](https://ehrlinger.github.io/hvtiRutilities/reference/strip_level_prefix.md)
  : Strip a leading code prefix from level text
- [`level_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/level_map.md)
  : Report what stripping a code prefix would do to a dataset's levels
- [`clean_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/clean_labels.md)
  : Apply label overrides from a YAML file (deprecated)

## Data Documentation

Build data dictionaries, summarise variables, and compare dataset
versions

- [`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md)
  : Build a data dictionary from a labeled dataset
- [`dataset_schema()`](https://ehrlinger.github.io/hvtiRutilities/reference/dataset_schema.md)
  : Column-level schema of a dataset
- [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  : Describe a dataset's variables, in the style of SAS PROC CONTENTS
- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  : Summarise numeric variables, in the style of SAS PROC MEANS
- [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md)
  : Summarise and test numeric variables, in the style of SAS PROC
  UNIVARIATE
- [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md)
  : Frequency tables, in the style of SAS PROC FREQ
- [`proc_print()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_print.md)
  : Targeted prints of matching rows, in the style of SAS PROC PRINT
  with WHERE
- [`followup_check()`](https://ehrlinger.github.io/hvtiRutilities/reference/followup_check.md)
  : Check recorded follow-up before a time-related analysis
- [`duplicate_keys()`](https://ehrlinger.github.io/hvtiRutilities/reference/duplicate_keys.md)
  : Find rows that repeat a key, and choose which to keep
- [`compare_datasets()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_datasets.md)
  : Compare two versions of a dataset

## Dataset Versioning

Track and verify dataset integrity with SHA-256 checksums

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  : Create or update a dataset manifest file
- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  : Verify all datasets listed in a manifest

## Data Generation

Generate labeled sample and synthetic datasets

- [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  : Generate Synthetic Cardiac Surgery Survival Data
- [`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)
  : Generate a sample dataset for testing

## Echocardiographic Z-Scores

Pediatric Heart Network BSA-adjusted z-scores and Haycock body surface
area

- [`phn_zscore()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore.md)
  : Pediatric Heart Network echocardiographic z-scores
- [`phn_zscore_table()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore_table.md)
  : The Pediatric Heart Network z-score coefficients
- [`bsa_haycock()`](https://ehrlinger.github.io/hvtiRutilities/reference/bsa_haycock.md)
  : Body surface area by the Haycock formula

## SAS Macro Canonicalization

Inventory a legacy SAS macro library and resolve name collisions

- [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md)
  : Triage a directory of legacy SAS macro files
- [`sas_macro_defs()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_macro_defs.md)
  : Extract every macro definition from a SAS file
- [`sas_macro_signature()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_macro_signature.md)
  : Parse the documentation header of a legacy SAS macro file
- [`write_macro_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_macro_manifest.md)
  : Write the canonical macro manifest
- [`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)
  : Write the macro name-collision report

## SAS Parity

Compare an R result against its SAS reference under derived tolerances

- [`parity_tolerance()`](https://ehrlinger.github.io/hvtiRutilities/reference/parity_tolerance.md)
  : Tolerance classes for SAS parity comparison
- [`compare_parity()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_parity.md)
  : Compare one R quantity against its SAS reference
- [`parity_headline()`](https://ehrlinger.github.io/hvtiRutilities/reference/parity_headline.md)
  : Summarise a parity table as one reviewer-facing claim

## Study Setup

Initialize a registered study or an exploration of one, promote an
exploration once the Tracker registers it, and audit whether a study is
ready

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  : Set up study identity and directories

- [`study_update_identity()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_update_identity.md)
  : Record a verified study identity

- [`study_verify()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_verify.md)
  : Verify a hand-entered study identity against Study Tracker

- [`study_recover()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_recover.md)
  :

  Recover a missing `_study.yml` from CORR_STUDIES

- [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md)
  : Give an exploration its own Study Tracker ID

- [`study_declare()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_declare.md)
  : Declare the packages a study needs

- [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md)
  : Install a package a study needs, or say how

- [`guard_snapshot()`](https://ehrlinger.github.io/hvtiRutilities/reference/guard_snapshot.md)
  : Refuse a renv snapshot taken from the wrong R

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  : Register a study dataset

- [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  : Name a study's working dataset without registering it

- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  : Audit a study's reproducibility readiness

- [`study_checklist()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checklist.md)
  : Render a study audit as a markdown checklist

- [`preflight_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/preflight_report.md)
  : Audit the analysis environment before running an analysis

## Study Checkpoints

Snapshot a study’s code at each checkpoint, record its documents by
checksum, and record its closure

- [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
  : Record a study checkpoint
- [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
  : Push pending study checkpoints
- [`study_checkpoint_remote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_remote.md)
  : Record a study's checkpoint remote
- [`study_checkpoint_withdraw()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_withdraw.md)
  : Withdraw a checkpoint before it is delivered
- [`study_checkpoint_correct()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_correct.md)
  : Correct a study checkpoint, delivered or not
- [`study_checkpoint_carry()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_carry.md)
  : Record, in the right study, a checkpoint filed in the wrong one
- [`study_render_commit()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_commit.md)
  : Commit the study's code before a render
- [`study_render_record()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_record.md)
  : Record what a render published
- [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  : Close or reopen a study

## Study Manifest and Data Contract

Locate a study from its `_study.yml`, resolve its paths, and read and
reconcile its built dataset

- [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  : Read the study manifest
- [`study_abbreviations()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_abbreviations.md)
  : The abbreviation list a study's labels use
- [`add_abbreviation()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_abbreviation.md)
  : Add a phrase to a study's abbreviation list
- [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
  : Locate the study root
- [`sas_path()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_path.md)
  : Build a path under the study root
- [`built_path()`](https://ehrlinger.github.io/hvtiRutilities/reference/built_path.md)
  : Path to the study's built dataset
- [`built_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/built_manifest.md)
  : Record the state of the built dataset
- [`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)
  : Resolve a directory in the study layout
- [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  : Read the study's built dataset
- [`review_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_built.md)
  : Review a rebuilt study dataset before registering it
- [`source_changed()`](https://ehrlinger.github.io/hvtiRutilities/reference/source_changed.md)
  : Has a registered dataset been rebuilt since it was registered?
- [`check_data_updates()`](https://ehrlinger.github.io/hvtiRutilities/reference/check_data_updates.md)
  : Check a study for published dataset updates
- [`review_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_data_update.md)
  : Review one published dataset release
- [`adopt_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/adopt_data_update.md)
  : Adopt one published dataset release
- [`cohort_counts()`](https://ehrlinger.github.io/hvtiRutilities/reference/cohort_counts.md)
  : Count the analysable cohort
- [`assert_cohort()`](https://ehrlinger.github.io/hvtiRutilities/reference/assert_cohort.md)
  : Assert the cohort matches a job-level expectation

## Provenance

Record what produced a filed result, in a JSON sidecar beside it

- [`provenance_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_data.md)
  : Snapshot a registered data file for provenance
- [`provenance_artifact()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_artifact.md)
  : Snapshot an input artifact for provenance
- [`capture_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/capture_provenance.md)
  : Capture an explicit job provenance payload
- [`publish_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/publish_provenance.md)
  : Publish captured provenance beside a completed output
- [`record_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/record_provenance.md)
  : Capture and publish provenance for an existing output
- [`provenance_path()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_path.md)
  : Name the provenance sidecar for an output

## Caching

Compute expensive results once and reload them only while their inputs
are unchanged

- [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  : Cache an expensive computation, strictly
- [`cache_would_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_would_fit.md)
  : Would cache_fit() compute, or load?

## Analysis Taxonomy

The two-letter prefix system inherited from the CORR analysis binder

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  : Analysis prefix taxonomy
- [`hvti_non_prefixes()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_non_prefixes.md)
  : Second fields that are not analysis prefixes
- [`hvti_prefix_folds()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_prefix_folds.md)
  : Legacy prefixes folded into a taxonomy prefix

## Corpus Inventory

Sweep the job corpus, mostly by filename, for which studies ran which
job types

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  : Inventory the job files under one or more corpus roots
- [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  [`print(`*`<hvti_job_census>`*`)`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  : Roll a job-file inventory up to studies and prefixes

## Candidate Pool Preparation

Getting a covariate list out of a SAS job and into a model without
changing the model on the way. Each of these exists because of a failure
that was silent: a comment swallowing a variable name, a mean-imputed
binary being dummy-coded, a screen spending its step budget on five
forms of one concept, a rank-deficient design from two names for the
same thing.

- [`sas_variable_block()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_variable_block.md)
  : Read a variable list out of a SAS job
- [`covariate_audit()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariate_audit.md)
  : Audit what would happen to each covariate in a model
- [`imputed_levels()`](https://ehrlinger.github.io/hvtiRutilities/reference/imputed_levels.md)
  : Levels of a column that are not clean integers
- [`covariates_to_numeric()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariates_to_numeric.md)
  : Apply what covariate_audit() reports
- [`pool_collinear_pairs()`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_collinear_pairs.md)
  : Candidate pairs carrying the same information under unrelated names
- [`concept_of()`](https://ehrlinger.github.io/hvtiRutilities/reference/concept_of.md)
  : The concept a candidate variable belongs to
- [`concept_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/concept_map.md)
  : Map a candidate pool to concepts
- [`prune_to_one_form()`](https://ehrlinger.github.io/hvtiRutilities/reference/prune_to_one_form.md)
  : Prune a candidate pool to one form per concept
- [`selection_crowding()`](https://ehrlinger.github.io/hvtiRutilities/reference/selection_crowding.md)
  : Concepts represented more than once among selected covariates
- [`POOL_AFFIXES`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_conventions.md)
  [`POOL_PLAIN_SUFFIX`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_conventions.md)
  [`POOL_MIN_STEM`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_conventions.md)
  : Affix conventions for grouping a SAS candidate pool into concepts

## Package Utilities

- [`hvtiRutilities-package`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities-package.md)
  : hvtiRutilities: Utilities to work with SAS data in R.
- [`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
  : Display the NEWS file
- [`r_dir_impurities()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_dir_impurities.md)
  : Report top-level executable code in an R directory
