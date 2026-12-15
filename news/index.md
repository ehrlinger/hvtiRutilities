# Changelog

## hvtiRutilities 1.5.33

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  writes a `.renvignore` that ignores outputs by extension (reports,
  figures, saved estimates and data, current and SAS-era formats, each
  in lower and upper case, since renv matches case-sensitively), plus a
  job’s run records, `.quarto/`, `.Rproj.user/` and `_archive/`, instead
  of ignoring whole folders. The folder lines hid the jobs that
  templates scaffold into `datasets/`, `graphs/` and `documents/` (`bd`,
  `hp`, `hs`, `lp-mirror`, `ar`) from renv, so a package only those jobs
  used never reached an implicit-mode `renv.lock`. Run on an existing
  study,
  [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  now removes those retired folder lines, however they are spaced or
  slashed, keeps the file’s mode, and reports the lines in the result’s
  `"renvignore_removed"` attribute; every other line is kept.

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  and
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  no longer stop with “invalid multibyte string” on a file name that is
  not valid in the session encoding. The `.checkpoint`/`.git` prune ran
  before such names were escaped.

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  and
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  read a dotted R job such as `dp.spaghetti.echo.qmd` as
  `hvtiRtemplates::add_job()`’s
  `<prefix>[.<qualifier>].<subject>.<type>.qmd` form only when the file
  declares that `SUBJECT` and `TYPE`. A census over `/studies` found 721
  legacy R jobs in 139 studies that had lost their last two qualifiers
  to the name-only reading
  ([\#200](https://github.com/ehrlinger/hvtiRutilities/issues/200)).

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  and
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  say more when the key repeats: how many key values repeat and on how
  many rows, how many of those rows are exact copies, and which other
  columns differ within a repeated key, with the number of keys each
  affects. Counts and column names only, never a value. Before, the
  message gave one count and suggested adding a date.

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)’s
  help no longer calls it a filename-only sweep that opens no file: it
  reads the `SUBJECT` and `TYPE` lines of a dotted R job whose name
  could be `hvtiRtemplates::add_job()`’s template-first form.

## hvtiRutilities 1.5.32

- [`study_checkpoint_correct()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_correct.md)
  corrects a checkpoint recorded with the wrong kind, date, note,
  attributes or snapshot, or in the wrong study, after it has been
  delivered. Nothing pushed moves: a `corrected-<n>` tag is added to the
  original commit and a correction entry goes to the outbox; a
  replacement checkpoint carries `supersedes`. A checkpoint delivered
  nowhere is withdrawn instead.
  [`study_checkpoint_carry()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_carry.md)
  records a checkpoint moved out of another study, with a `carried_from`
  pointer to the original commit.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  counts corrected and moved checkpoints.
- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  now reads SAS datasets correctly under haven 2.6.0. haven 2.6.0 moved
  each column’s SAS format from the `format.sas` attribute into an S7
  `haven_meta` object, which arrow does not write to parquet. Every SAS
  registration
  ([`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md),
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md))
  and every cached read
  ([`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md))
  failed the parquet round-trip check, and
  [`dataset_schema()`](https://ehrlinger.github.io/hvtiRutilities/reference/dataset_schema.md)
  and
  [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  recorded no SAS formats. The reader now restores `format.sas` from
  that object and drops it. Under haven 2.6.0 the restored format
  includes its width (`BEST12` where haven 2.5.5 gave `BEST`), so a
  schema sidecar written under 2.6.0 can differ in that column from one
  written under 2.5.5.
- [`dataset_schema()`](https://ehrlinger.github.io/hvtiRutilities/reference/dataset_schema.md)
  and
  [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  also read a SAS format from haven 2.6.0’s `haven_meta` object when
  `format.sas` is absent, so a frame passed straight from
  [`haven::read_sas()`](https://haven.tidyverse.org/reference/read_sas.html)
  reports its formats too.

## hvtiRutilities 1.5.31

- New
  [`study_checkpoint_withdraw()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_withdraw.md)
  stops a checkpoint recorded in the wrong study from being delivered.
  The outbox entry is kept and marked `state: withdrawn` with the reason
  and time, its local tag is deleted, and its snapshot commit is taken
  off the checkpoint repository’s `main`, so it never reaches the
  remote; later commits are replayed with their tags. A checkpoint
  already delivered to git or StudyTracker, or whose commit the remote
  already holds, cannot be withdrawn.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  counts withdrawn entries apart, never as pending.

## hvtiRutilities 1.5.30

- New
  [`study_checkpoint_remote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_remote.md)
  records a study’s checkpoint remote in `_study.yml`, keeping its other
  keys. The institution layer calls it after creating the study’s
  `CORR_STUDIES` repository.

## hvtiRutilities 1.5.29

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  cleanup matches `tp.*`, `binder.summaries.doc` and
  `config.fixtemplates` in any case, so `TP.HAZARD.SAS` or
  `CONFIG.FIXTEMPLATES`, as legacy studies copied through Windows shares
  carry them, is deleted too.

## hvtiRutilities 1.5.28

This release makes `arrow` optional, makes a promoted dataset read its
parquet even with the parquet cache turned off, and widens the
legacy-study cleanup by one file.

- `arrow` moves from Imports to Suggests, so hvtiRutilities installs and
  loads without it. Only the functions that touch parquet data need it:
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md),
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md),
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  on a registered version and
  [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  on a `.parquet` file ask for `arrow` through
  [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md),
  and their help pages now say so. A read of a promoted dataset now asks
  too; it previously fell through to the retired source and failed in
  `haven`.

- A promoted dataset reads its parquet whatever
  `options(hvtiRutilities.disable_parquet_cache)` says. The parquet is
  the dataset of record, not a cache, but with the option set
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  returned the retired source instead, and a source rebuilt since
  promotion gave the wrong rows. The option still turns the cache off
  for every other dataset.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  cleanup now also deletes `config.fixtemplates`, the legacy
  `fixtemplates` step’s config, anywhere in the study. Like `tp.*` files
  and `binder.summaries.doc` it goes by name, so a study-edited copy is
  deleted too.

- The
  [`concept_of()`](https://ehrlinger.github.io/hvtiRutilities/reference/concept_of.md)
  help page links `POOL_AFFIXES` as the vector it is, rather than as
  [`POOL_AFFIXES()`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_conventions.md),
  a function call that does not exist.

## hvtiRutilities 1.5.27

- [`phn_zscore_table()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore_table.md)
  gains a `view` column, Table 2’s “Echocardiographic View or Formula”
  for each structure, and the
  [`phn_zscore()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore.md)
  documentation now says which PHN norms are derived rather than
  measured (valve areas as ellipses from two diameters, bullet-formula
  volumes, mass and the three ratios), so a planimetered area or an
  apical LV area is not scored against them by mistake. It also notes
  the reference population’s exclusion of infants under 37 weeks’
  corrected gestational age (Lopez et al. 2017, Data Supplement Table
  1).

- `rmarkdown` is no longer in `Suggests`. Nothing in the package, its
  tests or its vignettes called it. The Quarto vignette engine still
  reaches `rmarkdown` through the `quarto` package, which imports it.

- `update_manifest(file)` looks for a relative name in the study’s
  datasets folder when it is not found from the working directory, as
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  does, so `update_manifest("x.csv")` works from a job folder
  ([\#316](https://github.com/ehrlinger/hvtiRutilities/issues/316)).

- `update_manifest(file)` records an `.rds` without being given
  `n_rows`. By default it writes `<name>.parquet` and a
  `<name>.schema.csv` sidecar beside it and records the shape and schema
  hash, as
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  does for a source; the new `as_parquet = FALSE` lists the `.rds` as it
  is, with row and column counts but no schema. It refuses an `.rds`
  that does not hold a data frame, and will not overwrite a parquet or
  schema sidecar that another entry records or that no entry records,
  such as a data dictionary that happens to be named
  `<name>.schema.csv`. A conversion that does not read back identically
  (a local-time date-time column, say) stops with nothing written
  ([\#316](https://github.com/ehrlinger/hvtiRutilities/issues/316)).

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md),
  and so
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  and
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md),
  read `.rda` and `.RData` files. The file must hold exactly one data
  frame, which is the dataset; other objects saved with it, such as a
  list of labels, are ignored, and a file with none or several stops
  with their names. `update_manifest(file)` converts one to parquet as
  it does an `.rds`, or lists it as it is with `as_parquet = FALSE`
  ([\#316](https://github.com/ehrlinger/hvtiRutilities/issues/316)).

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)’s
  help says which formats its `file` may be, that registration converts
  each to parquet, and that parquet is preferred to an R data file when
  R writes the file
  ([\#316](https://github.com/ehrlinger/hvtiRutilities/issues/316)).

## hvtiRutilities 1.5.26

- New
  [`phn_zscore()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore.md)
  computes Pediatric Heart Network (PHN) echocardiographic z-scores
  adjusted for body surface area, and the normal value for each child’s
  BSA, for all 34 structures of the PHN Normal Echocardiogram Database
  (Lopez et al., *Circ Cardiovasc Imaging* 2017): the aortic annulus,
  root, sinotubular junction and ascending aorta, the arch, the
  pulmonary annulus and arteries, the mitral and tricuspid diameters and
  areas, the coronary arteries, and the LV dimensions, areas, volumes
  and mass. It takes BSA, or height and weight at the echo. `units` is
  required, so a measurement in mm is never scored against a norm in cm.
  [`phn_zscore_table()`](https://ehrlinger.github.io/hvtiRutilities/reference/phn_zscore_table.md)
  returns the published coefficients (Table 2), and
  [`bsa_haycock()`](https://ehrlinger.github.io/hvtiRutilities/reference/bsa_haycock.md)
  the Haycock BSA the PHN used. Results match the paper’s worked example
  and the ParameterZ PHN calculator on every structure.

## hvtiRutilities 1.5.25

- New
  [`study_verify()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_verify.md)
  and
  [`study_recover()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_recover.md)
  run the qhsprograms `study-setup --verify` and `--recover` commands
  from R on the LRI servers, so a hint that sends a user to verify or
  recover no longer sends them to the shell.
  [`study_verify()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_verify.md)
  loads the Study Tracker credentials into that command’s process only.
  [`study_recover()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_recover.md)
  dry-runs first and writes only with `yes = TRUE` or a yes at an
  interactive prompt.

- [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md),
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  and a checkpoint left unpushed for an unverified identity now point to
  [`study_verify()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_verify.md)
  and
  [`study_recover()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_recover.md)
  instead of the `study-setup` shell command. A user who followed the
  old hint on the LRI servers got only `command not found`.

- `study_verify(replace = TRUE)` replaces a typed identity that differs
  from the Study Tracker record with that record, after printing the
  differences. It passes `--accept-tracker`, so it works in RStudio,
  where the command cannot ask; it needs a qhsprograms `study-setup`
  that has that flag. The default, `replace = FALSE`, changes nothing on
  a mismatch.

## hvtiRutilities 1.5.24

- A seeded call no longer changes the caller’s random number stream.
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  with a seed, its default `seed = 1024` included, and
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  with a seed draw from `set.seed(seed)` as before and then put the
  caller’s `.Random.seed` back as they found it, even on error, or
  remove it if the session had none;
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  restores the caller’s generator kinds as well. The data and the fitted
  results are unchanged. **Compatibility:** code that drew random
  numbers after one of these calls without setting its own seed drew
  from `set.seed(seed)` and now draws from wherever the caller’s stream
  was, so its numbers change; seed that step yourself. A
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  hit no longer calls
  [`set.seed()`](https://rdrr.io/r/base/Random.html), and computed and
  loaded results still leave the stream alike. With `seed = NULL` both
  functions draw from, and advance, the caller’s stream as before.

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  documents its numeric threshold as the code applies it: more than 2
  and fewer than `factor_size` distinct values, so the default of 10
  converts 3 to 9. Character columns are not subject to `factor_size`;
  one that becomes a factor with more than 50 levels (an identifier or
  free text) now warns, naming the column. Its argument errors no longer
  carry the call, and an unknown `skip_vars` name is named.

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  refuses arguments in `...` it cannot honour. They reach
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  only, so a reader option such as `sheet = 2` or `na = "."` was dropped
  without a word when `convert_types = FALSE`, and failed as “unused
  argument” when `TRUE`. Unnamed dots, any dots with
  `convert_types = FALSE`, and a name
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  does not take are now errors. The help documents the column types each
  format returns: a date is `Date` from SAS, `POSIXct` from Excel and
  character from CSV.

- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  reports closure as `UNKNOWN` when git fails, rather than reading the
  failure as an open study.

- [`compare_datasets()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_datasets.md)
  also compares the levels of shared factor columns (new `level_changes`
  element). It reports level counts only (old and new count, how many
  added and removed, or an order change), never the levels themselves,
  since an identifier or free-text column read as a factor has
  patient-level values as its levels; `show_levels = TRUE` adds them.
  Its printed summary says that values were not compared, rather than
  “No differences detected” for two datasets whose values may differ.

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  and the other functions defaulting to the study manifest pass on a
  malformed `_study.yml` instead of quietly checking `manifest.yaml` in
  the working directory. Only a missing `_study.yml` means “not in a
  study”.

- [`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md)
  on a data frame, and so
  [`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)
  on a data frame, warns about names not present in the data instead of
  dropping them silently.

- [`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)
  resolves a root that has neither layout’s folders to the numbered
  spelling new studies use, so `study_dir("estimates")` in a fresh study
  is `90_estimates`, not a bare `estimates`.

- [`cohort_counts()`](https://ehrlinger.github.io/hvtiRutilities/reference/cohort_counts.md)
  and
  [`assert_cohort()`](https://ehrlinger.github.io/hvtiRutilities/reference/assert_cohort.md)
  warn when analysable rows have a zero or negative time, which
  [`followup_check()`](https://ehrlinger.github.io/hvtiRutilities/reference/followup_check.md)
  flags for review. The counts are unchanged.

- [`covariates_to_numeric()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariates_to_numeric.md)
  warns about names in `vars` that are not columns of the data instead
  of skipping them silently.

- [`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
  leaves a factor column as read and names it in a warning, instead of
  stopping with labelled’s “Value labels cannot be applied to factors”.

- Checkpoints: `occurred_at`, `closed_at` and `reopened_at` must be one
  finite `Date`, date-time or `"YYYY-MM-DD"` string; `"01/02/2026"` was
  logged as year 1. A checkpoint of a kind whose live `trigger` is not
  `manual` or `auto` is an error rather than an automatic kind; other
  kinds are unaffected. An empty or non-scalar `checkpoint: remote:` is
  a configuration error rather than “remote unreachable”. An unusable
  `.checkpoint/repo` reports git’s own message and the `safe.directory`
  fix before advising a delete.

- Argument names and order follow the family API rubric. Each rename
  works for one more release with a once-per-session warning of class
  `hvtiRutilities_deprecated` (and `deprecatedWarning`):

  - An argument that names one column ends in `_col`, and one that takes
    one or more columns in `_cols`.
  - `cohort_counts(data, time_col, event_col)` and
    `assert_cohort(data, expected, time_col, event_col)`: `d`, `time`
    and `event` are now `data`, `time_col` and `event_col`, and the time
    column comes before the event column, as in
    [`survival::Surv()`](https://rdrr.io/pkg/survival/man/Surv.html).
    **A call that passes both columns unnamed is now an error**, whether
    or not `data` is named, since the old order and the new read it
    oppositely; name them. One of the two unnamed reads the same either
    way and still works.
  - `followup_check(data, time_cols, event_col, id_col, ...)`:
    `followup` is now `time_cols` and comes before `event_col`, which
    was `event`; `identifier` is now `id_col`. Both columns unnamed is
    an error here too. Errors name each argument as the call wrote it.
  - [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md),
    [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md)
    and
    [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md):
    `weights` is now `weight_col`, in the same position.
  - [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md),
    [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
    and
    [`duplicate_keys()`](https://ehrlinger.github.io/hvtiRutilities/reference/duplicate_keys.md):
    `key` is now `key_cols`;
    [`duplicate_keys()`](https://ehrlinger.github.io/hvtiRutilities/reference/duplicate_keys.md)’s
    `order_by` is now `order_by_cols`.
  - `r_data_types(data, ...)` (was `dataset`) and
    `parity_headline(data)` (was `df`).
  - [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
    and
    [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
    take `root` last. A call whose first argument is unnamed and an
    existing directory is read in the old, root-first order for this
    release, with that argument evaluated once; pass `root =` by name.
  - A renamed argument given under both its old and its new name in one
    call is an error, rather than one silently winning.
  - An abbreviated argument name that used to match one formal may now
    match the old and the new name both, and R stops with “argument
    matches multiple formal arguments”: `weight =` in
    [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md),
    [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md)
    and
    [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md),
    and `id =` in
    [`followup_check()`](https://ehrlinger.github.io/hvtiRutilities/reference/followup_check.md).
    Write the full new name.

- Condition classes carry the package name: a lost checkpoint lock is
  `hvtiRutilities_cp_lock_lost` (still also `hvti_cp_lock_lost` for this
  release), and every deprecation notice is `hvtiRutilities_deprecated`.

- `options(hvti.quiet = TRUE)` silences the informational messages from
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md),
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)’s
  registration summary and the checkpoint functions. Warnings and errors
  are never silenced, and neither is the reminder that checkpoint notes
  must not contain patient information.

- [`capture_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/capture_provenance.md)
  opens its record with the seven fields every hvtiR package’s
  provenance shares: `package`, `version`, `sha`, `method` (the job),
  `seed`, `rng_kind` and `time`. A new `seed` argument records a seeded
  job’s seed, and
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  passes its own; an unseeded job’s `seed` and an unknown `sha` are
  `null` in the published JSON.

- The documentation source is now roxygen markdown
  (`Roxygen: list(markdown = TRUE)`), per the family API rubric. The
  help pages say the same things; cross-references render as `fn()`
  links, and a few places where Rd mode printed markdown literally
  (backticks around file names, `**ambiguous**` in
  [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md))
  now render as intended.

- The arguments that take one or more columns now end in `_cols`, per
  the family API rubric. Each old name works for one more release with a
  once-per-session warning of class `hvtiRutilities_deprecated`, and
  each new name keeps the old one’s position, so positional calls bind
  as before:

  - `vars` is now `var_cols` in
    [`covariate_audit()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariate_audit.md),
    [`covariates_to_numeric()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariates_to_numeric.md),
    [`level_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/level_map.md),
    [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
    and
    [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md).
  - `class` is now `class_cols` in
    [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
    and
    [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md).
  - `tables` is now `table_cols` in
    [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md).
  - `var` is now `var_cols` in
    [`proc_print()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_print.md).
  - `skip_vars` is now `skip_cols` in
    [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md),
    and through it in `read_clinical_data(...)`.
  - `sort_key` is now `sort_key_cols` in
    [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md).
    The field it writes in `manifest.yaml` is still `sort_key`.
  - An old and a new name given together is an error, not one silently
    winning.
  - Two abbreviations that used to match one formal now match the old
    and the new name both, and R stops with “argument matches multiple
    formal arguments”: `var =` in
    [`covariate_audit()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariate_audit.md),
    [`covariates_to_numeric()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariates_to_numeric.md),
    [`level_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/level_map.md),
    [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
    and
    [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md),
    and `table =` in
    [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md).
    Write the full new name.

- New
  [`source_changed()`](https://ehrlinger.github.io/hvtiRutilities/reference/source_changed.md)
  says whether a registered dataset’s source has been rebuilt since it
  was registered, without reading any data, so a report can say a newer
  build is waiting before it reads the data (hvtiRtemplates’ top box).

- [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md),
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  and
  [`source_changed()`](https://ehrlinger.github.io/hvtiRutilities/reference/source_changed.md)
  now settle whether a registered dataset’s source changed by its
  SHA-256 alone. The size-and-modification-time shortcut is gone: it
  called a same-size replacement that kept the recorded modification
  time (a copy or restore that preserves dates) unchanged, so jobs read
  the old version with no notice and
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  would not register the new one. The cost is one hash of the source per
  read of a registered dataset.
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  no longer rewrites the manifest, or asks for a commit, when a source
  was only touched.

- The README and the SAS procedures vignette use the new argument names,
  `class_cols` and `weight_col`, rather than the deprecated `class` and
  `weights`.

- The
  [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md),
  [`write_macro_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_macro_manifest.md)
  and
  [`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)
  examples now run: they looked for a macro library under `inst/extdata`
  that the package does not ship, so they did nothing. Each builds a
  one-macro library in a directory of its own made with
  [`tempfile()`](https://rdrr.io/r/base/tempfile.html). Those examples,
  [`study_declare()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_declare.md)’s
  and the dataset versioning vignette write only under such a directory
  and remove only it, never a fixed name under
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) that may hold your
  own files.

## hvtiRutilities 1.5.23

- The renv-repair tests write their sound lock under the running R
  rather than R 4.6.0, so they pass on R 4.5 (the oldrel check) as well.

- arrow moves from Suggests to Imports, so installing hvtiRutilities
  installs arrow with it. An ordinary registration converts the data to
  a dated parquet file, and studies were installing arrow by hand before
  their first registration or read. A release-aware registration
  (`catalog_dataset` and `release_id`, deprecated) still records the
  catalog’s file as it is, so a CSV stays a CSV. The checks that stop
  with a clear message when arrow cannot be loaded stay in place.

- The
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  help no longer ties re-deriving a registered version’s row count to
  the arrow package, which is now an import. It says the count is
  re-derived when the version records one and its parquet footer can be
  read; otherwise the entry can pass with `row_count_checked` `FALSE`,
  and `strict = TRUE` fails it instead.

- [`study_render_commit()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_commit.md)
  and
  [`study_render_record()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_record.md)
  work on Windows. The path lists, commit messages and records they hand
  to git were written in text mode, so each line ended CRLF there, and
  `git update-index --index-info`, which splits on LF only, stored every
  path with a trailing CR. Every render commit then stopped with
  “changed while it was being committed”. These files are now written
  with LF line endings on every platform.

## hvtiRutilities 1.5.22

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  gains `derived_from`, for an exploration of a registered study that
  has no Study Tracker record of its own. It writes `derived_from`, a
  `provisional_id` and a `workspace_id` to `_study.yml`, and no
  `study_tracker_id`. `study_tracker_id` now defaults to `NULL`, and
  exactly one of the two is required.
- New
  [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md)
  writes an exploration’s Study Tracker ID once the Tracker has
  registered it, and keeps `derived_from` as lineage.
- An exploration’s checkpoints and closures are committed and tagged
  locally and held in the outbox with reason `provisional`.
  [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
  refuses an exploration until it is promoted.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  reports it as `EXPLORATORY`.
- [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md)
  records a `study_promoted` checkpoint, a new unnumbered kind, when the
  study has a checkpoint repository, so the promoted `_study.yml`
  reaches the remote and a second copy of the study reads it as
  promoted. Git and the kind are checked before anything is written.
- Documentation sweep: the README, vignettes and study-lifecycle help
  now match the code.
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  turns a 1/2 code into a factor (only 0/1 becomes logical);
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  returns five columns;
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  defaults to eight statistics;
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  reseeds by default;
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  counts SAS and Excel rows only under
  `options(manifest.allow_heavy_rowcount = TRUE)`;
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  is silent unless `verbose = TRUE`. The help for
  [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md),
  [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md),
  [`study_update_identity()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_update_identity.md)
  and
  [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
  describes an exploration set up with `derived_from`.
- [`study_update_identity()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_update_identity.md)
  on an exploration set up with `derived_from` stops with a message
  naming
  [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md),
  instead of reporting a mismatch against an empty Study Tracker ID.
- `study_checkpoint("study_promoted")` is refused except on a promoted
  study, where it recovers a promotion whose snapshot failed. It
  snapshots whatever trigger or numbering the live vocabulary gives the
  kind, as
  [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md)
  does.

## hvtiRutilities 1.5.21

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  with a template corpus that does not exist warns and sets the study
  up, without cleaning the template copies, instead of stopping before
  any write. The `"cleanup"` attribute records the skip:
  `status = "skipped"` and the `reason`. Pass `template_dir` to clean
  them, or `cleanup = FALSE` to skip this on purpose.
- Files and folders
  [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  cleanup cannot remove now warn instead of stopping, and are listed in
  the `left` field of the `"cleanup"` attribute; `deleted` holds only
  what was removed.
- `study_setup(renv = TRUE)` repairs a study whose `renv.lock` is sound
  but whose `renv/activate.R` or `.Rprofile` line is missing, by running
  [`renv::activate()`](https://rstudio.github.io/renv/reference/activate.html)
  with the same cache and snapshot-type settings as a fresh init, and
  leaving the lock unchanged, instead of stopping. Every package the
  lock records is declared in `DESCRIPTION` first, so the next snapshot
  keeps them, and a lock recorded under another R major.minor still
  needs `r_upgrade = TRUE`. A lock is no longer called sound without an
  R version that parses as at least major.minor, or without a `Packages`
  object whose every record gives its own name as `Package`, a `Version`
  and a `Source`. The `"renv"` attribute is `"repaired"`. A lock beside
  a plain file named `renv` is still refused, not repaired.

## hvtiRutilities 1.5.20

- `tidyverse` is no longer in Suggests. Nothing in the package, its
  tests or its vignettes used it, and installing the suggested packages
  no longer pulls it in.

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  accepts a path into the study’s data folder for `file` (`built` before
  this release), such as `"00_datasets/built.csv"` or an absolute path,
  and records the file name alone. File-name completion inside the
  quotes gives that path, so it can now be used. A file in any other
  folder is still refused, and the message names the data folder
  ([\#272](https://github.com/ehrlinger/hvtiRutilities/issues/272)).

- New
  [`duplicate_keys()`](https://ehrlinger.github.io/hvtiRutilities/reference/duplicate_keys.md)
  lists the rows that repeat a key, such as two operations on the same
  day under `c("ccfid", "dt_surg")`. Given `order_by`, it marks the
  first row of each repeated key to keep, as the SAS jobs do (the first
  operation kept, the second treated as a complication), and stops on a
  tie or a missing value rather than pick one. It never changes the
  data, and leaves key values out of its report unless `show_key = TRUE`
  ([\#271](https://github.com/ehrlinger/hvtiRutilities/issues/271)).

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  and
  [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  name their dataset argument `file =`, which was `built =`
  ([\#275](https://github.com/ehrlinger/hvtiRutilities/issues/275)).
  `built =` still works, with a warning, and will be removed in a later
  release; giving both is an error. A call that gives the file by
  position, `register_data(root, "built.csv")`, is unchanged.

- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  no longer tells a study without `renv.lock` to run
  [`renv::init()`](https://rstudio.github.io/renv/reference/init.html),
  which starts the study’s library over without the family. It names
  [`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html)
  instead, with the study’s title, Study Tracker ID and root filled in
  from `_study.yml`, and says that adopting deletes `tp.*` files. A
  `_study.yml` without a Study Tracker ID is told to add one first.

- [`duplicate_keys()`](https://ehrlinger.github.io/hvtiRutilities/reference/duplicate_keys.md)
  matches keys as
  [`duplicated()`](https://rdrr.io/r/base/duplicated.html) matches them:
  `NA` and `NaN` are different keys, and doubles compare exactly. It had
  merged rows whose key held `NA` in one and `NaN` in the other into one
  repeated key
  ([\#278](https://github.com/ehrlinger/hvtiRutilities/issues/278)
  review).

- [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  and
  [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  refuse `file = NULL` given beside `built =`, as they refuse any
  `file =` beside it, rather than reading the call as `built =` alone
  ([\#278](https://github.com/ehrlinger/hvtiRutilities/issues/278)
  review).

- [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  accepts a path into the study’s data folder for `file`, such as
  `"00_datasets/study_cohort.rds"`, as
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  does since
  [\#272](https://github.com/ehrlinger/hvtiRutilities/issues/272), and
  records the file name alone
  ([\#276](https://github.com/ehrlinger/hvtiRutilities/issues/276)
  review).

## hvtiRutilities 1.5.19

- [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md)
  now records a package that is already installed but absent from
  `renv.lock`. It used to declare the package and stop there, so the
  study looked reproducible and
  [`renv::restore()`](https://rstudio.github.io/renv/reference/restore.html)
  would not bring the package back. An interactive session is asked once
  and snapshots. A batch session, a declined question, a refusal from
  [`guard_snapshot()`](https://ehrlinger.github.io/hvtiRutilities/reference/guard_snapshot.md)
  or a failed snapshot warns instead; none of them stops the caller,
  which already has the package, and only a snapshot that ran can have
  written the lock. A package the lock holds, or a base package, changes
  nothing and is not asked about.

## hvtiRutilities 1.5.18

- New
  [`study_render_commit()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_commit.md)
  commits the study’s allow-listed code snapshot, the one
  [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
  takes, before a render and returns the commit, so each figure can
  print the commit of the code that drew it. The job must be a code file
  in the commit as the bytes on disk, and a file that changes or is
  swapped for a symbolic link while it is captured stops the call before
  anything is committed. Files are committed byte for byte, with no
  line-ending conversion, and keep their executable bit. Commits go to
  `refs/renders/<id>/source` in `.checkpoint/repo/`, which holds only
  source snapshots, so an unchanged study always gets the same commit
  back. `<id>` belongs to this copy of the study at this path on this
  host: a copied or moved study gets a new one and keeps the refs it
  brought. Nothing touches `main`, its tags, `HEAD` or the working tree,
  and nothing is tagged or pushed yet.

- New
  [`study_render_record()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_render_record.md)
  records what a render published: each output’s path and sha256 against
  the commit it prints, in `.hvti-renders/<render_id>.json` on a
  separate append-only ref, `refs/renders/<id>/records`. Records
  accumulate, so a figure copied into a manuscript still traces after
  its job renders again. The commit must be on a render source ref in
  the repository (this copy’s, or one it inherited, so a render that
  straddles a move still records) and hold the job as a code file;
  outputs must be regular files inside the study, hashed stably; and a
  `render_id` already recorded stops the call rather than replacing the
  record.

- [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md),
  [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  and
  [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  stop when `.checkpoint/repo` is not on `main`, before reconciliation
  or the sync with the remote can write, rather than tagging or
  resetting another branch.

## hvtiRutilities 1.5.17

- New
  [`proc_print()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_print.md),
  the targeted print of a build check: SAS `PROC PRINT` with a `WHERE`,
  for several conditions at once. Each condition is written
  `condition ~ "Label"`, the shape of a `bd` job’s `EXCLUDE` rules. It
  returns one row per condition with `n` (rows matching) and `n_missing`
  (rows for which the condition was `NA`), and writes the matching rows,
  limited to `var` and `max_rows`, to
  [`stderr()`](https://rdrr.io/r/base/showConnections.html), as are any
  warnings and messages a condition raises. knitr and Quarto do not
  capture [`stderr()`](https://rdrr.io/r/base/showConnections.html), so
  an interactive session shows the rows and a rendered report carries
  only the counts. A test knits a report and asserts that no row reaches
  it. Answers the targeted-print half of hvtiRdatabuild#71, for the `dt`
  data check template.

- [`proc_print()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_print.md)
  gains `console = TRUE`. `console = FALSE` writes nothing, neither the
  matching rows nor the warnings a condition raises, and returns only
  the counts, so its output can be switched off as the CRAN Cookbook
  asks of console output.

## hvtiRutilities 1.5.16

- `DESCRIPTION` now says what the package does. The `Description` field
  names the main facilities (study layout and paths, data import and
  type conversion, labels, the study data contract with manifests, file
  hashes and provenance, fit caching, the analysis taxonomy, and the
  ‘SAS’ procedure ports and parity checks) and spells out HVTI (Heart,
  Vascular and Thoracic Institute) and CORR (Cardiovascular Outcomes,
  Registries and Research). The `Title` is shortened to “Study and Data
  Utilities for the HVTI CORR Group”, under the 65-character limit in
  Writing R Extensions. This answers the CRAN Cookbook’s DESCRIPTION and
  General Issues chapters.

- [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  and
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  no longer save, restore or remove `.Random.seed` in the global
  environment, which the CRAN Cookbook forbids. Each now calls
  [`set.seed()`](https://rdrr.io/r/base/Random.html) only when it is
  given a seed.

  - `generate_survival_data(seed = NULL)` used to call `set.seed(NULL)`,
    which reseeds from the clock. It now sets no seed and draws from the
    caller’s stream, so
    `set.seed(s); generate_survival_data(seed = NULL)` gives the same
    data as `generate_survival_data(seed = s)`. The default stays
    `seed = 1024`.
  - After a seeded
    [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
    call, the stream is left where the simulation ended rather than put
    back as it was.
  - A seeded
    [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
    calls `set.seed(seed)` before the computation and again after it
    (even when it fails), and once on a cache hit. If the computation
    changes the generator with
    [`RNGkind()`](https://rdrr.io/r/base/Random.html), the caller’s
    kinds are put back before that second call. Computed and loaded
    results therefore leave the stream in the same state, so code after
    the call draws the same numbers whether or not the cache was hit. It
    used
    [`withr::with_seed()`](https://withr.r-lib.org/reference/with_seed.html),
    which restored the caller’s stream. An unseeded
    [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
    is unchanged: it draws from the caller’s stream and warns if the
    computation used random numbers.
  - Code that relied on either function leaving the stream as it found
    it should set its own seed before its next random step. The
    hvtiRtemplates templates already seed every random call where it
    runs.

- Breaking: no exported function writes into the working directory by
  default any more, as the CRAN Cookbook’s code chapter asks.

  - `update_manifest(file)` now defaults to `manifest_path = NULL`,
    which means the manifest at the root of the study that contains the
    working directory, the same file the no-argument form and
    [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
    use. That default applies only to a file in the study’s datasets
    folder, where the study manifest’s entries are resolved; for a file
    anywhere else, and outside a study, it stops and asks for
    `manifest_path` instead of writing `./manifest.yaml`. An entry
    records only the file’s name, so a same-named file elsewhere would
    otherwise replace a registered dataset’s entry. Inside a study it no
    longer leaves a stray `manifest.yaml` in a subfolder, such as a
    job’s folder while Quarto renders it.
  - [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
    with no `root` re-runs setup on the study that contains the working
    directory, as before. Outside a study it now stops and writes
    nothing, instead of creating a study in the working directory. To
    set up the current folder, call
    `study_setup(root = ".", adopt = TRUE, ...)`.
  - The writers that find their study by walking up to its `_study.yml`
    are unchanged, and outside a study they still stop and write
    nothing.
    [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
    and
    [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
    now spell their `root` default as
    [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
    rather than [`getwd()`](https://rdrr.io/r/base/getwd.html), and
    [`add_abbreviation()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_abbreviation.md)
    and
    [`study_update_identity()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_update_identity.md)
    their `start` default; each resolves to the same study as before.
    Their help pages, and those of
    [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md),
    [`study_declare()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_declare.md),
    [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md),
    [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md),
    [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
    and
    [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md),
    now say so.

## hvtiRutilities 1.5.15

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  has an `rhf` row, “Random hazard forest”, in `analyses`: random hazard
  forests on counting-process data with time-varying covariates. It is
  the prefix of the `rhf-fit` and `rhf-explain` templates in
  hvtiRtemplates.

## hvtiRutilities 1.5.14

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  accepts a study’s own `.Rprofile` that activates renv through a built
  path, such as `source(file.path(root, "renv", "activate.R"))`, whether
  written on one line or across several, or through a variable holding
  that path. It had required the literal `source("renv/activate.R")`, so
  `adopt = TRUE` stopped on studies whose path-independent `.Rprofile`
  was written by hand, reporting a partial renv environment with
  `.Rprofile` missing or invalid. The `.Rprofile` is now parsed rather
  than searched line by line, so the check needs an actual
  [`source()`](https://rdrr.io/r/base/source.html) call on `activate.R`:
  a mention in a comment or a string, or a path built and never sourced,
  does not count, and a `.Rprofile` that does not parse is refused. A
  `.Rprofile` that never activates renv, the half-finished
  [`renv::init()`](https://rstudio.github.io/renv/reference/init.html)
  the check guards against, is still refused.

## hvtiRutilities 1.5.13

- [`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
  and
  [`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)
  keep an unquoted `No`, `Yes`, `y`, `n`, `on` or `off` in a label file
  as the text written. YAML 1.1 reads those as `FALSE` and `TRUE`, so
  the declaration `0: No` / `1: Yes` had attached value labels named
  `FALSE` and `TRUE`, and `r_data_types(use_value_labels = TRUE)` made
  those the factor levels. Codes were affected too: `Y: Yes` on a
  character column became the code `"TRUE"`, which matched nothing in
  the data, and an override for a variable named `n` was silently lost.
  Quoting the values, the old workaround, still works and is no longer
  needed.

## hvtiRutilities 1.5.12

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  now moves the registered version it replaces into
  `datasets/_archive/`, with its `.schema.csv` and build record, so only
  the current version sits beside the source. `built_20261021.parquet`,
  `built_20261021_r2.parquet` and their schema files no longer pile up
  in `datasets/`; Quarto skips `_archive/` as it skips every folder
  starting with `_`, the convention `hvtiRtemplates::upgrade_job()` uses
  for a job’s backups. `manifest.yaml` is unchanged: it records bare
  names, and
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  finds each earlier version beside the source or in `_archive/` and
  checks it by SHA-256 as before.
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  does the same, so a `manifest.yaml` restored from version control to
  reproduce an earlier version still reads it after a later registration
  archived it. A version file that is a symlink, or that another
  registered dataset reads as its source (a version’s schema registered
  as a dictionary, say), stays beside the source. A study registered
  before this release needs no migration; its next registration moves
  every earlier version still beside the source. A move that fails,
  because a file of that name is already in `_archive/`, leaves the file
  where it is with a warning, and a new version never takes a name
  already in `_archive/`. Verify an archived study with this release or
  later: an older
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  looks only beside the source and reports the archived versions as
  missing.

- New vignette,
  [`vignette("registered-datasets")`](https://ehrlinger.github.io/hvtiRutilities/articles/registered-datasets.md),
  for analysts who run jobs: what
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  and
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  do, why a registered version is named `<name>_YYYYMMDD.parquet` with
  `_r2`, `_r3` on the same date and why that date is the SAS file’s
  modification date rather than the day it was registered, that a job
  reads the latest registered version of the dataset its `DATASET`
  names, where a rendered report names the version it used, what a job
  says when the SAS file has been rebuilt but not registered (a note,
  not a draft), and where earlier versions go.

- The working-read gate keys on draft or final, not on the job’s folder.
  A draft render of a job in any stage folder may read the working file;
  a final render (`HVTI_TEMPLATE_STRICT` set, as
  `render_job(final = TRUE)` sets it) and a script run with `Rscript`
  read registered data only, in every folder. A final descriptive render
  on an unregistered build now stops and names
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md),
  and an `Rscript` job in the datasets or descriptive folder is now
  refused too.

- New
  [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  names a study’s working dataset in `_study.yml` without registering a
  version, so a new study’s first build can be read by a draft. It also
  writes an empty `manifest.yaml` when the study has none, so
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  has a file to read. Until the dataset is registered, every read of it
  is a working read, allowed in the console and in a draft render.

- `provenance_data(working = TRUE)` records `working = TRUE`; a
  registered read’s record is unchanged.

- [`vignette("registered-datasets")`](https://ehrlinger.github.io/hvtiRutilities/articles/registered-datasets.md)
  now says that the box under a report’s title is written before the job
  reads its data, so on a working read (`HVTI_DATA=working`) it names
  the registered version while the data table’s `Source` row and “About
  this run” name the working file; trust those two.

- [`vignette("registered-datasets")`](https://ehrlinger.github.io/hvtiRutilities/articles/registered-datasets.md)
  follows the newer hvtiRtemplates report wording. The box under the
  title gives a registered version’s date as `dated` and names the
  working file on a working read, and “About this run” has a
  `Version date` row. The vignette explains that an analysis set’s
  `written` date is the day the set was cut, not its data’s date, and
  that older reports, which say `registered`, are told apart by that
  label.

- A draft render that reads a declared dataset never registered no
  longer writes a parquet cache and an unversioned `manifest.yaml`
  entry. That entry broke on the next rebuild, so
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  failed and every draft stopped until someone registered. The render
  now reads the working file, uncached, as a working read, so
  `refresh = TRUE` there stops: there is no cache to refresh. It reads
  the source in full on every render until the dataset is registered. A
  read in the console still uses the old parquet cache, as it did before
  1.5.12, until that scheme is retired.

- [`declare_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/declare_data.md)
  writes the empty `manifest.yaml` even when `_study.yml` already names
  the file, so a study declared before 1.5.12 gets one. Declaring the
  same file again with a `key` records it when none was declared, and
  stops when it differs from the declared key instead of ignoring it.

- [`vignette("registered-datasets")`](https://ehrlinger.github.io/hvtiRutilities/articles/registered-datasets.md)
  describes the working-read gate as it is: draft or final, in any stage
  folder, not the datasets and descriptive folders only.

## hvtiRutilities 1.5.11

- New
  [`guard_snapshot()`](https://ehrlinger.github.io/hvtiRutilities/reference/guard_snapshot.md)
  refuses a
  [`renv::snapshot()`](https://rstudio.github.io/renv/reference/snapshot.html)
  taken from an R whose major.minor differs from the R recorded in the
  study’s `renv.lock`, naming both versions and the R to start. A 4.6.1
  session once snapshotted a 4.5.3 study, rewrote its lock to 4.6.1 and
  dropped `boostmtree` and `ggBoostedTrees`.
  [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md)
  and
  [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  call it before they snapshot, and gain `r_upgrade = FALSE` (last
  argument) for a deliberate move to a new R; even then the guard stops
  while a locked package is not installed.

- New
  [`cache_would_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_would_fit.md)
  answers whether
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  with the same arguments would compute or load, without computing
  anything, so a job can guard memory or cores only when a fit will
  actually run. It takes
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)’s
  arguments exactly and reads the same internal decision, so the two
  cannot disagree. A stale or unkeyed file without `refit = TRUE`
  answers `FALSE`, since
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  stops there before computing.
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)’s
  behaviour and messages are unchanged.

## hvtiRutilities 1.5.10

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  gains `vp`, a VarPro variable screen with coverage, noise and
  stability checks, for the `vp-fit` and `vp-explain` templates in
  hvtiRtemplates.

## hvtiRutilities 1.5.9

- New
  [`study_update_identity()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_update_identity.md)
  records a verified Study Tracker identity in an existing `_study.yml`:
  it writes the record’s fields, sets `identity_source: tracker` and
  `identity_verified: true`, keeps every other key (the data contract
  included), refuses a record for another Study Tracker ID, and returns
  the keys it changed. It is the write step of `study-setup --verify`,
  which reads the Tracker and compares the record with the typed
  identity first.
- [`print()`](https://rdrr.io/r/base/print.html) of a
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  no longer fails with “subscript out of bounds” on a study whose
  identity is `UNVERIFIED` (a manual identity); the row prints as `[~]`.

## hvtiRutilities 1.5.8

- `study_setup(renv = TRUE)` now sets `use.cache` to `FALSE` in the
  study’s `renv/settings.json`, so the shared study library holds real
  copies of its packages and not links into one person’s private renv
  cache, which teammates cannot read and which made their installs fail.

## hvtiRutilities 1.5.7

- [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md)
  no longer records already-installed packages in the study
  `DESCRIPTION` when the user declines installing a missing one, or the
  install fails: a refusal leaves the study as it was.

## hvtiRutilities 1.5.6

- The
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  help page now says what `role` and `dataset` mean and how they go
  together: `role` takes one value, `"study"` for the study’s single
  main dataset (the default) or `"named"` for another dataset under the
  name given in `dataset`. It also gains a “Where a subset goes” section
  comparing a job `WHERE`, an analysis set and a registered subset, and
  an example that registers a named ancillary dataset and reads it back.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  now cleans up template copies whenever it adopts a study (`cleanup`
  defaults to `adopt`, including an adoption accepted at the prompt) and
  sets up renv by default (`renv = TRUE`). Adopting a study where the
  template corpus is absent now stops unless `template_dir` is given or
  `cleanup = FALSE`.

- renv environments are created in explicit mode: `renv.lock` is built
  from the study’s `DESCRIPTION`, never by scanning its code, so stale
  template copies cannot add packages to it. `.renvignore` also covers
  `tp.*` and `old_RF_templates*/` for studies set up before.

- New
  [`study_declare()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_declare.md)
  records the packages a study needs in its `DESCRIPTION`, and keeps
  every other field and the existing entries as written.

- `study_setup(renv = TRUE)` now stops before writing anything when renv
  is not installed or the root has a package `DESCRIPTION`;
  `renv = FALSE` is the way out.

- New
  [`study_need()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_need.md)
  installs a missing package such as arrow into the study’s library and
  records it, instead of stopping with an
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  line. Outside a renv study it names
  [`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html).

## hvtiRutilities 1.5.5

- The README’s Installation section now leads with
  [`hvtiR::install()`](https://ehrlinger.github.io/hvtiR/reference/install.html),
  which installs the whole HVTI R family in one call, and then gives
  `pak::pak("ehrlinger/hvtiRutilities")` for this package alone.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  has a help-page example: it sets up a throwaway study under
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html), adopts it again,
  and runs `cleanup = TRUE` against a throwaway template corpus, then
  removes both.

- Help-page examples for
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md),
  the provenance functions
  ([`provenance_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_data.md),
  [`provenance_artifact()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_artifact.md),
  [`capture_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/capture_provenance.md),
  [`publish_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/publish_provenance.md),
  [`record_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/record_provenance.md)),
  [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
  and the pool conventions (`POOL_AFFIXES` and friends). Each runs on a
  throwaway study under
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) and removes it;
  the ones that register data run only when arrow is installed.

- Seven help pages lose their `\dontrun{}` examples for ones that run:
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  and
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  register and check a CSV under
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html),
  [`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md)
  writes its CSV to a temporary file, the deprecated
  [`check_data_updates()`](https://ehrlinger.github.io/hvtiRutilities/reference/check_data_updates.md),
  [`review_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_data_update.md)
  and
  [`adopt_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/adopt_data_update.md)
  show their deprecation on a throwaway study, and
  [`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
  runs only in an interactive session.

## hvtiRutilities 1.5.4

- Recording provenance no longer aborts when a loaded package has left
  the library path, as it can while another process reinstalls packages.
  [`packageDescription()`](https://rdrr.io/r/utils/packageDescription.html)
  returns `NA` for such a package rather than failing, and the package
  entry then failed on `$`, so
  [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  discarded its computed result. The entry now records `NA` for the
  package’s source and version and no commit.

## hvtiRutilities 1.5.3

- A `_study.yml` that is not valid YAML now stops with a message that
  names the function, the file, the line and the usual cause, instead of
  the YAML parser’s bare “Scanner error” from `yaml.load`. A hand-edited
  value holding `": "`, such as a long study title, reads as a nested
  mapping unless it is quoted; the message says so
  ([\#213](https://github.com/ehrlinger/hvtiRutilities/issues/213)).

- Registered versions record how their data were produced.
  `manifest.yaml` gains a `provenance:` map, keyed by parquet name:
  `origin: bd` with a pointer to the build record when a build left a
  `<stem>.build.yml` describing exactly the file registered, and
  `origin: legacy` otherwise.
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  checks each build record.

- `read_built(working = TRUE)`, or `HVTI_DATA=working`, reads the
  working dataset before it is registered. Any read that is not of a
  dated version is a working read: it is allowed in the interactive
  console and in datasets and descriptive jobs, and signals
  `hvtiRutilities_working_read`. A dataset pinned to a catalog release
  is exempt until the release path is removed. **A study still on a
  legacy registration stops in every other job until
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  converts it.**

- New
  [`review_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_built.md)
  compares a rebuilt dataset with its registered version before
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  registers it.

- The catalog release path is deprecated:
  [`check_data_updates()`](https://ehrlinger.github.io/hvtiRutilities/reference/check_data_updates.md),
  [`review_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_data_update.md),
  [`adopt_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/adopt_data_update.md),
  `register_data(catalog_dataset =, release_id =)` and
  `read_built(allow_withdrawn =)` warn, and
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  warns once on a `release:` contract. They will be removed in a later
  release.

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  in a study registers a dataset that `_study.yml` names but
  `manifest.yaml` does not list (or a study with no `manifest.yaml`) as
  its first dated version, so a hand-written `built:` no longer leaves
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  and
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  refusing each other.

- The working-read gate stops any job outside the datasets and
  descriptive folders: a job in any other stage folder, a job at the
  study root, a script outside the study, and a non-interactive session
  with no job file, such as `Rscript -e`, targets or callr. `HVTI_DATA`
  must be unset or `"working"`; any other value stops every
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  and
  [`provenance_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_data.md).
  A dataset with no dated version stops those jobs and the message names
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md),
  the only way out once `_study.yml` names the dataset. A job directly
  in the study root is named as outside any stage folder.

- `provenance_data(working = )` is new. It records the working source
  file, as `read_built(working = TRUE)` reads it, and is validated the
  same way.

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  registers a version with its build record. It renames
  `<stem>.build.yml` beside the version, and stops on a malformed record
  with `schema: 1` or one that says `derived_after_overlay: false`, or
  whose `job` is an absolute path or climbs out of the study. A record
  without `schema: 1`, such as the one hvtiRtemplates’ `bd.qmd` writes,
  is left where it is and the version is recorded as legacy, so removing
  a retired `release:` block does not stop
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md).

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  migrates a promoted entry (`role: primary`, no `parquet:`) whose
  source was retired, by renaming its parquet to a dated version, and
  returns a new action, `"missing"`, for a dataset whose source and
  registered version are both gone. A promoted entry whose source is
  still on disk is compared through `source_sha256`: an unchanged source
  registers the promoted parquet itself, and a rebuilt one keeps it as
  the earlier version. Neither is reported as overwritten, and a
  combined dataset is no longer recorded as rebuilt when only its format
  changed.

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  prints its reminder to commit `manifest.yaml` after a rewrite that
  only re-recorded a source stamp, and its documentation says that a key
  violation on one dataset stops the whole run and leaves every dataset
  as it was.

- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  adds a `dated_version:<dataset>` row, `PENDING`, for each dataset with
  no dated version, so a study no longer reads as all `OK` while every
  analysis job stops.

- The message that says a source changed since registration names
  [`review_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_built.md),
  which compares the rebuild with the registered version, before
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md).

## hvtiRutilities 1.5.2

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  no longer needs `root`. When it is omitted, the study that encloses
  the working directory is used, as
  [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
  finds it, or the working directory itself when no `_study.yml` lies
  above it; an empty working directory is set up as a new study. Run
  from a subfolder of an existing study, it therefore works on that
  study rather than creating one nested inside it. When the root already
  holds a `_study.yml` for the same Study Tracker ID, an interactive
  session is asked whether to adopt it instead of stopping with “use
  adopt = TRUE”; a batch session still stops, and a folder with other
  files but no `_study.yml` still needs `adopt = TRUE`.

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  names the `lg` prefix “Logit calibration”, not “Logit trends”. The
  description, “variable transformation and linearity checks”, is
  unchanged: a survey of 847 SAS `lg` jobs found 97% calibrate a
  covariate against an event to choose its scale, and only a dozen model
  a calendar-year trend.

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  describes `nd` as a non-linear mixed model of a repeated measure over
  temporal phases, and `np` as the figures of an `nd` fit (average
  curve, bootstrap bands, observed means). The old text, “distribution
  estimates stratified by group” and “non-linear distribution figures”,
  matched none of the 243 `nd` and 234 `np` studies a survey of the
  corpus read.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  gains `cleanup`, `renv` and `template_dir`, so one call,
  `study_setup(..., adopt = TRUE, cleanup = TRUE, renv = TRUE)`, leaves
  a legacy study ready to work in. `cleanup = TRUE` deletes the template
  copies a study was given when it was created: every `tp.*` file, every
  `binder.summaries.doc`, and every other file whose name and exact
  content match the template corpus at `template_dir` (default
  `/programs/development/template`). A study’s own file that shares a
  name with a corpus file but differs from it is kept, as are
  `.renvignore` and `.gitignore`, and folders the deletions leave empty
  are removed. Folders named `.git`, `.checkpoint` or `renv` are never
  entered, symbolic links are never followed or deleted, and a root that
  overlaps `template_dir` is refused. No backup is made; the corpus is
  the backup. `renv = TRUE` then initializes and snapshots the study’s
  renv environment in a separate R process, loading the study’s project
  explicitly; a complete, valid environment is kept and one interrupted
  after initialization is resumed. Both default to `FALSE`, so existing
  calls behave as before.

## hvtiRutilities 1.5.1

### Breaking changes

- A `manifest.yaml` that records a registered dated version now starts
  its `datasets:` list with a line that makes hvtiRutilities 1.4.x, and
  1.5.0, stop with an error instead of reading it. 1.4.x read such an
  entry as a promoted dataset, reconverted the rebuilt source and
  overwrote the entry, so a study pinned to 1.4.x was served
  unregistered data and 1.5 then reported the intact registered version
  as edited. A manifest written by 1.5.0 is read as it is and gains the
  line the next time
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  runs. Code that reads `manifest.yaml` directly must skip the line: it
  is a character string, not an entry.

### New features

- **Datasets have a kind and a key.**
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  gains `kind` (`"built"`, `"subset"`, `"ancillary"` or `"combined"`),
  `key` (the columns that make each row unique, checked at registration
  and again when
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  registers a rebuilt source) and `parents` (for a combined dataset).
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  validates all three and rejects a cycle among parents. A combined
  dataset records the versions of the datasets it was built from, when
  it is registered. When one of them is updated,
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  still reads it and signals `hvtiRutilities_parent_changed`, whose
  message gives the commands to update it, and
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  and
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  list it as out of date. A combined dataset with no recorded parent
  versions is reported as out of date until it is rebuilt and
  re-registered.
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  updates every parent before the combined datasets built from it. If
  the out-of-date check in
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  cannot run, the `out_of_date:<dataset>` row is `FAIL` with the error.

- `"built"` is now a second name for the study dataset. Every function
  that takes a `dataset` accepts it, and everything recorded (manifests,
  provenance, status) still says `"study"`, so records made under either
  name compare equal. `"built"` is reserved: a named dataset may not use
  it, and a study that already registered an additional dataset called
  `built` is asked to rename it.

- [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  and
  [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  read hvtiRtemplates’ template-first job names,
  `<prefix>[.<qualifier>].<subject>.<type>.qmd` and their `.runner.R`,
  as scaffolded jobs. Before, the SAS-legacy parser claimed any dotted
  name and counted them as SAS-era jobs. Existing dotted job names of
  this shape are now read as scaffolded, and no longer carry legacy
  qualifiers.

### Bug fixes

- Registered versions are checked and protected more strictly. These fix
  problems found in review of the dated-parquet registration that
  shipped in 1.5.0.

  - [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
    re-derives each registered version’s row count from its parquet
    footer and fails a mismatch. Under `strict = TRUE` it fails a
    version whose count could not be re-derived, as it already did for
    other files. A malformed `history:` entry, or a version with no
    recorded schema checksum under `strict = TRUE`, now fails rather
    than being skipped.
  - A dated version name can no longer be another dataset’s read cache.
    [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
    and
    [`adopt_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/adopt_data_update.md)
    refuse a dataset whose cache name would be a registered version, and
    the read cache never writes over one. Before, a dataset named like
    `cohort_20260915.csv` could overwrite the registered version of
    `cohort.csv`, and migrating it could delete that version.
  - [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
    and
    [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
    give the pending source and each earlier version its own label,
    e.g. `built.csv (source)` and `built.csv (built_20260915.parquet)`.
    A checkpoint taken while a rebuilt source was pending wrote
    duplicate keys to `CHECKPOINT.yml`, which could not then be read.
  - A study registered before dated versions is dated, when migrated, as
    a fresh registration would be: by `extract_date` when given,
    otherwise by the source’s local modification date.
  - The source is hashed between the two stability checks, so a rebuild
    that lands while a version is being written is seen on the next
    update rather than recorded as already registered.
  - [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
    counts datasets rather than version files, and reports a dataset
    whose source is gone as present when its registered version is
    there, since that is what
    [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
    serves.
    [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
    on a study with no `manifest.yaml` names
    [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md).

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  with no file reported “found none” for any error reading `_study.yml`,
  so a study that exists but needs fixing was told it had no study. It
  now says that only when no `_study.yml` is found, and passes any other
  error on unchanged.

- `register_data(catalog_dataset = , release_id = )` refuses a dataset
  registered as dated versions, as `update_manifest(file)` already did.
  It replaced the entry with a flat one, dropping every registered
  version from the manifest and leaving their parquets unchecked.

- A combined dataset registered on a parent that predates dated versions
  no longer reads as out of date once
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  converts that parent without a change to its data. The parent’s
  checksum, recorded at registration, is recognised as the version it
  was converted to.

- `register_data(parents = )` and `_study.yml` accept `"built"` for the
  study dataset, as every other argument naming a dataset does, and
  record it as `"study"`. A parent that is not a registered dataset is
  now named in the error, which names
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  rather than
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  and comes before the dataset is converted to parquet.

- `update_manifest(file)` refuses a file that is another entry’s
  registered version, current or earlier, or its schema sidecar.
  Recording it replaced nothing on disk but hid that its caller had just
  written over registered data; every job then failed the checksum with
  no hint of why.

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  re-records the size and modification time of a registered dataset’s
  source that was rewritten with the same contents. Until then every
  read,
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  and
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  hashed the source again to find it unchanged. On a file system that
  records whole seconds only, such as a network share, a hash is still
  needed on each read, as it is for the read cache.

### Internal

- The `registered_versions` tests no longer print
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)’s
  closing reminder to commit `manifest.yaml`; it reached the test output
  five times. `expect_message()` captures only the first matching
  message, so in the five tests where a run registers or migrates a
  dataset the reminder that follows the detail line escaped. Those calls
  are now wrapped in
  [`suppressMessages()`](https://rdrr.io/r/base/message.html), and each
  still asserts its detail message.

## hvtiRutilities 1.5.0

### Breaking changes

- **Registering a dataset converts it to a dated parquet, and
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  with no arguments registers a rebuilt one.**
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  now writes `<name>_YYYYMMDD.parquet` and its column record beside the
  source, and jobs read that parquet. The source file (`built.sas7bdat`)
  may be rebuilt freely:
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  keeps reading the registered version and signals
  `hvtiRutilities_source_changed`, and
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  reports the dataset as `PENDING` rather than failing. Run
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  from anywhere in the study to register the rebuild as a new version;
  earlier versions are kept and still verified. A study registered
  before this release is converted on its first
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md);
  if its source was already overwritten, the previous version is
  recovered from the read cache where it still matches.
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  now defaults to the study’s manifest when run inside a study, and a
  checksum mismatch names
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md).
  Registration and update need the arrow package.
  [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  reads `.parquet` files, so a parquet source registers like any other
  format.
  [`provenance_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_data.md)
  records the dated parquet as the file a job read, so a report names
  its own data version.

### New features

- [`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  gains `packages =`, a character vector of package names whose versions
  join the cache key. The key records only the package that owns each
  function called in `code`, so a wrapper is keyed on itself:
  `gg_partial_rfsrc(forest, ...)` recorded ggRandomForests and not
  randomForestSRC, which computes the result. After a randomForestSRC
  upgrade that cache stayed valid, and `refit = TRUE` kept it, because
  `refit` only recomputes a cache that is stale. With
  `packages = "randomForestSRC"` the upgrade makes the cache stale.
  Without `packages` the key is unchanged, so existing caches stay
  valid; adding it to a call makes that cache stale once.

### Documentation

- Articles on the pkgdown site put the table of contents on the left and
  use the full width of the window, through `pkgdown/extra.css`. The
  installed vignettes are unchanged: the Quarto vignette engine renders
  them in its own minimal format, which has no sidebar layout.

- `DESCRIPTION` now declares the Quarto command line tool in
  `SystemRequirements`. The vignettes have always needed it to build;
  the field makes that visible to installers and to `R CMD check`.

## hvtiRutilities 1.4.5

### Breaking changes

- Now requires R 4.4.0 or newer, up from 4.1.0, to match the rest of the
  HVTI family.
  [`hvtiR::install()`](https://ehrlinger.github.io/hvtiR/reference/install.html)
  installs the members together, and several already required 4.4.0, so
  on an older R the install failed whatever this package declared.

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  now defaults to
  `c("n", "mean", "std", "min", "p15", "median", "p85", "max")` rather
  than SAS’s own five. The group reports the 15th and 85th percentiles
  alongside the median in its descriptive summaries, not the quartiles,
  so the default says what a report shows. It departs from SAS
  `PROC MEANS`, which prints no percentiles unless asked: a parity
  comparison must request the same statistics on both sides, either by
  adding `P15 MEDIAN P85` to the SAS statement or by passing the SAS
  job’s list to `stats`. A call that relied on the old default and
  compares column for column needs
  `stats = c("n", "mean", "std", "min", "max")`.

- [`followup_check()`](https://ehrlinger.github.io/hvtiRutilities/reference/followup_check.md)’s
  `means` tables report `p15` and `p85` in place of `p25` and `p75`, for
  the same reason. A new `stats` argument chooses the statistics,
  defaulting to
  `c("n", "nmiss", "mean", "std", "min", "p15", "median", "p85", "max")`,
  and is validated exactly as
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  validates its own. Code reading `$means$full$p25` or `$p75` now gets
  `NULL`; pass `stats` with `"p25"` and `"p75"` to keep them.

## hvtiRutilities 1.4.4

### New features

- Captured provenance now records which build of each package produced a
  result, not only its version. A package installed from a git remote
  gains a `sha` field holding the commit it was built from
  (`RemoteSha`); CRAN and base packages are recorded as before. A
  version number alone can cover more than one build: TemporalHazard
  changed what `se.fit` means on its survival path inside version
  1.2.11, so two jobs recording “TemporalHazard 1.2.11” could hold
  different quantities with nothing to tell them apart.
  [`publish_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/publish_provenance.md)
  accepts entries with or without `sha`, so sidecars written before this
  change still validate, and rejects a `sha` that is not a hexadecimal
  commit.

### Bug fixes

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md),
  and so
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md),
  now reads the job names `hvtiRtemplates::add_job()` writes,
  `<subject>-<type>-<prefix>[-<qualifier>].qmd`, as
  `naming = "scaffolded"` with the qualifier carried. They came back
  with `prefix = NA` before, so the census undercounted every scaffolded
  job and would in time have reported a well-used prefix as unused. The
  `-runner.R` that `add_job()` writes beside some reports shares its
  report’s stem and counts as a file of that job, not a second job
  ([\#170](https://github.com/ehrlinger/hvtiRutilities/issues/170)).

- A checkpoint delivery stuck on “is not on main” now repairs itself
  ([\#152](https://github.com/ehrlinger/hvtiRutilities/issues/152)). If
  a session died after replaying unpushed snapshots onto the remote’s
  `main` but before writing the log, the entry kept naming the
  pre-replay commit, stayed pending on every retry, and held back every
  later entry until `.checkpoint/log.yml` was edited by hand. Delivery
  now finds the replayed commit, records the old commit as
  `replayed_from`, and delivers as normal. It looks in three places:
  another log entry already mapping the same old commit, the one commit
  on `main` carrying the entry’s id, or the one carrying the id in the
  old commit’s own message. The last covers a reopening, which tags an
  existing commit. When none finds exactly one commit, the entry stays
  pending with the manual-repair warning, as before. A hand repair
  should set `replayed_from` as well as `git_commit`, so later entries
  can heal from it.

- Two sessions can no longer both take over the same stale checkpoint
  lock. A lock more than 6 hours old was taken over by deleting and
  recreating `.checkpoint/lock`, so two sessions judging it stale at the
  same moment could both recreate it and both believe they held it,
  letting their outbox writes interleave. The takeover now renames the
  stale lock aside, which only one session can do; the other stops with
  the usual “retry when it has finished” error. A session that finds it
  renamed a lock another session had just taken puts it back and stops
  with the same error. The refresh a long call makes between phases had
  the same race and could write its old holder back over a session that
  had just taken over. The holder now refreshes a lease file named for
  its own token, in one step, and a session whose lock was taken over
  stops with an error saying so instead of carrying on. A lock whose
  setup or put-back fails part way no longer strands an empty
  `.checkpoint/lock` that refused every session for six hours
  ([\#154](https://github.com/ehrlinger/hvtiRutilities/issues/154)).

- [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md),
  [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  and
  [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
  now see a closure made from another copy of the study
  ([\#153](https://github.com/ehrlinger/hvtiRutilities/issues/153)).
  Before deciding whether the study is closed, each one syncs with the
  remote: it delivers pending entries, or fetches and fast-forwards when
  nothing is pending. Closure state is the latest `closed-*` or
  `reopened-*` event on `main`, counting local and remote tags once per
  commit, rather than a count of local tags. The count read a study as
  closed after it was reopened once two copies had each closed it. When
  the remote cannot be reached, a message says that closure state is
  from this copy’s last fetch and may be out of date, in either
  direction. When a closure or reopening tag in this copy is not on its
  `main`, which an interrupted delivery can leave behind, the state is
  unknown:
  [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  and
  [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  stop and point to
  [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md),
  and
  [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
  warns and records.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  never syncs. Its closure row says “as of the last fetch” when a remote
  is configured, and shows `UNKNOWN` in that case.

### Internal

- The test suite runs with no warnings; it reported seven. Five came
  from `verify_manifest(stop_on_error = FALSE)`, which reports failures
  as a warning by design; those tests now assert it with
  `expect_warning()`. The other two were the once-per-session
  `convert_types` and `use_value_labels` deprecation notices, which
  fired in whichever test first omitted the argument. A setup file now
  marks both as spent; the dedicated tests that assert each notice still
  reset the flag and see it.

## hvtiRutilities 1.4.3

### New features

- The group default abbreviation list (`inst/extdata/abbreviations.yml`)
  now holds a starter list of 39 entries, drawn from a census of the
  labels in 705 studies’ built datasets. It is the group level of
  [`study_abbreviations()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_abbreviations.md):
  a job that passes that function’s result to
  `label_map(abbreviations = )`, as the hvtiRtemplates EDA templates do,
  uses it on its next render.
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  itself still applies no list unless given one. A study overrides or
  drops an entry in `_study.yml`. The entries:

  - chambers and vessels: `LV`, `RV`, `LA`, `PA`, `RCA`, `IMA`;
  - valves: `AV`, `MV`, `TV`, `PV`, and `R` for replacement and `r` for
    repair (`AVR`, `AVr`, `MVR`, `MVr`, `TVR`, `TVr`, `PVr`). `PVR` is
    left out: in cardiology it usually means pulmonary vascular
    resistance;
  - procedures and support: `CABG`, `PCI`, `CPB`, `IABP`, `CEA`;
  - conditions: `CAD`, `CHD`, `HOCM`, `AF`, `CVA`, `TIA`, `COPD`,
    `DSWI`, `NYHA`;
  - echocardiography: `EF`, `LVIDd`, `LVIDs`, `RWT`;
  - blood products and course: `FFP`, `RBC`, `LOS`, `Preop`.

  Five entries also list a second spelling: “Coronary artery bypass
  grafting”, “Cerebrovascular accident”, “Red blood cells”, and “Left
  ventricular internal diameter” in diastole and systole.

- An abbreviation list entry may name several spellings of one term,
  separated by `|`: `Red blood cell | Red blood cells: RBC`. The
  spellings share the abbreviation, and a key prints the first.
  [`study_abbreviations()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_abbreviations.md)
  returns one element per spelling, with an `expansion` attribute naming
  the term, which
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  uses for its key.

- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  records which abbreviations each variable’s label shows, as an
  `abbreviations_by_key` attribute (`key`, `abbreviation`, `expansion`),
  so a key printed under one section of a report lists only what that
  section’s labels use. A text search of the labels could not tell a
  label that says “SP” in its own words from one the list shortened.

### Bug fixes

- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  reads overlapping phrases left to right. Phrases were applied longest
  first, so in “Right coronary artery bypass graft” the longer “Coronary
  artery bypass graft” won the overlap and the label read “Right CABG”.
  The leftmost phrase now wins, and the longest one where two start
  together: “RCA bypass graft”.
- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  no longer abbreviates a shared heading to initials that the
  abbreviation list already gives another phrase. “Aortic valve
  reoperation” became “AVR”, the list’s aortic valve replacement, so one
  key listed `AVR` twice with two meanings. Such a heading now falls
  through to the later steps, and the supplied list keeps its meaning.

### Changes

- [`study_abbreviations()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_abbreviations.md)
  still refuses two entries whose abbreviations differ only in case,
  with one exception: the house style’s `R` for replacement and `r` for
  repair, so `AVR` and `AVr` coexist while `Pv` beside `PV` is refused.
- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  writes a word-like abbreviation such as `Preop` in the case of the
  text it replaces: “Days from preoperative echocardiogram” becomes
  “Days from preop echocardiogram”, not “Days from Preop”. Initialisms
  (`LV`, `AVr`, `LVIDd`) keep the list’s spelling.

## hvtiRutilities 1.4.2

### New features

- [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  keeps labels that differ distinct. Cutting each label to `label_max`
  on its own could make two labels identical once their distinguishing
  ends were cut off; a figure of `Surgical procedure: ...` panels became
  unreadable, and nothing warned. Within one map, labels that differ in
  `label_full` now always differ in `label`. A heading shared by labels
  over the cap is abbreviated in all of them (`Surgical procedure`
  becomes `SP`); cut labels that still collide keep both ends
  (`Ascending aorta ... plus arch`); and a label that collides whatever
  is done is shown whole, flagged in a new `over_cap` column. A new
  `abbreviations` argument supplies a study’s own abbreviations, and the
  abbreviations the labels show come back as an `abbreviations`
  attribute, a key to print under the figure.
  [`add_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_labels.md)
  and
  [`apply_label_overrides()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_label_overrides.md)
  rebuild the whole map, so an added label keeps the guarantee. Design:
  `dev/specs/2026-09-02-label-length-and-fallback-design.md` section
  4.2.

- [`study_abbreviations()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_abbreviations.md)
  merges the three abbreviation lists a job’s labels draw on: a job’s
  own entries (`extra`), the study’s `abbreviations:` mapping in
  `_study.yml`, and a group default shipped in
  `inst/extdata/abbreviations.yml`. A higher level replaces a lower
  level’s entry for the same phrase, ignoring case, and `null` removes
  one. The result carries a `source` attribute naming each entry’s
  level, for a job’s provenance. Two phrases sharing an abbreviation are
  an error naming both and their levels, and every bad entry is reported
  in one error.
  [`add_abbreviation()`](https://ehrlinger.github.io/hvtiRutilities/reference/add_abbreviation.md)
  writes one entry to a study’s list, after checking it against the
  merged list; like
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md),
  it rewrites `_study.yml` whole, so comments there are not kept.
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  now validates the `abbreviations:` block. The group default ships
  empty: its starter list comes from a census of labels across studies.
  Design: `dev/specs/2026-09-25-study-abbreviations-design.md`.

## hvtiRutilities 1.4.1

### New features

- [`followup_check()`](https://ehrlinger.github.io/hvtiRutilities/reference/followup_check.md)
  checks an event indicator and its follow-up intervals before a
  time-related analysis: cohort, event, censored and missing-event
  counts; the missing, negative and zero intervals; a
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  table for each subset; and the suspicious rows, with identifiers only
  on request. Every missing column is named in one error. It is the
  `dc-gfup` template’s checks as a function, so that job and the EDA
  report compute them once.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  gains `identity_source = c("tracker", "manual")`. A new `_study.yml`
  records `identity_source` and `identity_verified`, which is `false`
  for an identity typed by hand while Study Tracker was unavailable.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  reports such an identity as `"UNVERIFIED"` on the `_study.yml` row, so
  [`study_checklist()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checklist.md)
  leaves its box unticked. A manifest written before these fields
  existed is a Tracker identity and is still reported `"OK"`.
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  rejects any other value of either field.

- [`study_checkpoint()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint.md)
  commits an allow-listed snapshot of a study (its code, identity and
  reproducibility files) to a private repository in `.checkpoint/repo/`,
  tags it with a StudyTracker checkpoint kind such as
  `manuscript_submitted-1`, records it in the outbox
  `.checkpoint/log.yml`, and pushes it when `_study.yml` names a
  `checkpoint: remote:`. Known data formats, credentials and symbolic
  links are never committed, even through `include:` patterns, and
  neither is anything under `00_datasets/` or `90_estimates/`. Files in
  `50_documents/` other than `.qmd` and `.bib` sources are not committed
  either: `CHECKPOINT.yml` records each one’s size and checksum, so a
  tag still names the exact document that was submitted. A checkpoint is
  committed locally first, so an unreachable remote never loses one;
  [`study_checkpoint_push()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checkpoint_push.md)
  retries. A study whose identity is unverified is committed but not
  pushed. Two sessions cannot interleave on one study: each writing call
  takes `.checkpoint/lock` and refreshes it between phases, and a lock
  left by a crashed session is taken over after six hours.

- [`study_close()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  closes a study as published, not published, superseded or abandoned,
  with a final snapshot tagged `closed-<outcome>-<n>`;
  [`study_reopen()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_close.md)
  reopens it.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  reports checkpoints, pending deliveries and closure.

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md),
  and so
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md),
  skip any path with a `.git` or `.checkpoint` component, so a
  checkpointed study’s `.checkpoint/repo` mirror is no longer counted as
  a second study.

### Internal

- The `print.study_status()` visibility test now captures its printed
  report, so the `study_status` test log no longer carries a stray
  status block.
- A `.cache_heads()` test quoted `pkg::fn(x)` as a fixture.
  `R CMD check` read `pkg` as an undeclared test dependency and fetched
  the CRAN and Bioconductor indexes to look it up, so a Bioconductor
  outage failed the check with a WARNING. The fixture now uses
  `digest::digest(x)`, a declared import, and the check no longer
  reaches the network.

## hvtiRutilities 1.4.0

### Breaking changes

- Registration is endpoint-neutral. Jobs supply cohort definitions
  explicitly, and status, provenance, and release adoption no longer
  require a study-wide cohort.
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  now identifies the malformed `population` field and its named dataset
  directly.

- Provenance capture now requires explicit data records.
  [`provenance_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_data.md)
  and
  [`provenance_artifact()`](https://ehrlinger.github.io/hvtiRutilities/reference/provenance_artifact.md)
  freeze the files a job actually reads;
  [`capture_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/capture_provenance.md)
  freezes those records and the executing R session; and
  [`publish_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/publish_provenance.md)
  binds that payload to an existing completed output through an atomic
  sidecar replacement.
  [`record_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/record_provenance.md)
  remains an existing-output convenience, but no longer accepts
  `dataset=` or infers the currently registered data. Promoted
  `role: primary` datasets snapshot their authoritative Parquet file,
  publication deeply validates transported capture payloads, and failed
  or interrupted cache replacement attempts to restore the prior cache
  and sidecar as one pair, warning with the path of any backup that
  cannot be restored.

### Bug fixes

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  no longer corrupts a 2-distinct-value numeric column coded something
  other than 0/1 – a SAS-style 1/2 sex code, say – into a single logical
  value. [`as.logical()`](https://rdrr.io/r/base/logical.html) maps
  every nonzero code to `TRUE`, so both categories silently became
  `TRUE` and one was lost outright, with no error or warning. Only a
  column whose two values are actually 0 and 1 converts to logical (or a
  2-level factor when `binary_factor = TRUE`); any other
  2-distinct-value coding now becomes a factor unconditionally,
  preserving both categories. The 0/1 check is exact, not
  [`all.equal()`](https://rdrr.io/r/base/all.equal.html)-with-tolerance,
  which read a value merely close to 0 (`1e-9`, say) as 0 and would
  still have collapsed two distinct categories.

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  no longer turns `NaN` into a nonmissing `"NaN"` factor level.
  [`is.na()`](https://rdrr.io/r/base/NA.html) already treats `NaN` as
  missing, but [`factor()`](https://rdrr.io/r/base/factor.html)’s own
  `exclude` matching does not recognise it as equal to `NA`, so a raw
  `NaN` survived as its own category instead of being dropped like the
  `NA` next to it.

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  no longer merges two distinct numeric values into one factor level
  when they happen to print identically (adjacent representable doubles
  differing by a few ULPs, say).
  [`factor()`](https://rdrr.io/r/base/factor.html)’s default numeric
  handling formats levels via
  [`as.character()`](https://rdrr.io/r/base/character.html) and only
  then deduplicates; real SAS-coded categories are small whole numbers
  this never touches, so ordinary labels are kept for that case, with a
  higher-precision fallback only where a collision is actually detected.

## hvtiRutilities 1.3.1

### New features

- [`check_data_updates()`](https://ehrlinger.github.io/hvtiRutilities/reference/check_data_updates.md),
  [`review_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/review_data_update.md)
  and
  [`adopt_data_update()`](https://ehrlinger.github.io/hvtiRutilities/reference/adopt_data_update.md)
  add the consumer side of immutable dataset releases. A release-aware
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  verifies the pinned bytes before cache access, reports a later
  candidate without advancing the study, and stops on a changed or
  withdrawn pin; `allow_withdrawn = TRUE` permits a deliberate
  historical revision run.
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  adds one update row per release-aware dataset. Adoption replaces
  `_study.yml` and `manifest.yaml` as a recoverable pair and leaves the
  old dated file in place. Legacy study contracts keep their existing
  read and status behavior. A published file changed in place now stops
  before a cache refresh can record the changed bytes, including when
  the producer catalog is missing or malformed. Review, adoption, and
  registration reconcile the release catalog with the study manifest,
  and same-day catalog revisions must be contiguous. Promoted
  `role: primary` datasets verify their authoritative Parquet while
  retaining the catalog’s source checksum, and release review
  re-verifies both files after reading them.

### Documentation

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  note on the job catalog is brought up to date. The catalog left
  `hvtiR` for `hvtiRtemplates` (`template_catalog()`), where it has no
  `retire` disposition and no rows for `rf` or `rfsrc`, and
  `hvtiR::jobs()` was removed in `hvtiR` 1.2.0. The demotion of `rf` and
  `rfsrc` is now recorded only in this table, through the `umbrella`
  column.

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  documentation no longer describes the template ordinal and the
  `FOLDER_ORDINAL` guard, both retired in `hvtiRtemplates` on
  2026-09-03. It now says what does depend on this table: the folder
  names, which every numbered study and template directory must use. Row
  and folder order are free, because the directory digits are assigned
  rather than derived from position.

### Tests

- A test now compares the folder names in
  [`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)’s
  layout map with `unique(hvti_taxonomy()$folder)`. Drift in either
  direction used to pass unnoticed and now fails the test suite. A
  folder added to the taxonomy and not to the map is one
  [`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)
  and `hvtiRtemplates::add_job()` refuse as unknown. A folder added to
  the map and not to the taxonomy is the reverse:
  [`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)
  resolves it, but it names no taxonomy folder, so the job census
  reports a job filed there as unplaced. The test compares names only,
  because the directory digits are assigned rather than derived from row
  order.
  [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  documentation, which said no such test existed, is updated to match.

## hvtiRutilities 1.3.0

### New features

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  gains a logical `umbrella` column.** It is `TRUE` for `rf` and
  `rfsrc`, the legacy umbrella prefixes no template is owed for, `FALSE`
  for every other prefix, and `NA` for the artifact row that has no
  prefix. The demotion was recorded only in those rows’ wording; a
  consumer can now exempt them without hard-coding a list. ⚠️ This
  changes the function’s output shape: code that asserts its exact
  column set, or indexes columns by position, needs updating. The
  template catalog in `hvtiRtemplates` reads it
  (`hvtiRtemplates:dev/specs/2026-09-18-template-catalog-design.md`).

## hvtiRutilities 1.2.1

### New features

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  gains `rfr`, `sid` and `vt`, and the random forest family splits on
  the outcome axis.** `rfs`, `rfc` and `rfr` name the survival,
  classification and regression outcomes, matching the split
  `bh`/`bl`/`bc`/`bn`/`bq`/`br` and `pm`/`rm`/`cm` already use; `rfc`
  and `rfs` no longer describe themselves as “reporting”, which tangled
  the fit-versus-report axis into a family that splits on outcome. `sid`
  names unsupervised sidClustering with PAM over K, and `vt` names
  virtual twins. `rf` and `rfsrc` are **demoted to legacy umbrella
  rows**: they described the same set as each other on the package axis,
  no template is written for either, and they stay in the table so a
  census can still resolve the corpus that uses them, which is 131
  studies and 2,295 jobs for `rfsrc` alone. They are deliberately not
  added to
  [`hvti_prefix_folds()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_prefix_folds.md),
  because a fold is one-to-one and `rfsrc` spans all three outcomes. The
  `rfc`/`rfs` folder contradiction is untouched and still owed its own
  spec. This unblocks the `rf*` template batch in `hvtiRtemplates`,
  whose job catalog rows for the three new prefixes were waiting on this
  change.

- **[`cache_fit()`](https://ehrlinger.github.io/hvtiRutilities/reference/cache_fit.md)
  caches expensive computations strictly.** A random forest, varPro fit,
  imputation, hazard model or partial dependence grid runs once and is
  reloaded on later renders only while its code, every outside value it
  reads, its packages’ versions and its seed are unchanged. Anything
  else stops with an error of class `hvtiRutilities_stale_cache` that
  lists what changed; `refit = TRUE` recomputes. Code is written inline,
  as a [`{}`](https://rdrr.io/r/base/Paren.html) block, or passed as a
  quoted call. `seed =` runs the computation under
  [`withr::with_seed()`](https://withr.r-lib.org/reference/with_seed.html);
  random number use without a seed is cached with a warning and recorded
  as not reproducible. Writes are atomic, and inside a study a
  provenance sidecar carries the key. `withr` moves from Suggests to
  Imports.

### Bug fixes

- **The `lint` CI job could not fail, and now can.**
  [`lintr::lint_package()`](https://lintr.r-lib.org/reference/lint.html)
  returns a lints object and *prints* it, which is not the same as
  failing on it, so the step exited 0 while reporting lints and every
  `lint.yaml` run in the repo’s history concluded `success`. The package
  also had no `.lintr`, so lintr fell back to its 80-character default
  and reported 290 lints against a green check. `lint.yaml` now sets
  `LINTR_ERROR_ON_LINT`, which makes lintr exit 31 on a non-empty
  result.

- **A `.lintr` records the line width as a decision rather than a
  default.** 135 characters, because
  [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  is a data table written as code whose column alignment is the only
  thing making 45 of its rows readable, and the widest line in the
  package is 132. Two linters are switched off with their reasoning in
  the file: `commented_code_linter`, which reads `# WBC (K/uL)` as a
  call and the expected-value arithmetic in the weighted `proc_means`
  tests as commented-out code, and `object_name_linter`, which cannot be
  satisfied for the exported
  [`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
  or for R’s own `.Random.seed`. There are no path exclusions.

- **67 of the remaining 69 lints were fixed rather than excluded**, so
  the gate is green on its merits. 48 were indentation, and the rest
  were small: braces around two multi-line function bodies and an
  `if`/`else` with one bare branch, spaces after commas and around
  named-argument `=`, one trailing space, and `testthat::` qualified in
  the two test helper closures that `object_usage_linter` inspects. The
  only name change is the function-local
  `.MTIME_ROUNDTRIP_TOLERANCE_SECONDS`, shortened to
  `.MTIME_ROUNDTRIP_TOL_SECONDS` to fit the 30-character limit. No
  exported object, signature or behaviour changed.

- **`brace_linter` gains `allow_single_line = TRUE`**, which accounts
  for the last two lints. `test-cache_key.R` tests that a standalone
  `{ a <- 1 }` nested in another block binds `a` for what follows, so
  the block is the subject of the test; the linter’s default requires an
  opening brace never to start a line, which a standalone block cannot
  do in any layout. Measured: 2 lints single-line, 1 multi-line, 0 only
  with this option. Every other brace rule stays in force and the test
  is unchanged.

### Documentation

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  note on the job catalog’s `disposition: retire` is brought up to date.
  It said `retire` could not mark the demoted `rf` and `rfsrc` because
  `rfs`, `rfc` and `rfr` carried it too; those three moved to `scaffold`
  in hvtiR’s catalog, so `retire` now holds exactly the two demoted
  rows. The note says they coincide by decision, not by construction.

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  documentation no longer says the job catalog’s `disposition: retire`
  “says nothing about whether a template is owed”, nor that `rfr` is
  templated. `hvtiR::jobs()` defines `retire` as a function that already
  exists with no template owed, and whether `rfs`, `rfc` and `rfr` get
  templates is still open. The point that stands is narrower: `retire`
  does not mark the demoted `rf` and `rfsrc`, because the three outcome
  rows carry it too.

## hvtiRutilities 1.2.0

### New features

- **[`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md)
  ports the SAS `PROC UNIVARIATE` output statistics.** Weighted and
  decimal percentiles (`pctlpts`, `pctlpre`), `vardef`, `mu0`,
  `stdmean`, and the tests for location (`t`, `msign`, `signrank`) and
  normality (Shapiro-Wilk), checked against SAS 9.4 output. With
  `weights` the quantiles are weighted, unlike
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md).
  Statistics SAS leaves missing are `NA`. Normality above 2000
  observations is `NA` with a warning, because SAS switches to a
  Kolmogorov D test there, which is not ported. Non-positive weights are
  an error.
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  now shares its statistic engine with
  [`proc_univariate()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_univariate.md);
  its results are unchanged.

- **[`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md)
  ports SAS `PROC FREQ` frequency tables.** One-way and n-way tables
  with the `MISSING` and `LIST` options, cell, row and column
  percentages, cumulative columns, and `WEIGHT`. Missing values sort
  first and character levels by byte value, as in SAS. From three
  variables on, a crosstab computes `Percent` within stratum and a list
  table out of the grand total, so `list` changes the numbers, not only
  the layout. Excluded missing rows are counted in
  `attr(, "frequency_missing")`. Tests of association are not ported.
  Blank character values and `NaN` count as missing, SAS special missing
  values stay distinct, and codes sharing a value label form one row.

- [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  writes `<study>.Rproj` when the root has no R project, so opening the
  project, `here::here()` and
  [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
  name the same directory. An existing project is left alone.

### Bug fixes

- **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  now counts missing-weight rows in `nobs`, as SAS does.** With
  `weights`, SAS `PROC MEANS` and `PROC UNIVARIATE` compute `NOBS` as
  `N + NMISS` plus the observations excluded for a missing weight.
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  dropped those rows before counting, so `nobs` was too low. A class
  level whose every weight is missing now keeps its row, with `n` of 0,
  as SAS `PROC MEANS` prints it. Every other statistic is unchanged.

- **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  weighted `stderr` now divides by the square root of the sum of the
  weights, as SAS does.** It divided by the square root of the count, so
  every weighted `stderr` was wrong unless the weights summed to the
  count. Confirmed against SAS 9.4 `PROC MEANS` and `PROC UNIVARIATE`.

- **[`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  returns a single observation as its own `mode`.** It returned `NA`, as
  for any sample with no repeated value; SAS reports the value.

- [`proc_freq()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_freq.md)
  no longer returns `NA` frequencies and percentages when integer
  weights sum past `.Machine$integer.max`. Weights are summed as
  doubles, so a weighted `frequency_missing` is double for integer
  weights too.

## hvtiRutilities 1.1.12

### New features

- **Study setup now follows the study’s real sequence.**
  [`study_setup()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_setup.md)
  records Tracker identity and creates numbered folders before data
  exist;
  [`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
  later adds the default study dataset or a distinctly named subset or
  ancillary file. Existing bare-folder studies can be adopted without
  moving their files, and all data and provenance helpers accept a named
  dataset. The unused `study_init()` entry point has been removed.

- **[`hvti_prefix_folds()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_prefix_folds.md)
  records legacy prefixes that fold into another**, and
  [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  applies it: a folded file is reported under the prefix it folds into
  and classed `known`, while `stem` keeps the name as written. The first
  fold is `pm` into `lm`. A review of the job catalog on 2026-09-11
  found that propensity work filed as `pm` belongs with the logistic
  models in `lm`, so `pm` leaves
  [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  and future censuses count its files as `lm`.

### Bug fixes

- **A missing `_study.yml` now points to the explicit recovery
  command.**
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  tells the user to run `study-setup --recover`, with the Tracker-ID
  form when the repository cannot identify the study.

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  relabels five prefixes** after a biostatistician’s review of the job
  catalog, 2026-09-11. `bn`, `nd`, `nm` and `np` are non-linear, not
  non-parametric: “Bootstrap non-linear”, “Non-linear distributions”,
  “Non-linear model” and “Non-linear plot”, and the three descriptions
  that said “nonparametric” now say “non-linear”. `nb` is “Boosting”,
  not “Notebook”, and its description reads “boosting models
  (Boostmtree, BoostMLR)”. Names and descriptions change; no prefix,
  folder or order moves.

## hvtiRutilities 1.1.11

### New features

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  gains two imputation prefixes, `si` and `mi`**, both in the `datasets`
  folder. They close §7 of the imputation package spec, which had been
  open since 2026-09-03. 44 prefixes now, across 45 rows – the extra row
  is `estimates`, an artifact kind carrying `prefix = NA`.

  **Two prefixes, not one, and the split is the point.** 223 studies
  call single mean imputation, 326 call multiple imputation, and 18 call
  both. One prefix could not label those 18 unambiguously. `mi` is safe
  only because it is paired: standing alone it reads as multiple
  imputation to a statistician, which would misname the
  single-imputation job.

- **`vars` keeps “imputations” in its description, deliberately.** A job
  that imputes as one step among several is `vars` – porting `vars.sas`
  found mean imputation across 394 variables inside it. A job whose
  whole purpose is imputation is `si` or `mi`. Removing the word would
  have made the `vars` description less accurate, not more.

## hvtiRutilities 1.1.10

### New features

- **[`strip_level_prefix()`](https://ehrlinger.github.io/hvtiRutilities/reference/strip_level_prefix.md)
  and
  [`level_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/level_map.md)
  take the code off level text.** Categorical levels arrive as `1. Yes`
  / `0 = No` / `01 - home`, and the prefix is stripped by hand in every
  table, which is where the typos come from.

  [`strip_level_prefix()`](https://ehrlinger.github.io/hvtiRutilities/reference/strip_level_prefix.md)
  does it by rule. It is a display helper: it returns new text and never
  rewrites the levels of the object it was given, so a level named
  `01 - home` keeps its ordering prefix in the data while a table prints
  `home`.

  **A separator is required** — one of `.` `:` `=` `)` `-` must follow
  the leading integer. That restraint is the feature. A rule general
  enough to turn `0 No` into `No` also turns `1 vessel disease`,
  `2 vessel` and `3 vessel` into two identical strings; nothing errors,
  a downstream [`table()`](https://rdrr.io/r/base/table.html) or model
  merges them, and the level count silently stops matching the data
  dictionary. A missed strip is visible in the output and fixable by
  declaring the text in `value_labels.yml`; a wrong strip is silent and
  corrupts the level set. So `0 No` and `1 Yes` are deliberately **not**
  stripped.

  Two further refusals, both of which preserve the level set:

  - Text whose remainder begins with a digit is left alone, because
    `1-2 vessels` matches leading-integer-then-hyphen and would
    otherwise become `2 vessels`, colliding with a real `2 vessels`
    level. Ranges are ordinary in this domain.
  - If stripping would make two entries identical, every entry involved
    keeps its original text and a warning names the text they collided
    on. The level set survives whatever the input.

  [`level_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/level_map.md)
  reports what stripping would do across a dataset: one row per level
  with `key`, `code`, `level`, `level_full` and `stripped`. The shape
  mirrors
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  one level down, so `subset(level_map(d), stripped)` answers “which
  levels will print differently” exactly as
  `subset(label_map(d), truncated)` answers it for labels. Codes come
  from value labels where a column carries them, from integer level
  positions for a plain factor, and are `NA` for a character column.
  High-cardinality columns are skipped and named in a warning rather
  than expanding a readable report into thousands of rows.

## hvtiRutilities 1.1.9

This set was judged minor-worthy when it landed (2026-09-03): it adds
two exported functions,
[`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
and
[`type_conversion_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/type_conversion_report.md),
and changes
[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)’s
return to four columns. It shipped as a patch anyway, and the 1.2.0 name
went to the SAS descriptive-procedure ports four versions later.
Recorded here because the version number alone understates what this
release contains.

### New features

- **[`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)
  can read a SAS format catalog.** A `.sas7bdat` stores a format’s
  *name* — `YESNOF.` — not its values; the code-to-text mapping lives in
  a separate `.sas7bcat`. Without one, reading a SAS dataset yields
  numeric codes and no value labels however the read is written, and
  nothing downstream can recover text that never arrived. This package
  had never read a format catalog.

  The new `catalog_file` argument passes one through to
  [`haven::read_sas()`](https://haven.tidyverse.org/reference/read_sas.html).
  It defaults to `NULL` — what was read before it existed — so no
  existing call changes. It follows `...` and so must be named, which
  keeps it from capturing an argument that previously reached
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  positionally.

  Supplying a catalog with a non-SAS file is an error rather than a
  silent no-op, and supplying one alongside `convert_types = TRUE`
  without `use_value_labels = TRUE` warns: decoding a mapping and then
  discarding it is the loss the argument exists to end.

- **[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  can keep the level text of a SAS formatted variable.** `haven` reads a
  numeric-plus-format variable as a `haven_labelled` vector carrying its
  own code-to-text mapping.
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  threw it away: the column is
  [`is.numeric()`](https://rdrr.io/r/base/numeric.html) and is not a
  factor, so the factor branch saw only the codes and `Home`, `Rehab`,
  `SNF` were lost. Downstream, every table reconstructed them by hand
  from the variable label — which is why REDCap labels ended up
  enumerating eight options.

  The new `use_value_labels` argument converts through
  [`labelled::to_factor()`](https://larmarange.github.io/labelled/reference/to_factor.html)
  instead. It runs ahead of every inference rule, so a declared type
  beats both the binary-to-logical branch and the `factor_size`
  threshold.

  It defaults to `FALSE` and warns once per session when it is not
  supplied, the same shape as the `convert_types` warning. The default
  becomes `TRUE` in a later release; until then no existing caller
  changes behaviour.

- **[`type_conversion_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/type_conversion_report.md)
  says which rule fired on which column.** One row per column: the rule,
  whether the levels came from value labels or from counting distinct
  values, how many there were, and the class in and out. A column that
  became a factor because it was declared one and a column that became a
  factor because it happened to have seven distinct values were
  previously the same object.

  The report records the transition a call made, not the state it
  arrived at, so it is deliberately not idempotent: a second pass over
  already-converted data reports `unchanged` throughout, which is the
  true answer for it.

- **[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  caps a label for display, and keeps the original.** Labels were capped
  at 40 characters historically. When the constraint lifted, long
  descriptive labels became normal, and a table or an axis has nowhere
  to put them — so they get trimmed by hand, every time, which is where
  the typos come from.

  The new `label_max` argument, default 40, cuts the printed label on a
  word boundary and marks the cut with `...`. The marker counts against
  the budget, so the result is never longer than `label_max`. Truncation
  is a view, not a change to the data: the source text stays in a new
  `label_full` column and a new `truncated` column says what was cut,
  which makes the report `subset(lmap, truncated)` rather than another
  function. Pass `Inf` or `NA` to disable it.

  `label_max` must be at least 4, so a cut always has room to be marked,
  and `TRUE`/`FALSE` are refused rather than coerced —
  `as.numeric(TRUE)` is 1, which would have meant “cap at one
  character”. `NA` still disables truncation.

  A side effect worth knowing: the “most columns lack descriptive
  labels” warning is now driven by whether a label is absent rather than
  by `label == key`, so a variable whose real label happens to equal its
  own name no longer counts towards the 50% threshold.

  [`dataset_schema()`](https://ehrlinger.github.io/hvtiRutilities/reference/dataset_schema.md)
  deliberately does not gain the argument, and errors if you pass it. A
  schema sidecar outlives the source dataset, and a truncated label
  recorded there is unrecoverable.

  The variable-name fallback is **exempt**. An unlabelled variable still
  reports its own name, whole, however long, with `truncated` as
  `FALSE`. A truncated name would match nothing in the data and would
  read as a deliberately short label rather than as a missing one —
  destroying exactly the signal the fallback exists to give. The cap and
  the fallback are each sensible alone; composed without the exemption
  they fail silently and the failure looks like success.

- **[`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
  declares the code-to-text mapping for coded variables.** There are no
  `.sas7bcat` format catalogs in the study corpus, so `catalog_file` —
  added above — is an argument nobody can exercise yet, and the mapping
  has to be declared rather than read. That is why REDCap labels
  enumerate eight mutually exclusive options: the label was the only
  field that survived the read.

  A study writes `value_labels.yml` beside its `config.yml` and
  `labels_overrides.yml`:

  ``` yaml
  disp:
    1: Home
    2: Rehab
    3: SNF
  ```

  [`apply_value_labels()`](https://ehrlinger.github.io/hvtiRutilities/reference/apply_value_labels.md)
  writes those into
  [`labelled::val_labels()`](https://larmarange.github.io/labelled/reference/val_labels.html)
  — the same slot a catalog would have filled — so
  `r_data_types(use_value_labels = TRUE)` converts them to a factor with
  text levels without a second code path, and nothing downstream needs
  to know which input supplied them. It declares; it does not convert. A
  study with no such file gets its data back unchanged, so the call is
  safe to make unconditionally.

  This is the home for enumerated level definitions, and it is
  deliberately **not** the display label. Two things it will not do
  quietly: value labels already on a column win over the file and the
  variable is named in a warning, so a mapping read from a source is
  never overwritten; and a variable named in the file but absent from
  the data is reported rather than skipped, because a typo that declares
  nothing is the failure a declaration file is least able to notice.

  The `ordered:` key is reserved for the ordinal declaration and is
  refused with an error rather than partly honoured. Ordinality is still
  blocked on a statistical decision, and an `ordered: true` that
  silently did nothing would read in the file as though ordinality had
  been declared.

### Compatibility

- **[`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  returns four columns, and shorter labels, in this release.**
  `label_max` defaults to 40 immediately rather than defaulting off for
  a release the way `convert_types` and `use_value_labels` did. So the
  `label` column now carries the trimmed text, and `label_full` and
  `truncated` sit beside it. Code that reads `key` and `label` by name
  is unaffected; code that assumes two columns, or that expects the
  untrimmed text in `label`, is not — read `label_full`, or pass
  `label_max = Inf`. `hvtiPlotR` and `hvtiRtables` both consume label
  maps and are the callers to check.

### Bug fixes

- **[`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  no longer errors on a two-valued SAS formatted variable.**
  [`as.logical()`](https://rdrr.io/r/base/logical.html) has no `vctrs`
  cast from `haven_labelled`, and the binary branch called it before
  anything had dropped the labels — so
  `read_clinical_data(convert_types = TRUE)` aborted on any SAS export
  carrying a formatted yes/no variable. The labels are now dropped
  explicitly before the numeric branches when
  `use_value_labels = FALSE`, making that path a conversion rather than
  a crash.

- **[`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  no longer discards the part of a legacy job name that says what the
  job does.** The `legacy` parser captured the first dot-field as the
  prefix and threw the rest away, so `dp.trends`, `dp.gfup` and
  `dp.spaghetti.echo` all reduced to one bucket called `dp`. A bucket
  cannot be templated, and the census that fed the `hvtiRtemplates`
  roadmap ordered its work by the size of buckets like that one.

  Three columns now carry those fields through: `qualifier1` (the
  first), `qualifiers` (all of them, dot-joined) and `n_qualifiers` (how
  many). They are `NA`, count zero, for the `set`, `template` and
  `r_transitional` conventions, whose grammars account for every field
  and so have no qualifier slot.

  The fields are named by POSITION, not by meaning. A census over all
  2,240,554 corpus rows on 2026-09-02 measured what the second field
  holds, and it differs by taxonomy folder: an outcome in `analyses`, a
  table type in `descriptive`, a clinical variable in `distributions`,
  and a mix of plot types and variables in `graphs`. Naming the column
  `outcome` or `refinement` would bake one folder’s reading into all of
  them, which is the error being undone. Assigning meaning is a separate
  step that dispatches on `folder`; see `hvtiRtemplates`
  `dev/specs/2026-09-02-per-folder-naming-parse-design.md`.

  A two-field name such as `hzdead.sas7bdat` has NO qualifier. The
  extension separator and the field separator are the same character, so
  the qualifiers are taken by dropping the first and last fields by
  position rather than by a second regex. 426 corpus rows turn on that
  distinction.

  [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  therefore promises 16 columns rather than 13.

## hvtiRutilities 1.1.8

### Documentation

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md):
  row order within a folder is no longer load-bearing, and folder order
  now has a real check behind it.** `hvtiRtemplates` v1.0.16 (`3e14345`,
  [\#57](https://github.com/ehrlinger/hvtiRutilities/issues/57)) retired
  the test that asserted within-folder ordinal order matches this
  table’s row order, so rows may be inserted or reordered freely. An
  ordinal is assigned once in that package’s ledger and never recomputed
  from position.

  It did not simply delete the guard. `test-roadmap.R` now parses the
  hardcoded `FOLDER_ORDINAL` map out of `check-roadmap-counts.py` and
  compares it against `unique(hvti_taxonomy()$folder)`. So **folder**
  order stays load-bearing, but a folder change here turns that
  package’s CI red naming the drift, rather than silently validating
  every ordinal’s major against the wrong folder. The warning in the
  roxygen is now backed by a check instead of by discipline.

  This supersedes the 1.1.7 note, which said the constraint still held.
  It did at the time: 1.1.7 shipped while the retiring PR was still
  open.

## hvtiRutilities 1.1.7

### Compatibility

**No API change, and nothing breaking.** No export is added, removed or
renamed; no signature changes; `NAMESPACE` is identical to 1.1.6.
Downstream packages need no action.

One behavioural change, scoped to a single function:
[`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)
now writes an extra `## Provenance` section, so that report’s bytes
differ from one produced by 1.1.6. Nothing else’s output moves. A
rendered-output diff elsewhere is noise, not signal.

### Documentation

- **[`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)’s
  roxygen now states the row-order constraint precisely.** It said the
  ordinal is *derived* from row position. That is no longer the
  mechanism – `hvtiRtemplates` v1.0.15 (`e71bef4`) froze ordinals into a
  ledger, assigned once and never recomputed, because an ordinal is an
  identity rather than a position.

  **The constraint itself still holds, for a different reason.** That
  package’s `tests/testthat/test-taxonomy.R` still *asserts* that
  within-folder ordinal order matches the row order here, and it is live
  and unskipped at v1.0.15. So reordering rows turns its CI red even
  though no number is recomputed. Two guards in that package now
  disagree; until the test is retired, row order is fixed. The check
  compares only prefixes with a template on disk, so inserting a row for
  an untemplated prefix is safe – what is not safe is changing the
  relative order of two *templated* prefixes in one folder. **Folder**
  order is load-bearing independently.

  Worth the caution because the coupling already failed once, in this
  package’s direction: the 1.1.6 `hs` move shifted `bh` from sixth to
  fifth in `analyses` while its shipped filename stayed `04.06`, and
  nothing caught it – the ledger checks verify format, folder-major and
  uniqueness, never position. `bh` was renumbered to `04.05` and `04.06`
  retired rather than freed, because it had shipped in v1.0.13 and
  v1.0.14.

### New features

- **[`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)
  now ends with a Provenance section derived from the scanned corpus
  rather than from the clock**: a fingerprint over every (macro, file,
  body hash) triple and the excluded-directory list, the file,
  definition and name counts, and the package version.

  Neither the report nor
  [`write_macro_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_macro_manifest.md)
  carries a generated-on field, deliberately – it would defeat the
  byte-for-byte reproducibility that makes the artifact reviewable. But
  an artifact with **no** identity is the opposite failure, and it has
  already cost something: the committed `collision_report.md` and the
  canonicalization design disagree on `skip` (10 files / 7 bodies
  against 13 / 10) and on four other rows, and nothing in either file
  says which measurement is current. An input-derived stamp avoids both
  failures, because it is a function of the inputs alone. Determinism is
  over the corpus *and* the package version – the version row is
  expected to change between builds, since that is what attributes an
  artifact to one – while the fingerprint depends on the corpus alone
  and stays comparable across versions.

  The fingerprint follows content, not location.
  [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md)
  records file basenames, so re-scanning the same corpus from a
  different mount point yields the same value – a share remount must not
  invalidate every committed report.

  This is prospective. The committed artifact predates the stamp and
  gains one only when the corpus is next swept, which needs share
  access.

### Bug fixes

- **[`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)’s
  help page was missing a clause.** The roxygen wrote `%include`
  unescaped, and `%` opens a comment in Rd, so everything after it on
  that line was dropped: the rendered Description read “In SAS,
  `the same macro means the second silently shadows the first".`R CMD
  check`cannot catch this -- the Rd is valid, the text is simply commented out. Escaped, and the three markdown backticks in the same block converted to`\`
  per this package’s Rd-not-markdown rule.

## hvtiRutilities 1.1.6

### Taxonomy

- **`hs` moved from `analyses` to `graphs`,** positioned immediately
  after `hp`. The move follows the corpus rather than the name: all ten
  `tp.hs.*` templates in the SAS library, and ten of the eleven R `hs`
  jobs across `/studies`, sit in `graphs/`. `hs` computes patient-level
  predictions that the plotting jobs beside it consume — the `setup` /
  `uses_setup` pairing the corpus uses throughout.

  ⚠️ **Row order within a folder is load-bearing.** `hvtiRtemplates`
  derives a template’s ordinal from this table — folder position gives
  the major, row position within the folder gives the minor — and
  asserts both. Placing `hs` after `hp` is what makes its template
  `graphs/06.02-hs.qmd`; anywhere else in the block gives a different
  ordinal. The insertion shifts the implied minor of `mp`, `lp`, `np`,
  `dp`, `fp`, `gp`, `cp`, `ce` and `rp` by one, which costs nothing
  today because `hp` is the only templated prefix in `graphs` and it
  keeps `06.01`. It will not stay free: once any of those nine ships,
  the same insertion would renumber a live template.

  Requested by `hvtiRtemplates` for its `hs` template, designed in
  `hvtiRtemplates:dev/specs/2026-08-29-hs-template-design.md`.

## hvtiRutilities 1.1.5

### Documentation

- **Development records moved to `dev/specs/`,** adopting the portfolio
  convention settled in `ehrlinger/house-style`. Designs and their plans
  now share a directory and a slug, with `-design` / `-plan` carrying
  the distinction `specs/` and `specs/plans/` used to encode a second
  time. The six paths quoted in `NEWS.md`, `R/`, `man/` and the tests
  were repointed, so nothing here links at a file that no longer exists.
- **`ROADMAP.md` moved to the repository root.** It says where the
  package is going rather than what was decided on a date, so it is not
  a development record. `.Rbuildignore` gained a matching line to keep
  the tarball clean.

## hvtiRutilities 1.1.4

### New features

Candidate-pool preparation helpers, ported from a study’s local `R/`
([\#47](https://github.com/ehrlinger/hvtiRutilities/issues/47)). They
were written for one study and are needed by the `hm` and `bh` job
templates in `hvtiRtemplates`, which cannot depend on one study’s
private helpers.

- **[`sas_variable_block()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_variable_block.md)**
  reads a variable list out of a `.sas` job rather than transcribing it
  — a transcribed list drifts from the job it claims to reproduce and
  nothing catches it. Comment handling is the whole difficulty, and it
  is silent in **both** directions: a banner comment
  (`/***** Patient Variables *****/`) contains `*`, so line-by-line
  stripping leaves it intact and it swallows the **first** name on the
  next line (`female`, `afib_pr`, `plvidd` and `size` were lost this
  way), while a `/* ... */` spanning two lines is never stripped and a
  commented-**out** variable is read as live (`avet_con` entered a
  screen that way). Both are regression-tested.

- **[`covariate_audit()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariate_audit.md)**,
  **[`imputed_levels()`](https://ehrlinger.github.io/hvtiRutilities/reference/imputed_levels.md)**
  and
  **[`covariates_to_numeric()`](https://ehrlinger.github.io/hvtiRutilities/reference/covariates_to_numeric.md)**
  report and apply what happens to a covariate on its way into a model.
  `%vars(missing=1, impute=1)` mean-imputes and adds a paired `ms_*`
  indicator, so a 0/1 clinical variable arrives with **three** values —
  0, 1, and the cohort mean (one real column’s third value is 0.714, the
  prevalence of hypertension, not any patient’s status). In SAS those
  enter linearly; read into R they arrive as **factors** and get
  dummy-coded, which is a different model with a different parameter
  count and nothing in the output says so.

  `NA` in `noninteger_levels` means **“not knowable here”**, not “none”:
  mean imputation is detectable in a discrete column but invisible by
  construction in a continuous one.

- **[`concept_of()`](https://ehrlinger.github.io/hvtiRutilities/reference/concept_of.md)**,
  **[`concept_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/concept_map.md)**,
  **[`prune_to_one_form()`](https://ehrlinger.github.io/hvtiRutilities/reference/prune_to_one_form.md)**
  and
  **[`selection_crowding()`](https://ehrlinger.github.io/hvtiRutilities/reference/selection_crowding.md)**
  group a candidate pool into clinical concepts. A SAS pool offers every
  transformation as a separate candidate, so a stepwise screen spends
  its steps on them and a per-variable frequency reports each separately
  — five forms of age each cleared 80% on one screen while the retained
  set collapsed to four concepts, and the paper reports concepts.

  The rule is deliberately conservative, because grouping too little
  only costs some pruning while grouping too much silently merges two
  clinical concepts. Stem truncation is handled automatically but only
  when unambiguous; contractions need an explicit alias.

- **[`pool_collinear_pairs()`](https://ehrlinger.github.io/hvtiRutilities/reference/pool_collinear_pairs.md)**
  catches what concept grouping cannot: candidates that are the same
  information under unrelated names. `male` and `female` are exact
  complements, both were offered to a screen, and 101 of 500 replicates
  selected **both** — fitting a rank-deficient design with nothing in
  the output saying so.

- **`POOL_AFFIXES`**, **`POOL_PLAIN_SUFFIX`** and **`POOL_MIN_STEM`**
  carry the legacy naming conventions as documented **defaults**,
  overridable per study rather than edited in place.

The affix and alias machinery is a **permanent compatibility layer, not
a temporary shim**: stem truncation exists because SAS capped names at 8
characters, and reproducing a legacy SAS job in R is routine work rather
than a migration with an end date.

`concept_frequencies()` is deliberately **not** ported yet — it takes a
bagging object whose structure does not exist in this package. It
belongs with the `bh` work.

## hvtiRutilities 1.1.3

### Bug fixes

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  no longer aborts a sweep when a filename is invalid in the session’s
  encoding. A shared corpus does not guarantee valid names – one Latin-1
  byte in a name created on Windows was enough to kill the sweep of a
  841,042-file directory with `input string 841042 is invalid`. Invalid
  bytes are now replaced with their `<xx>` escape, so the file appears
  in the output with a legible, greppable name instead of taking the
  directory down with it.

  Two of the three string operations involved failed *silently* rather
  than loudly, which is the worse half of this bug:
  [`grepl()`](https://rdrr.io/r/base/grep.html) warns and returns
  `FALSE`, leaving the prefix unclassified, and
  [`strsplit()`](https://rdrr.io/r/base/strsplit.html) warns and returns
  `NA`, marking the file unplaced. Only
  [`substring()`](https://rdrr.io/r/base/substr.html) raised an error.
  Had the error not fired first, the file would have been miscounted
  rather than reported.

## hvtiRutilities 1.1.2

### Bug fixes

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  now credits a file under a symlinked subdirectory to the study it was
  walked into. It normalised every path before stripping the root
  prefix, and
  [`normalizePath()`](https://rdrr.io/r/base/normalizePath.html)
  resolves symlinks – so when a subdirectory inside the corpus pointed
  somewhere outside the root, the resolved path no longer carried that
  prefix, the strip sliced at the wrong offset, and `study` came back
  mangled with no error raised.

### Performance

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  makes one filesystem pass per file instead of three. The per-file
  [`normalizePath()`](https://rdrr.io/r/base/normalizePath.html) is
  unnecessary – [`list.files()`](https://rdrr.io/r/base/list.files.html)
  prefixes its results with the root exactly as given, and the root is
  already normalised – and the per-file
  [`dir.exists()`](https://rdrr.io/r/base/files2.html) was redundant,
  since `list.files(recursive = TRUE)` never returns directories. Each
  removed pass was a stat syscall; on a local disk that is invisible,
  but the corpus is read over an SMB mount where every stat is a network
  round-trip and the two passes dominated the walk. A partial corpus
  sweep over the share reached one top-level directory in an hour before
  this change.

## hvtiRutilities 1.1.1

### New features

- [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  and
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  — a filename-only inventory of the job corpus.
  [`job_files()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_files.md)
  returns one row per file with its study, taxonomy folder, prefix and
  naming convention;
  [`job_census()`](https://ehrlinger.github.io/hvtiRutilities/reference/job_census.md)
  rolls that up to `(study, prefix, folder, is_template)` with `n_jobs`
  (distinct stems) and `n_files`. The print method leads with
  distinct-studies-per-prefix, which is the lookup that says whether a
  job type can be templated yet.

  Nothing is filtered: placement and classification are columns, so a
  file the sweep cannot classify stays in the output rather than
  vanishing. There is no extension allowlist, deliberately — see
  `dev/specs/2026-08-26-job-type-inventory-design.md` §4.4.

- [`hvti_taxonomy()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_taxonomy.md)
  and
  [`hvti_non_prefixes()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvti_non_prefixes.md)
  — the analysis-prefix table, moved here from `hvtiRtemplates`, which
  now imports them back. The table is shared vocabulary rather than
  template machinery, and this package is the lower layer.

## hvtiRutilities 1.1.0

### Breaking changes

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md)’s
  `convert_types` argument now defaults to `FALSE`. It defaulted to
  `TRUE`, applying
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  to every column, which converts any two-valued numeric column to
  logical — including 0/1 event and censoring flags, which
  `hzr_kaplan()` and similar then reject. Reading and type derivation
  are now separate steps. Callers who omit the argument get a
  once-per-session warning; pass `convert_types = TRUE` to restore the
  old behaviour.

### New features

- [`dataset_schema()`](https://ehrlinger.github.io/hvtiRutilities/reference/dataset_schema.md)
  — one row per column giving creation position, name, R class, SAS
  type, `format.sas` and label. Labels and formats are read from the
  column attributes directly, so an absent label is `NA` rather than the
  variable’s own name. This is the durable description of a source
  dataset: it describes shape only, so two reads of an unchanged file
  produce an identical schema.
- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  gains `n_cols`, `schema_sha256` and `role`. `n_cols` is recorded as
  part of the schema baseline, since a row count alone cannot detect a
  dropped column; it is
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)’s
  comparison of `schema_sha256` against the sidecar on disk – a hash of
  the schema sidecar, making the manifest-to-sidecar link tamper-evident
  – that actually detects one. `role` is `"source"` or `"primary"` and
  distinguishes a dataset SAS still builds from one whose parquet has
  become authoritative.
- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  checks `schema_sha256` against the sidecar on disk, and reports two
  entries whose file stems collide and would therefore claim the same
  derived `.parquet` and `.schema.csv` paths.
- [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  now caches its source as parquet on first read and uses that cache
  while the source’s size and modification time are unchanged. The
  schema sidecar and manifest entry are written from the haven read,
  before the parquet exists, so the recorded baseline is independent of
  the conversion. Conversion is lazy: a dataset nobody reads is never
  converted. `arrow` is a suggested package — without it, or with
  `options(hvtiRutilities.disable_parquet_cache = TRUE)`, reads behave
  exactly as before.
- The parquet cache’s validity check now follows the manifest entry’s
  `role` rather than a single size/mtime heuristic. A `role: "primary"`
  entry is served from its parquet unconditionally — the source may have
  been retired and need not exist. A `role: "source"` entry is valid
  when the source’s `size` and `mtime` both match the recorded stamp;
  size alone cannot be trusted, since a `.sas7bdat` is page-aligned and
  a changed row count can leave its size identical. Whether a matching
  `mtime` alone proves the source is unchanged is a property of the
  filesystem, and it is measured from the `stat` rather than assumed: a
  fractional `mtime` means sub-second resolution and is trusted
  directly; a whole-second `mtime` means the filesystem cannot see
  inside that second, and the recorded `sha256` is verified instead.
  Production runs on a local filesystem with nanosecond `mtime`, so the
  fast path applies there; development over SMB may see whole-second
  stamps and pay for a hash — neither is a special case in the code. The
  source is stat’d before the read rather than after, so a source
  rewritten mid-read is stamped conservatively stale instead of
  validating forever, and if the source’s `size` or `mtime` changes
  again between that `stat` and the end of the read, the frame is
  discarded and the read errors rather than caching a possibly torn
  result. (An earlier draft of this validity check compared the source’s
  `mtime` against a client-side
  [`Sys.time()`](https://rdrr.io/r/base/Sys.time.html) recorded at
  conversion; that compared two different clocks whenever the files live
  on another host, so a client running even one second fast made every
  entry look unambiguous forever. It never shipped in a release.)
- [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  gains `refresh = TRUE`, which forces a re-read from the source and a
  reconversion regardless of role or the cached `size`/`mtime` stamp —
  for changes a timestamp can’t express, such as a rebuild that
  preserves `mtime` or a correction applied out of band.
  `refresh = TRUE` against a `role: "primary"` entry errors clearly,
  naming the role, rather than failing inside haven, even with `arrow`
  absent or the cache disabled.
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  also now serves a `role: "primary"` entry whose source file is
  missing, instead of erroring before the manifest is even consulted —
  without this, promotion (retiring the source once its parquet is
  authoritative) was unreachable. If a promoted entry’s parquet is also
  missing, the error now names the parquet as the missing copy rather
  than the source, which was retired on purpose.
- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  now hashes whichever file a manifest entry’s `role` makes
  authoritative — the source for `role: "source"`, the parquet (resolved
  the same way the cache names it) for `role: "primary"` — rather than
  always hashing the entry’s own file. `file` never changes on
  promotion, so this cannot be inferred from the name. A missing source
  is therefore no longer reported as a failure once an entry is
  promoted; it is expected, since promotion means the source was
  retired.
- A cache miss on a promoted (`role: "primary"`) entry — its parquet
  lost while the retired source happens to still be present — now
  reconverts the parquet without rewriting the entry as an ordinary miss
  would: `sha256` is updated to describe the new parquet, and
  `promoted_date` and `source_sha256` are left untouched, rather than
  being silently dropped and replaced with the source’s own hash.
- The parquet cache now verifies each conversion round-trips before
  returning: the freshly written parquet is read back and compared
  against the frame haven returned — column names, order, classes and
  values — and a mismatch removes the parquet and errors naming the
  first column that differs, rather than leaving mismatched data behind
  a “successful” write. This matters most for a `role: "primary"` entry,
  which has no second chance to self-heal once the source is retired.
- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  gains `reader`, recording the package and version that produced a
  derived file (e.g. `"haven 2.5.5"`). The parquet cache supplies it
  automatically. Under `role: "primary"` this is part of the parquet’s
  provenance: a reader defect found later is otherwise unfindable once
  the source is gone.

### Bug fixes

- [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  now errors when lowercasing column names produces duplicates, naming
  the colliding pair, instead of returning two identically named columns
  where every downstream selection silently takes the first. SAS names
  cannot collide this way; `.csv`, `.xlsx` and `.rds` sources can.
- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)’s
  default `data_dir` now resolves each entry individually instead of
  choosing `datasets/` vs. the manifest’s own directory once for the
  whole manifest based on whether `datasets/` exists. Previously, a
  flat-layout study whose manifest referenced files beside
  `manifest.yaml` would have every entry misdirected into `datasets/`
  (and fail with “File not found”) merely because that directory
  happened to also exist, empty or not. Each entry now prefers
  `datasets/<file>` only when that file is actually there, and otherwise
  resolves beside the manifest. Callers who pass `data_dir` explicitly
  are unaffected — an explicit `data_dir` is still used exactly as
  given, with no nested search.
- An unreadable cached parquet (truncated, corrupted, an interrupted
  write from outside this package) no longer permanently breaks
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md)
  for that dataset. A `role: "source"` entry warns, naming the file, and
  falls back to regenerating it from the source; a `role: "primary"`
  entry still errors, naming it the only copy, since there is no source
  to regenerate from.
- The parquet cache’s validity check no longer errors on a half-written
  stamp — `source_size` recorded without `source_mtime`, from a hand
  edit or an interrupted write. Any missing stamp field now reads as
  “not valid” rather than reaching `as.POSIXct(NULL)` and throwing.
- The parquet cache’s schema sidecar write, and both of the manifest
  writes it triggers
  ([`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  and the internal stamp update), are now atomic — a temporary file,
  then a rename — matching `.write_parquet_atomic()`’s existing
  discipline, which is now shared by all three through one helper. Two
  first reads racing on the same dataset could previously leave one
  process hashing a sidecar the other was midway through truncating,
  recording a `schema_sha256` that matched nothing on disk and putting
  the entry into permanent verification failure.

### Notes

- `utils` is added to `DESCRIPTION`’s `Imports:`. `R/parquet_cache.R`
  calls [`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html)
  and
  [`utils::packageVersion()`](https://rdrr.io/r/utils/packageDescription.html),
  and `utils` was already imported in `NAMESPACE`, but it was missing
  from `DESCRIPTION` — which `R CMD check` flags.
- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  rebuilds a manifest entry from its own known fields rather than
  merging into whatever is already there, so any field a study’s own
  tooling added to an entry is silently dropped the first time a cache
  miss (or any other call to
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md))
  rewrites it. The parquet cache preserves `extract_date`, `source` and
  `sort_key` specifically, because losing those would clobber values
  `study_init()` sets explicitly; no other field is preserved. This is
  unchanged in this release — recorded here so it’s a known limitation
  rather than a surprise.

### Documentation

- [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  now documents that its `label` column is never `NA`: it falls back to
  the variable’s own name via
  `labelled::var_label(null_action = "fill")`, so an unlabelled variable
  is indistinguishable from one labelled with its own name. Callers
  recording the output as a durable description of a source dataset
  should read labels from the source attributes directly. Measured on an
  879-variable clinical build, 14 variables carry no label and would be
  recorded as labelled with their names.
- [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  also clarifies that name, label, `format.sas` and creation order
  survive a haven read *when the source carries them*, rather than being
  present on every variable. In the same build, 865 of 879 variables
  carry a label and 395 carry a `format.sas`, so an `NA` format reports
  an unformatted source variable rather than a lost attribute.

## hvtiRutilities 1.0.11

### Bug fixes

- `.Rbuildignore` now excludes `.remember`, the session-tooling
  directory. It was landing in the build and raising a “hidden files and
  directories” NOTE on every branch, which masks real NOTEs during
  release gating.

## hvtiRutilities 1.0.10

### New features

- [`parity_tolerance()`](https://ehrlinger.github.io/hvtiRutilities/reference/parity_tolerance.md),
  [`compare_parity()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_parity.md)
  and
  [`parity_headline()`](https://ehrlinger.github.io/hvtiRutilities/reference/parity_headline.md)
  — the comparison half of the SAS parity harness.
  [`compare_parity()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_parity.md)
  errors when a quantity is absent on either side, and reports `PASS` /
  `DIFFERS` / `R_BETTER`.

## hvtiRutilities 1.0.9

### New features

- [`preflight_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/preflight_report.md)
  — environment audit naming every package a hazard-family analysis
  depends on, including `numDeriv`.

## hvtiRutilities 1.0.8

### New features

- `study_init()` initializes a study for reproducible analysis: it
  writes the `_study.yml` identity manifest that
  [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  reads, and seeds a `manifest.yaml` pinning the built dataset’s
  SHA-256. The cohort counts are derived from the dataset rather than
  supplied, because a hand-typed count is a count that can disagree with
  the data. `citation` is written as an explicit null, so a study that
  is later published has an obvious place to record its reference.

- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  audits a study without writing anything, reporting whether it has a
  valid `_study.yml`, an `renv.lock`, a `manifest.yaml` whose checksums
  still match, and a provenance sidecar for every `.qmd` or `.Rmd`
  source. It never errors on an absent or malformed manifest — that is
  the finding, not a failure — and it distinguishes a check that could
  not run (`MISSING`) from one that ran and failed (`FAIL`).

- [`study_checklist()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_checklist.md)
  renders a
  [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  result as a markdown checklist, ticked where the study already
  complies.

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  gains `strict = FALSE`. Under `strict = TRUE` an entry whose row count
  could not be re-derived is reported as `"FAIL"` rather than passing on
  its checksum alone, and the message names which of the three causes
  applies: the count is not recorded in the manifest, the file type
  cannot be counted at all, or heavy row counting is left disabled. Use
  it where the question is “did every check actually run” rather than
  “is the data intact”: a release gate, an archival gate, or a hand-off
  where a downstream reader will read `"OK"` as fully verified.

  The default is unchanged and stays permissive, because a check that
  cannot run is not a check that failed. Under it `"OK"` can still mean
  “checksum verified, row count not examined”, and `row_count_checked`
  remains the column that distinguishes the two.

### Bug fixes

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  no longer reports `FAIL` for a `.sas7bdat` or Excel entry whose
  SHA-256 matches. Re-deriving the row count of those formats needs
  `options(manifest.allow_heavy_rowcount = TRUE)`, and without it the
  attempt errored and the error was reported as a failed entry. At the
  default `stop_on_error = TRUE` that halted analyses whose data was
  intact. The count is now skipped when it cannot be re-derived and the
  entry passes on its checksum; a file that cannot be read at all is
  still `FAIL`.

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  gains a `row_count_checked` column, `TRUE` when the row count was
  re-derived from the file and compared with the manifest. The entry’s
  message notes a count that was not re-derived.

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  no longer reports `SHA-256 match (n = )` for an entry whose manifest
  records no row count. An empty count field reads as a verified count
  of nothing; the message now says `no row count recorded`. Entries
  written by hand, or by a version that could not count rows, are the
  ones affected.

- [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  no longer reports an entry that records no SHA-256 as a
  `SHA-256 mismatch` against a blank expected value. Such an entry still
  fails, because the checksum is the whole of what the function
  verifies, but the message now says none was recorded and names the
  algorithm the manifest used instead. A manifest written by an
  md5-based writer is the case this turns up on.

### Notes

- No new dependencies.
- `study_init()` does not run
  [`renv::init()`](https://rstudio.github.io/renv/reference/init.html).
  A missing `renv.lock` is reported as an open item instead: creating
  one restarts the R session and rewrites `.Rprofile`, which a function
  that writes two YAML files has no business doing.
- [`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md)
  reports a `manifest.yaml` entry as verified when its SHA-256 matches
  but its row count could not be re-derived, and says how many counts
  were skipped. For a `.sas7bdat` that is the normal case.

## hvtiRutilities 1.0.7

### New features

- [`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md)
  reads a study’s `_study.yml` manifest, found by walking up from a
  starting directory. It validates that every required key is present
  and errors otherwise, naming the key: a study without a complete
  manifest must not render, and a partial default would be a silent
  wrong answer.

- [`record_provenance()`](https://ehrlinger.github.io/hvtiRutilities/reference/record_provenance.md)
  writes a JSON sidecar beside a rendered output, recording the study
  manifest checksum, the R version and platform, every loaded package
  and its version, the `renv.lock` checksum, the input dataset’s
  SHA-256, and the cohort. `renv.lock` alone cannot say what produced a
  particular result — it is project-scoped and re-snapshotted through a
  study’s life — so the record is job-scoped and lives with the result.
  Failure to write it is an error, not a warning.

- The study data contract moves in from the per-study `R/` directories:
  [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md),
  [`sas_path()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_path.md),
  [`built_path()`](https://ehrlinger.github.io/hvtiRutilities/reference/built_path.md),
  [`built_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/built_manifest.md),
  [`read_built()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_built.md),
  [`cohort_counts()`](https://ehrlinger.github.io/hvtiRutilities/reference/cohort_counts.md)
  and
  [`assert_cohort()`](https://ehrlinger.github.io/hvtiRutilities/reference/assert_cohort.md).
  All of them read study-specific values from `_study.yml` rather than
  from constants, so no study path, title, dataset name or cohort count
  appears in package code.

- [`r_dir_impurities()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_dir_impurities.md)
  reports top-level executable code in a directory that is sourced
  wholesale, where a stray call would run on every render.

### Notes

- New dependency: `jsonlite`, for the provenance sidecar.
- [`built_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/built_manifest.md)
  records `sha256` rather than the `md5` used by the earlier per-study
  version, matching the provenance record. One hash algorithm across the
  design, not two.

## hvtiRutilities 1.0.6

### Bug fixes

- [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md):
  the excluded-subdirectory counts no longer include dot-directories. A
  local clone carries `.git`, whose loose-object files carry no
  extension and so matched none of the non-source suffixes, reporting 31
  files of “excluded SAS source” that were git internals. These counts
  exist to tell a human what triage did not look at, and `.git` is never
  that decision. `CVS/` is still reported: it is a legacy artifact
  committed into the corpus itself, not infrastructure of the clone.

## hvtiRutilities 1.0.5

### New features

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  gains nine statistics from the SAS `unistats` vocabulary: `nobs`,
  `var`, `uss`, `css`, `skewness`, `kurtosis`, `sumwgt`, `qrange` and
  `mode`. `skewness` and `kurtosis` are the adjusted Fisher-Pearson
  forms SAS uses, cross-validated in the test suite against `e1071` with
  `type = 2`. `mode` returns the smallest of tied modes and `NA` when no
  value repeats, matching SAS.

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  gains a `weights` argument naming a numeric column, mirroring the SAS
  `WEIGHT` statement. Weights apply within each `class` level.

  Weighting is not uniform, following `PROC MEANS`: `mean`, `std`,
  `var`, `cv`, `stderr`, `sum`, `uss`, `css`, `skewness`, `kurtosis` and
  `sumwgt` respond to weights; `n`, `nmiss`, `nobs`, `min`, `max`,
  `range`, `mode` and every quantile do not. `PROC MEANS` computes no
  weighted quantiles; that is `PROC UNIVARIATE`.

  A zero or negative weight raises an error naming the offending rows.
  SAS’s own handling of non-positive weights differs across procedures
  and versions, so this fails loudly rather than encode a guess.

  The `PROC UNIVARIATE` inference statistics remain out of scope. See
  `dev/specs/2026-08-14-proc-means-unistats-design.md`.

### Bug fixes

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md):
  `cv` now returns `NA` when the mean is zero, matching SAS. R’s
  arithmetic gives `Inf`, which asserts an infinite coefficient of
  variation where SAS reports the value as undefined.

### Internal changes

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  statistics are dispatched through a `.STATS` registry that declares,
  per statistic, whether it responds to weights and whether it is
  integer-typed. The weighted set is asserted directly in the test
  suite.

## hvtiRutilities 1.0.4

### New features

- Phase 0 of the SAS macro canonicalization program:
  [`sas_triage()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_triage.md),
  [`sas_macro_defs()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_macro_defs.md),
  [`sas_macro_signature()`](https://ehrlinger.github.io/hvtiRutilities/reference/sas_macro_signature.md),
  [`write_macro_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_macro_manifest.md)
  and
  [`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md).
  Together they inventory a legacy SAS macro library, classify each
  definition public or private, and report the name collisions that make
  `%include` order-dependent. Pure R – no SAS dependency, so the
  inventory runs on the development workstation.

  Two design points are worth recording, because the obvious
  implementations of both are wrong for this corpus.

  **File discovery excludes known non-source suffixes rather than
  matching `.sas`.** The library uses dots as word separators in
  filenames – `deciles.hazard`, `lm.cprobs` and `kaplan.int` are names,
  not stems with extensions – and many macro files carry no extension at
  all. An extension-anchored pattern omits both populations silently,
  including `unistats`, whose statistic vocabulary is the closest
  analogue in the corpus to
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md).

  **Validity checking uses a stateful scanner, not pattern matching.**
  It tracks comment state (`/* */`, `* ... ;`), string state (`'...'`,
  `"..."`) and macro quoting (`%'`), so comments and literals spanning
  lines, apostrophes inside double-quoted strings, and the `%STR(%')`
  transpose idiom are not mistaken for syntax errors. Every rule reads
  the scanned source, so a `%macro` written inside a comment or a string
  literal is not counted as a definition. The check reports a file that
  ends inside a string literal *or* inside a comment, naming the line
  where it opened – an unclosed `/*` is the more destructive of the two,
  because every statement after it is inert while the file still looks
  like usable source. There is deliberately no do/end balance check:
  textual balance is not a validity property of macro source, since
  `%do`-guarded blocks emit DO and END from separate branches.

  **A macro redefined inside one file is resolved, not escalated.** SAS
  compiles definitions in order and the later one replaces the earlier,
  so the last definition in a file is what any `%include` of it actually
  gets. Rule 3 keeps that one and drops the rest, each carrying the line
  that supersedes it. This is deliberately not a name collision:
  [`write_collision_report()`](https://ehrlinger.github.io/hvtiRutilities/reference/write_collision_report.md)
  lists names found in more than one *file*, because those are the ones
  whose behaviour depends on `%include` order. On the reference corpus
  158 of the 816 definitions are shadowed this way, leaving 658 live.

  On the reference corpus of 336 files this inventories 816 macro
  definitions across 307 distinct names, rejecting 5 as genuinely
  defective: `bl_ord.norm.ci.sas`, `CR_compare_CP_test_AT.sas`,
  `rem.original`, `rem.uab` and `repeated.sas`.

  Those figures replace an earlier measurement of 866 definitions across
  250 names. The difference is not a change of policy but a correction:
  the earlier run counted `%macro` statements that the scanner had
  already established were comment or string content. The rejected set
  is the same size and different in membership – `xmacro.sas` leaves it,
  having been failed for an imbalance whose second definition is
  commented out, and `bl_ord.norm.ci.sas` enters it, whose
  `* NOT COMPLETE` header carries no semicolon and therefore swallows
  the `%MACRO BLORD` statement on the line below. The file says as much
  itself.

## hvtiRutilities 1.0.3

### Documentation

- New vignette, *PROC CONTENTS and PROC MEANS in R*, written for readers
  who run both languages. It walks
  [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  and
  [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md)
  beside the procedures they replace, covers the `QNTLDEF=5` quantile
  difference that changes quartiles without changing the median, and
  lists every behaviour where the R version departs from the SAS
  original.

- [`compare_datasets()`](https://ehrlinger.github.io/hvtiRutilities/reference/compare_datasets.md)
  is now demonstrated in *Dataset Version Tracking* rather than only
  named in its index table. The example covers the four kinds of drift
  it reports and why a label change is the one to watch.

## hvtiRutilities 1.0.2

### New features

- [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md):
  a port of SAS `PROC CONTENTS`. Returns a dataset header (observations,
  variables, label) and a variables table carrying creation position,
  name, SAS type, format, label, R class, distinct-value count, and
  percent missing. `Len`, `Pos`, and `Informat` are deliberately omitted
  — `haven` cannot recover them from a `.sas7bdat`, and inferred values
  would disagree with the source dataset whenever its `LENGTH` statement
  differed from the default.

- [`proc_means()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_means.md):
  a port of SAS `PROC MEANS`. Takes SAS statistic keywords (`n`,
  `nmiss`, `mean`, `std`, `min`, `max`, `sum`, `range`, `stderr`, `cv`,
  `median`, `q1`, `q3`, and any `pNN`), defaulting to SAS’s own five,
  and supports `CLASS` stratification with SAS’s default handling of
  missing class levels. Quantiles use `type = 2`, the R equivalent of
  SAS `QNTLDEF=5`; R’s default `type = 7` disagrees with SAS on small
  and even-numbered samples.

### Documentation

- [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  now documents that `pct_missing` is `NaN`, not a value in 0-100, when
  the input has columns but zero rows: the proportion of missing values
  among no values is undefined, and reporting `0` would assert that
  nothing is missing. Behaviour is unchanged and is inherited from
  [`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md);
  only the documented contract is now accurate, and a test pins it.

### Internal changes

- [`data_dictionary()`](https://ehrlinger.github.io/hvtiRutilities/reference/data_dictionary.md)
  is now a thin wrapper over
  [`proc_contents()`](https://ehrlinger.github.io/hvtiRutilities/reference/proc_contents.md)
  and the shared statistic engine. Its signature and output are
  unchanged, pinned by characterization tests added before the refactor.

## hvtiRutilities 1.0.1

### Breaking changes

- [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  and
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)
  are now **silent by default**. Both gained a `verbose` argument
  (default `FALSE`) that gates all informational
  [`message()`](https://rdrr.io/r/base/message.html) output: “Manifest
  entry added / updated” in
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md),
  and the per-entry “— SHA-256 match (n = N)” and “Manifest contains no
  dataset entries.” lines in
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md).
  Pass `verbose = TRUE` to restore the previous console output.

  This removes unconditional chatter from packages that call these
  functions in a loop (for example `hvtiRdatasets::snapshot_oracle()`,
  which called
  [`update_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/update_manifest.md)
  once per study), and brings the package in line with the CRAN policy
  against chatty
  [`message()`](https://rdrr.io/r/base/message.html)/[`cat()`](https://rdrr.io/r/base/cat.html)
  in function bodies.

  Failures are unaffected: a SHA-256 mismatch, a missing file, or a
  row-count mismatch still raises
  [`stop()`](https://rdrr.io/r/base/stop.html) (or
  [`warning()`](https://rdrr.io/r/base/warning.html) when
  `stop_on_error = FALSE`) regardless of `verbose`. The per-entry status
  text is also still returned in the `message` column of
  [`verify_manifest()`](https://ehrlinger.github.io/hvtiRutilities/reference/verify_manifest.md)’s
  data frame, so silencing the console loses no information.

  `verbose` is appended last in both signatures, so existing positional
  calls are unaffected.

### Maintenance

- Maintainer contact is now `john.ehrlinger@gmail.com`. The redundant
  `Maintainer:` field was removed from DESCRIPTION — with `Authors@R`
  present the maintainer is derived from the `cre` role, and having both
  declared different addresses.
- README: the repostatus badge now uses `https://` (the `http://` form
  301-redirected, failing `urlchecker::url_check()`).
- DESCRIPTION `Date:` refreshed to the 1.0.1 release date.

### Bug fixes

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md):
  files with no extension now produce a clear error (“Cannot determine
  file type: … has no extension”) instead of the misleading
  `Unsupported file type: '..'` message. The unsupported-extension error
  also now includes the full file path for easier diagnosis.

### Tests

- `test-read_clinical_data.R`: strengthened the tibble-coercion
  assertion from `expect_true(is.data.frame(result))` (TRUE for tibbles)
  to `expect_equal(class(result), "data.frame")` so the test actually
  protects against
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) being
  removed or bypassed.

### Documentation

- `vignettes/reproducible-seeds.qmd`: section heading “Using the Seed
  with varpro” and narrative references to the package now use the
  correct CRAN casing `varPro`; function-name references (`varpro()`,
  `unsupv.varpro()`) remain lowercase as those are the exported function
  names.

## hvtiRutilities 1.0.0.9003

### Bug fixes

- Fixed `Suggests` entry for `varPro`: package name on CRAN is `varPro`
  (camelCase), not `varpro` (lowercase). The case mismatch caused `pak`
  lockfile resolution to fail with “Can’t find package called varpro”.
  Updated the corresponding
  [`varPro::varpro()`](https://www.randomforestsrc.org/reference/varpro.html)
  call in `vignettes/reproducible-seeds.qmd` to match.

## hvtiRutilities 1.0.0.9002

### Documentation

- All vignettes migrated from R Markdown (`.Rmd`) to Quarto (`.qmd`).
  Added `quarto` to `Suggests`.

### Bug fixes

- [`read_clinical_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/read_clinical_data.md):
  CSV files are now read with `check.names = FALSE` so column names
  containing spaces, hyphens, or special characters are preserved
  exactly as written, preventing silent name mangling that could break
  downstream label lookups.

## hvtiRutilities 1.0.0.9000

### Maintenance

- Start prerelease cycle at 1.0.0.9000.

## hvtiRutilities 0.4.1

### Maintenance

- Bumped package metadata for the upcoming release cycle.

## hvtiRutilities 0.1.4

### New Features

- Added
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md):
  generates a synthetic cardiac surgery survival cohort with 22 clinical
  variables, Weibull-distributed survival times, reoperation outcome,
  and variable labels

### Bug Fixes

- Fixed
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  silently corrupting Date, POSIXct, and POSIXlt columns that had
  exactly 2 unique values (they were converted to logical)
- Fixed
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  incorrectly converting constant columns (1 unique value) to logical;
  binary detection now requires exactly 2 unique values
- Fixed
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  producing a cryptic “missing value where TRUE/FALSE needed” error when
  `factor_size = NaN`
- Fixed
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  giving a misleading “not found in dataset” error when `skip_vars` was
  not a character vector
- Fixed
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  producing `NaN` in `iv_reop` for patients with very short follow-up
  times
- Fixed
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  permanently altering the global RNG state; the session’s RNG is now
  saved and restored on exit

### Improvements

- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  now validates all inputs before doing any work, so errors are raised
  immediately with clear messages
- [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  input validation now explicitly checks that `dataset` is a data.frame,
  `skip_vars` is a character vector, and `factor_size` is not NaN
- [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  now uses
  [`labelled::var_label()`](https://larmarange.github.io/labelled/reference/var_label.html)
  consistently to attach labels instead of
  [`attr()`](https://rdrr.io/r/base/attr.html) directly
- Removed leftover `if (interactive())` development block from
  `generate_survival_data.R`
- Added new vignette `survival-data` demonstrating
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  and its integration with
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  and
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)

### Tests

- Added 27 tests for
  [`generate_survival_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/generate_survival_data.md)
  covering structure, column types, outcome validity, reproducibility,
  RNG side-effect safety, and variable labels
- Updated POSIXct test to verify preservation without `skip_vars` (the
  previous test only verified the `skip_vars` workaround)
- Strengthened idempotency test to assert full value equality across
  sequential conversions, not just column class equality
- Updated `skip_vars` type-error test to match the improved error
  message

## hvtiRutilities 0.1.3

### Bug Fixes

- Fixed critical bug in
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  where
  [`dplyr::na_if()`](https://dplyr.tidyverse.org/reference/na_if.html)
  was called with a vector instead of scalar values
- Fixed bug where character columns with 2 unique values were
  incorrectly converted to logical (returning all NAs)
- Fixed bug in
  [`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)
  where [`sample.int()`](https://rdrr.io/r/base/sample.html) parameters
  were reversed, causing errors for small sample sizes
- Fixed column order preservation bug in
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  when using `skip_vars` - columns now maintain original order
- Fixed silent parameter mutation bug where `factor_size > 50` was
  changed to 20 without user consent - now errors instead

### Improvements

- Removed unused `lubridate` dependency that was never actually used in
  the package
- Removed inappropriate use of
  [`invisible()`](https://rdrr.io/r/base/invisible.html) from
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  and
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  functions
- Implemented
  [`hvtiRutilities.news()`](https://ehrlinger.github.io/hvtiRutilities/reference/hvtiRutilities.news.md)
  function that was referenced but didn’t exist
- Completely rewrote test suite with modern testthat 3 syntax (removed
  deprecated `context()` calls)
- Expanded test coverage from 24 tests to 75 comprehensive tests
- Added proper examples to
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  documentation with `@examples` tag
- Improved error messages for better clarity and consistency
- Changed `== TRUE` comparisons to simpler boolean checks

### Documentation

- Complete rewrite of README.md with actual package description and
  usage examples
- Fixed
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md)
  documentation (was incomplete sentence, wrong return type)
- Improved
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md)
  documentation with clearer parameter descriptions
- Added comprehensive usage examples for all main functions

## hvtiRutilities 0.1.2

- Internal development version

## hvtiRutilities 0.1.1

- Internal development version

## hvtiRutilities 0.1.0

- Initial release
- Core functions:
  [`r_data_types()`](https://ehrlinger.github.io/hvtiRutilities/reference/r_data_types.md),
  [`label_map()`](https://ehrlinger.github.io/hvtiRutilities/reference/label_map.md),
  [`sample_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/sample_data.md)
