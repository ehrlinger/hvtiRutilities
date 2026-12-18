# Set up study identity and directories

The usual entry point is
[`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html).
Creates the numbered directory structure for a new study and writes an
identity-only `_study.yml`. With `adopt = TRUE`, an existing study keeps
its legacy or numbered directory layout and every existing
initialization file.

Data are deliberately not required. Call
[`register_data()`](https://ehrlinger.github.io/hvtiRutilities/reference/register_data.md)
after the default or a named dataset exists.

When the root holds no `.Rproj` file, one named for the root directory
is written, so that opening the project and
[`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
agree on the study root. An existing project is kept, with one change:
where it leaves `RestoreWorkspace` or `SaveWorkspace` at `Default`, or
leaves them out, so that they follow the user's global RStudio setting,
they are set to `No`. The files changed are named in the
`"rproj_workspace"` attribute. An explicit `Yes` is kept. A project file
that is a symbolic link is left alone, with a message, and a directory
named like one is skipped.

`.renvignore` ignores outputs (reports, figures, saved estimates, data)
by extension, so renv still reads every job, wherever it sits. An
existing `.renvignore` gains the lines it lacks and keeps its own. The
one exception is the folder lines this function used to write
(`datasets/`, `graphs/`, `documents/`, `estimates/` and their numbered
forms), which hid the jobs scaffolded into those folders: they are
removed, and named in the `"renvignore_removed"` attribute. One of them
typed by hand is removed too.

With `cleanup = TRUE`, the template copies a legacy study carries are
deleted before anything else reads the study, anywhere in it: every file
whose name starts with `tp.`, every `binder.summaries.doc`, every
`config.fixtemplates`, in any case (`TP.HAZARD.SAS` and
`CONFIG.FIXTEMPLATES` too), and every other file whose name and exact
content match a file in the template corpus at `template_dir`. A study's
own file that shares a name with a corpus file but differs from it (an
edited `references.bib`, say) is kept, as are `.renvignore` and
`.gitignore`. These files are copied in when a study is created, months
before any analysis, and the corpus they came from is kept centrally, so
no backup is made. A folder the deletions leave holding nothing (desktop
litter such as `Thumbs.db` aside) is removed, whatever its name, as is
an empty `templates` or `old_RF_templates*` folder; a folder still
holding other files stays, as does one holding any folder the cleanup
did not empty, and a top-level study folder is never removed. Symbolic
links are neither followed nor deleted, and folders named `.git`,
`.checkpoint` or `renv` are never entered, at any depth. The root and
`template_dir` must not overlap. A file or folder that cannot be deleted
is warned about and listed in the `"cleanup"` attribute's `left`; setup
goes on. With no template corpus at `template_dir`, cleanup is skipped
with a warning.

With `renv = TRUE`, the study's `renv` environment is set up after any
cleanup, in a separate R process. A complete environment is kept: a
`renv/` folder holding `activate.R`, a `.Rprofile` that sources it, and
a `renv.lock` that parses as a lockfile. One interrupted after
initialization (no lockfile yet) is resumed at the snapshot. A sound
`renv.lock` whose `renv/activate.R` or `.Rprofile` line is missing is
repaired with
[`renv::activate()`](https://rstudio.github.io/renv/reference/activate.html),
which leaves the lock unchanged. Every package the lock records is
declared in `DESCRIPTION` first, so the next snapshot keeps them, and a
lock recorded under another R major.minor still needs
`r_upgrade = TRUE`. A lock is sound only with an R version that parses
as at least major.minor, and a `Packages` object whose every record
gives its own name as `Package`, a `Version` and a `Source`. Any other
partial or invalid environment stops with an error. Otherwise the study
`DESCRIPTION` is written (see
[`study_declare()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_declare.md)),
`renv::init(bare = TRUE)` creates the environment, and the project is
loaded and snapshotted explicitly in explicit mode, so `renv.lock` comes
from the `DESCRIPTION` and not from a scan of the study's code. The
study's `renv` does not use a per-user package cache (`use.cache` is
`FALSE` in `renv/settings.json`), because the library is shared by the
team and links into one person's cache that others cannot read break
their installs. The renv package must be installed.

## Usage

``` r
study_setup(
  root = NULL,
  study,
  study_tracker_id = NULL,
  umbrella = NULL,
  owner = NULL,
  irb_number = NULL,
  cvir_no = NULL,
  study_creation_date = NULL,
  adopt = FALSE,
  identity_source = c("tracker", "manual"),
  cleanup = adopt,
  renv = TRUE,
  template_dir = "/programs/development/template",
  r_upgrade = FALSE,
  derived_from = NULL
)
```

## Arguments

- root:

  Character. Study root to create or adopt. When omitted, the study
  enclosing the working directory (found as
  [`study_root()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_root.md)
  finds it) is used. Outside a study there is no default:
  `study_setup()` stops and writes nothing, so a new study always names
  its directory. Use `root = "."` with `adopt = TRUE` to set up the
  current folder.

- study:

  Character(1). Study title.

- study_tracker_id:

  The Study Tracker ID, an integer. Give this or `derived_from`, not
  both.

- umbrella, owner, irb_number, cvir_no:

  Optional identity values.

- study_creation_date:

  Optional Study Tracker creation date.

- adopt:

  Logical. Permit additive setup in an existing root. When the root
  already holds a `_study.yml` for the same Study Tracker ID and the
  session is interactive, `study_setup()` asks whether to adopt it
  instead of stopping.

- identity_source:

  Character(1). Where the identity values came from: `"tracker"` (the
  default), for a Study Tracker record, or `"manual"`, for values typed
  by hand while the Tracker was unavailable. A new `_study.yml` records
  it as `identity_source`, with `identity_verified` set to `TRUE` for
  `"tracker"` and `FALSE` for `"manual"`. An existing `_study.yml` is
  not rewritten, so adoption keeps the recorded source.

- cleanup:

  Logical. Delete the study's `tp.*` template copies,
  `binder.summaries.doc` and `config.fixtemplates`, and remove the
  template folders they leave empty. See Details. Defaults to `adopt`:
  adopting a study cleans it, including an adoption accepted at the
  prompt. Pass `FALSE` to adopt without cleaning.

- renv:

  Logical. Initialize and snapshot the study's `renv` environment. See
  Details. A sound `renv.lock` missing its `renv/activate.R` or
  `.Rprofile` line is repaired with
  [`renv::activate()`](https://rstudio.github.io/renv/reference/activate.html),
  which leaves the lock unchanged, after declaring its packages and
  checking its R version against `r_upgrade`. Defaults to `TRUE`. Called
  with `TRUE` from anywhere but
  [`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html),
  `study_setup()` hands the same call over to
  [`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html),
  which installs hvtiR and the family packages into the study's renv
  library and records them in `renv.lock`; with hvtiR not installed, or
  older than 1.3.8, it stops before writing anything. The hand-off
  passes `upgrade = FALSE` and `workspace_prefs = FALSE`: versions
  `renv.lock` already pins do not move (a pin the family would move
  stops the run, lock unchanged), and RStudio preferences are left
  alone. Call
  [`hvtiR::setup()`](https://ehrlinger.github.io/hvtiR/reference/setup.html)
  itself to move pins or set the preferences. Pass `FALSE` for a study
  without renv; test suites that build temporary studies should too.

- template_dir:

  Character(1). The template corpus studies were copied from, read when
  `cleanup = TRUE`. When it does not exist, setup warns, sets the study
  up without cleaning, and reports the skip in the `"cleanup"`
  attribute.

- r_upgrade:

  Logical(1). Leave `FALSE`. The renv snapshot is refused from an R
  whose major.minor differs from the R recorded in the study's
  `renv.lock` (see
  [`guard_snapshot()`](https://ehrlinger.github.io/hvtiRutilities/reference/guard_snapshot.md)),
  because it would rewrite the lock's R and drop packages. Set `TRUE`
  only when you are deliberately moving the study to this session's R.

- derived_from:

  For an exploration of a registered study that has no Study Tracker
  record of its own: the parent's Study Tracker ID. The study gets a
  `provisional_id` and checkpoints locally until
  [`study_promote()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_promote.md)
  gives it its own ID.

## Value

An object of class `"study_status"`, returned visibly. With
`cleanup = TRUE` it carries a `"cleanup"` attribute, a list of `status`
(exactly `"done"` or `"skipped"`), `reason` (`NULL` when `status` is
`"done"`), the `deleted` files, the `removed_dirs` folders and the
`left` files and folders cleanup could not remove, all relative to the
root. With `renv = TRUE` it carries a `"renv"` attribute,
`"initialized"`, `"retained"` or `"repaired"`. It always carries a
`"renvignore_removed"` attribute: the retired folder lines removed from
an existing `.renvignore`, `character(0)` when there were none; and a
`"rproj_workspace"` attribute: the existing `.Rproj` files whose
`.RData` restore or save was set to `No`, `character(0)` when none was.

## See also

[`study_status()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_status.md),
[`study_config()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_config.md),
[`study_dir()`](https://ehrlinger.github.io/hvtiRutilities/reference/study_dir.md)

## Examples

``` r
root <- file.path(tempdir(), "study-setup-example")
study_setup(root, study = "Example", study_tracker_id = 1L, renv = FALSE)
#> Study: /tmp/RtmpF3e34v/study-setup-example
#> 
#> [x] _study.yml — study: Example
#> [ ] renv.lock — no renv.lock; set the study up with hvtiR::setup(study = "Example", study_tracker_id = 1L, root = "/tmp/RtmpF3e34v/study-setup-example", adopt = TRUE), run with no project open, not renv::init(). Adopting deletes tp.* files: see hvtiR's "Start here" first
#> [ ] manifest.yaml — no manifest.yaml; register_data() creates it
#> [ ] dataset — no default dataset registered; run register_data()
#> [ ] provenance — no .qmd/.Rmd sources found; 0 sidecars
#> 
#> 0 .R  |  0 .qmd/.Rmd  |  0 .sas  |  0 provenance sidecars
list.files(root)
#> [1] "00_datasets"               "10_descriptive"           
#> [3] "20_distributions"          "30_analyses"              
#> [5] "40_graphs"                 "50_documents"             
#> [7] "90_estimates"              "_study.yml"               
#> [9] "study-setup-example.Rproj"

# Running it again on an existing study needs adopt = TRUE; nothing that
# exists is overwritten.
invisible(study_setup(root, study = "Example", study_tracker_id = 1L,
                      adopt = TRUE, renv = FALSE, cleanup = FALSE))

# cleanup = TRUE deletes the template copies a legacy study carries: tp.*
# files, and files identical to one in the template corpus.
corpus <- file.path(tempdir(), "template-corpus")
dir.create(corpus)
writeLines("# template", file.path(corpus, "readme.R"))
invisible(file.copy(file.path(corpus, "readme.R"),
                    file.path(root, "30_analyses")))
writeLines("# template", file.path(root, "30_analyses", "tp.hazard.R"))
done <- study_setup(root, study = "Example", study_tracker_id = 1L,
                    adopt = TRUE, cleanup = TRUE, renv = FALSE,
                    template_dir = corpus)
attr(done, "cleanup")
#> $status
#> [1] "done"
#> 
#> $reason
#> NULL
#> 
#> $deleted
#> [1] "30_analyses/readme.R"    "30_analyses/tp.hazard.R"
#> 
#> $removed_dirs
#> character(0)
#> 
#> $left
#> character(0)
#> 

unlink(c(root, corpus), recursive = TRUE)
```
