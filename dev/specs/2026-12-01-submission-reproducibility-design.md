# Reproducible at submission: verify, then freeze

**Status:** approved, 2026-12-01. John adopted the recommendation on every
decision under **Decisions**; each is marked **(decided)**. Amended the same
day: a `revision_requested` thaw (decision 13) and `study_restore()` built now
(section 4.4, decisions 8 and 14). Amended again the same day: the submitted
manuscript is checked for at each submission, by hash under D9 of the
checkpoint design, never committed (section 2, decision 15). Section 5 still
needs its own design.

Most of this lands in `hvtiRutilities`. `hvtiR` carries the package-side guard
and one `doctor()` line (section 4.3); its `dev/specs/README.md` points here.

## The goal

When a study submits a manuscript, the numbers in it must be reproducible:
the same code, run on the same packages and the same data, gives the same
results, and the family can show that. "Complete" means four layers:

1. **Record** what the submission depends on.
2. **Verify**, at submission, that the outputs in the manuscript came from
   what was recorded.
3. **Freeze** it, so nothing moves afterwards without a recorded decision.
4. **Prove** it, on demand, by regenerating the outputs in a clean
   environment.

## What exists

Measured on `main`: hvtiRutilities 1.5.29 (`14e4159`), hvtiR 1.3.12
(`db85b4c`).

| Layer | Exists | Missing |
|---|---|---|
| Record: code | `study_checkpoint()` commits an allow-listed snapshot to `.checkpoint/repo/` and tags it (`R/checkpoint_select.R`) | |
| Record: packages | the snapshot commits `renv.lock`; `CHECKPOINT.yml` records its sha256 and the installed hvtiR family versions (`R/checkpoint_meta.R`) | whether the installed library matches `renv.lock` |
| Record: data | the snapshot commits `manifest.yaml`; `CHECKPOINT.yml` records its sha256 and `verify_manifest()`'s verdict per dataset. Each dataset version is a dated parquet with its sha256; earlier versions move to `_archive/` and nothing deletes them (`R/registered_versions.R`) | |
| Record: environment | `R.version.string` and `R.version$platform` | OS release, BLAS/LAPACK, system libraries, configured repositories |
| Record: outputs | render commits and render records tie each published output's sha256 to the commit of the code that drew it (`R/study_render_commit.R`; hvtiR `dev/specs/2026-10-29-figure-provenance-design.md`). The render's provenance records the `renv.lock` hash, the input data hashes, the seed and `RNGkind()` (`R/provenance.R`) | |
| Verify | | **everything.** No check joins the render records to the checkpoint. A figure drawn under last month's data or lockfile goes into a `manuscript_submitted` checkpoint without comment |
| Freeze | `hvtiR::setup(upgrade = FALSE)`, "for a study in revision, whose versions must not move", if the analyst remembers it | **everything else.** `hvtiR::update()` and `install()` move members to GitHub `main`; `update_manifest()` registers a rebuilt source as the current version, and "jobs read the new version from then on". None says the study was submitted |
| Prove | the parts: `renv::restore()`, `.authoritative_path()` reading a version a restored `manifest.yaml` names from `_archive/`, `compare_datasets()` with the parity tolerances | nothing assembles them |

The figure-provenance design anticipated layer 2: "A later checkpoint
verification (separate work) can flag figures whose commit is not the job's
latest." This is that work.

## What this is not

- **Not a new freeze action.** The checkpoint is the freeze point. A separate
  `freeze()` would duplicate it with less.
- **Not reproducibility in hvtiR.** The 2026-09-01 decision stands
  (hvtiR `dev/specs/2026-09-01-snapshot-restore-design.md`): it belongs to renv
  and the study layer. hvtiR only stops undoing what they recorded.
- **Not a lock on the library or the share.** `renv::update()`,
  `install.packages()`, and files deleted from `_archive/` by hand cannot be
  stopped from R. They are detected (sections 4.3 and 2), not prevented.
- **Not `90_estimates/`.** Model fits are derived. The checkpoint excludes them
  by design, and a rerun rebuilds them.

## Design

### 1. Which checkpoints freeze

The state is decided by **transition events only**: the latest event that
either freezes or thaws, **latest by the date it happened, not by its place in
the log**. The date is `occurred_at` for a checkpoint, `closed_at` for a
closure and `reopened_at` for a reopening; events on the same date fall back
to log order. Checkpoints are routinely recorded after the fact, and not
always in order: on 2026-12-01 ST1370 recorded `manuscript_published`
(2026-06-12) and then `manuscript_accepted` (2026-05-26). By log order the
acceptance would govern, and a backfilled thaw logged after a freeze would
thaw a study that is in fact frozen. Every other kind is ignored, so a later
`abstract_submitted`, or an automatic `data_received` or `analysis_started`,
cannot thaw a submitted study by becoming the latest entry. Abandoned entries
are ignored too, as `study_status()` ignores them. A study with no transition
event is not frozen.

The **freezing** events are

- the checkpoint kinds `manuscript_submitted`, `revision_submitted`,
  `manuscript_accepted`, `manuscript_published`;
- a closure with outcome `published`;

and the **thawing** events are

- `revision_requested`: the reviews are back and revision work starts. The
  analyst updates packages and data freely, and `revision_submitted` freezes
  the study again at the revised state, with its own audit (decision 13);
- `manuscript_rejected`: the analyst may update before resubmitting
  elsewhere, and the resubmission checkpoints again;
- `study_reopen()`.

The same freezing kinds trigger the verification in section 2. A revision
cycle is therefore `manuscript_submitted` (frozen, audited) →
`revision_requested` (thawed) → `revision_submitted` (frozen, audited), and
every frozen state stays recoverable through section 4.4.

A closure with any other outcome (`not_published`, `superseded`,
`abandoned`) is not a transition: it leaves the state as it was.

The kinds come from the administrator-owned Study Tracker table, which can add
kinds. A kind hvtiRutilities does not know is not a transition: it neither
freezes, thaws nor verifies, so a new row there cannot stop, or release,
every study at once.

The word is "frozen", not "held": `held` already names the checkpoint lock in
`R/study_checkpoint.R`.

### 2. Verify at submission

`study_checkpoint()` on a freezing kind runs a submission audit **inside the
snapshot, before the commit and tag**, so the verdict is part of the tagged
`CHECKPOINT.yml` that `study_freeze_state()` reads. Today `.cp_snapshot()`
runs `.cp_sync_tree()`, then `.cp_write_meta()`, then `.cp_commit_tag()`
(`R/study_checkpoint.R`). The audit runs between the first two, under the
checkpoint lock, and its result is passed to `.cp_write_meta()`, which writes
it as `submission_audit`. A verdict written after the commit would change the
working tree but not the tagged file, and the tag is the record.

The audit needs no commit of its own to compare against. The files being
snapshotted are already selected and synced, and `.cp_write_meta()` already
hashes each one (`meta$files`), so "the checkpoint's snapshot" below means
those files and hashes. It reads only local state, as `study_status()` does,
and the render records it reads are already in `.checkpoint/repo`. A failure
inside the audit records `submission_audit: {verdict: error, reason: ...}`
and lets the checkpoint proceed, for the same reason the verdict never
blocks (decision 9).

For each audited output (decision 10 says which), from its latest render
record:

| check | passes when |
|---|---|
| `code` | the job file, and the shared code it sources (decision 11), are byte-identical between the record's commit and the checkpoint's snapshot |
| `packages` | the record's `renv_lock` sha256 equals the checkpoint's |
| `data` | every input in the record's provenance names the sha256 the checkpoint's `manifest.yaml` records as that dataset's current version |
| `unchanged` | the output on disk still has the sha256 the record gives; it was not edited after the render |
| `recorded` | the output has a render record at all; an output with none is reported as `unrecorded` |

Two study-wide checks join them:

| check | passes when |
|---|---|
| `library` | every package `renv.lock` pins is installed at the pinned version (`RemoteSha` for GitHub packages) |
| `data_present` | every current dataset version the manifest names exists and matches its sha256 (`verify_manifest()`'s existing verdict) |
| `manuscript` | at `manuscript_submitted` and `revision_submitted` only: the checkpoint's `documents:` lists a file under `50_documents/submitted/*/manuscript/` (legacy `documents/submitted/*/manuscript/`) whose sha256 is not in the previous submission checkpoint's `documents:`; reported as `no_manuscript` otherwise |

#### The submitted manuscript

Each round goes in its own folder, `50_documents/submitted/<date sent>/`,
filled before the checkpoint is taken, with two subfolders:

| subfolder | holds |
|---|---|
| `manuscript/` | the manuscript as sent, in whatever form it went (`.docx`, `.pdf`, a rendered or source `.qmd`), and its supplements |
| `correspondence/` | the cover letter, and on a revision the response to reviewers |

Nothing under `submitted/` is ever committed. D9 of the checkpoint design
already keeps every file in `50_documents/` out of the repository **except
`.qmd` and `.bib`**, which it commits as document sources. That exception
does not reach `submitted/`: the selector treats every file there, whatever
its extension, as a D9 document, recorded in `documents:` by path, size and
sha256 and never committed. Without that rule a manuscript submitted as a
`.qmd` would enter the repository, and the `manuscript` check, which reads
`documents:`, would not see it. The working `.qmd` and `.bib` elsewhere in
`50_documents/` are committed as before. The reason is D9's own: a submitted
document or a supplement can carry participant-level detail that no
extension rule detects. The tag still binds the submission to the exact files
sent.

The `manuscript` check turns that record into a habit. It asks for a file in
a `manuscript/` subfolder that the previous submission checkpoint did not
already record, so a revision taken with only the first round's manuscript in
place is reported, not silently accepted, and so is one where only a new
response letter was filed: `correspondence/` never satisfies the check. Like every check it records and does not
block (decision 9). Earlier rounds stay in their dated folders: the tag holds
their hashes, and only the share holds the files, so getting one back depends
on the share's retention (issue #155), exactly as D9 already does for every
document.

The verdict is `verified` when every check passes, otherwise `unverified`, with
each failing output and check listed. `study_status()` shows it on the
`checkpoints` row ("manuscript_submitted-2, unverified: 3 figures drawn under
an older manifest").

The audit **records; it does not block** (decision 9). The checkpoint
records a real event: the manuscript was submitted whether or not the audit
passes, and refusing to record it would lose the snapshot when it matters
most. An unverified submission is fixed by re-rendering and taking a
`revision_submitted` checkpoint, or knowingly accepted, but never silently.

### 3. Record the environment

`CHECKPOINT.yml` gains an `environment` block, a few lines in
`.cp_write_meta()`:

- `os`: `utils::osVersion`
- `blas`, `lapack`: `extSoftVersion()[["BLAS"]]`, `La_library()`, `La_version()`
- `system`: the rest of `extSoftVersion()` (PCRE, ICU, zlib and the like)
- `repos`: `getOption("repos")`, so a restore knows where CRAN packages came
  from and whether that was a dated snapshot

These are what a numeric difference after a server rebuild traces back to.
The arrow C++20 failure on lri (2026-10-27) was a system-library difference
nothing in the study recorded.

### 4. Freeze after submission

#### 4.1 The state

A new export, `study_freeze_state(root = study_root())`, read-only and with no
network access:

| field | meaning |
|---|---|
| `frozen` | `TRUE`, `FALSE`, or `NA` when the state cannot be read |
| `kind`, `tag`, `occurred_at` | the latest transition event (section 1), freezing or thawing, or `NULL` |
| `lock_recorded`, `lock_current` | `renv.lock` sha256 in the freezing event's tagged `CHECKPOINT.yml`, and now |
| `manifest_recorded`, `manifest_current` | the same for `manifest.yaml` |
| `verdict` | that checkpoint's `submission_audit` verdict |
| `reason` | for `NA`, why |

It reads `.checkpoint/log.yml`, sorts the transition events of section 1 by
event date (log order breaking ties), folds them, and reads `CHECKPOINT.yml` from the freezing event's tag with
`git show <tag>:CHECKPOINT.yml`, never from the working tree, whose copy the
next snapshot overwrites. The format stays hvtiRutilities' own. A study with no `.checkpoint/` is `frozen = FALSE`,
silently, so an unchecked study behaves as it does today.

#### 4.2 Data (hvtiRutilities)

In a frozen study:

- `update_manifest()` stops before registering a new version of any dataset.
  The message names the checkpoint and the datasets whose source changed.
- `register_data()` stops when it would replace the current version of a
  dataset already in the manifest. A new, distinctly named dataset changes
  nothing the submission read, and passes (decision 6).

Both take the override (`after_submission`, decision 1). A version registered past it is
recorded in `manifest.yaml` with the checkpoint it moved past, so the next
checkpoint shows the move was deliberate. Legitimate cases exist: a reviewer
asks for longer follow-up and an extended extract arrives. The guard makes
that a decision rather than a side effect of rerunning a build.

#### 4.3 Packages (hvtiR)

`hvtiR::update()` and `install()`, and `setup()` with `upgrade = TRUE` on an
existing study, stop before installing anything. `setup(upgrade = FALSE)`
restores the lockfile without moving a pin, so it passes.

```
✖ ST-1234 was checkpointed as manuscript_submitted-2 on 2026-11-18, so its
  package versions are frozen and nothing was installed.
ℹ To put back the submitted versions, run hvtiR::setup(..., upgrade = FALSE).
ℹ To move them on purpose, run update(after_submission = TRUE), then take a
  revision_submitted checkpoint when the revision goes out.
```

The override is its own argument. `force` already means "overwrite a loaded
namespace", and one `TRUE` must not bypass two unrelated guards.

**The bootstrap problem.** hvtiR reaches hvtiRutilities through
`utilities_fn()`, which *installs* hvtiRutilities into the study's library when
it is below `UTILITIES_FLOOR`. Raising the floor for `study_freeze_state()`
would make the guard's first act an install into the frozen study. So the
guard looks the function up in the installed hvtiRutilities without
installing, and `UTILITIES_FLOOR` does not move. When the function is missing
and the study has `.checkpoint/`, see decision 2.

`hvtiR::doctor()` gains a line for a frozen study: lockfile and manifest
unchanged since the checkpoint, or a warning naming what changed and the tag
to compare against. This catches the routes the guard cannot stop.

#### 4.4 Going back: `study_restore()`

Freezing protects the submitted state; the analyst also needs to get back to
it, for example when a reviewer asks about the original analysis after
revision work has moved the study on. Everything needed is already kept: the
tag holds the code, `renv.lock` and `manifest.yaml`; GitHub members are pinned
by `RemoteSha` on a `main` that no family repository can force-push; and
`.authoritative_path()` reads a version that a restored `manifest.yaml` names
from `_archive/`, checked by hash. What is missing is the assembly, today a
`git show` per file and a manual `renv::restore()`.

A new export, `study_restore(tag, to, root = study_root())`:

1. **Into a separate folder, never in place** (decision 14). `to` must not
   exist. The live study, and any revision work in it, is untouched, so the
   submitted and revised analyses can run side by side.
2. Writes the tag's snapshot into `to`: code, `renv.lock`, `renv/activate.R`,
   `.Rprofile`, `manifest.yaml`, `_study.yml`.
3. Points the copy's datasets at the **original** study's datasets folder.
   No data is copied: the copy reads the same files, by the same recorded
   hashes, from the original's `_archive/`. The mechanism (a path field in
   `_study.yml` or a link) is an implementation question for the plan;
   `study_dir("datasets")` is the seam.
4. Marks the copy in `_study.yml` with `restored_from: {study, tag}`. A
   restored copy is permanently frozen, takes no checkpoints, and delivers
   nothing, so it can never file under the parent's Study Tracker record.
5. Does **not** install packages. It prints the `renv::restore()` command to
   run in the copy on lri, because a restore is a job and runs on the server,
   never from the Mac against a study share.

`study_restore()` reads only `.checkpoint/repo` and needs no network. It
stops, naming the file, when the tag is unknown or a data version the tag's
manifest names is missing from both the datasets folder and `_archive/`.

### 5. Prove it (outline; its own design)

A reproduce job, run on demand on lri, never on the Mac:

1. A scratch folder under `/studies/general/_development`.
2. `study_restore(tag, to = <scratch>)` (section 4.4).
3. `renv::restore()` in the copy, into its own library.
4. `read_built()` there reads the submitted versions from `_archive/`, each
   verified by hash.
5. Render each audited job.
6. Compare: tables and estimates with `compare_datasets()` and the parity
   tolerances; figures by the data behind them, because PNG and PDF bytes
   differ across font and device versions.

The result is a report and a checkpoint attribute (`reproduced: <date>`). This
section fixes the shape only. Step 6's comparison rules and the cost of a full
restore need their own design (decision 12).

## Team adoption

This design adds safety by adding machinery, and machinery the team does not
understand gets bypassed with the override. So the documentation is part of
the deliverable, not a follow-up: **nothing in this design ships until the
lifecycle vignette below ships with it.**

### What the analyst has to learn

The surface is kept deliberately small. Everything else happens inside
commands the team already runs.

| new to learn | when |
|---|---|
| take the checkpoint at each manuscript event, which they already do | submitted, revision requested, revision submitted, accepted, published |
| read the audit verdict `study_checkpoint()` prints | at each submission |
| put the manuscript as sent in `50_documents/submitted/<date sent>/manuscript/`, and any cover or response letter in `.../correspondence/` | before each submission checkpoint |
| `after_submission = TRUE` | only to move a frozen study on purpose |
| `study_restore(tag, to)` | to get the submitted state back |
| `setup(derived_from =, from =, tag =)` | to fork a new analysis from a published one (hvtiR exploratory design, amendment of 2026-12-01) |

### The vignette

A new hvtiRutilities vignette, `vignette("study-lifecycle")`. Today no
vignette in hvtiRutilities mentions checkpoints; only hvtiR's
`vignette("start-here")` does. One page, following one study from setup to
a fork:

1. **A table of states:** for open, frozen and thawed, what each installing
   and registering command does, and which checkpoint moves the study between
   them.
2. **The revision cycle as a worked example:** file the manuscript in
   `50_documents/submitted/<date sent>/manuscript/`, submit, read the audit,
   reviews come back, thaw, revise, file the revised manuscript in a new
   dated `manuscript/` and the response letter in its `correspondence/`,
   resubmit. Say why the files are hashed and not committed (D9), and what
   must not go there: supplements listing patients.
3. **Going back:** `study_restore()` into a separate folder, and the
   `renv::restore()` it prints, run on lri.
4. **Forking from a published study,** with the ST935 clustering work as the
   motivating case, described without patient detail.
5. **What it does not protect:** data deleted from `_archive/` by hand, and
   `renv::update()` or `install.packages()` run directly; `doctor()` reports
   the second, only the share's retention rule prevents the first.

hvtiR's `vignette("start-here")` links to it from its checkpoint paragraph.
The prose follows the house voice: written for the analyst who has to use
it, not for the person who designed it.

### Messages that teach

Every stop this design adds names three things: what is frozen and since which
checkpoint, how to get the submitted state back, and how to move on purpose.
The example in section 4.3 is the pattern. A message that only says "frozen"
sends the analyst to the override without telling them what they are
overriding.

## Decisions

All fifteen decided 2026-12-01, each as recommended; 13 and 14, and the reversal of 8, came in the same-day amendment, and 15 in the second. The alternatives are kept
because the reasons are harder to recover than the choice.

1. **The override is `after_submission = FALSE`** **(decided)**, the same name
   in hvtiR and hvtiRutilities, because it names the fact the analyst knows.
2. **A checkpointed study whose hvtiRutilities predates
   `study_freeze_state()` fails closed** **(decided)**: hvtiR stops and names
   the override. Rejected: failing open with a warning, and hvtiR reading
   `.checkpoint/log.yml` itself, which would take on hvtiRutilities' storage
   format and a `yaml` dependency. Checkpoints arrived in November 2026, so
   few studies are affected, and a stop that names the override costs one
   rerun.
3. **`frozen = NA` fails closed too** **(decided)**, for the same reason: a git
   failure or an unreadable tag is not evidence the study is open.
4. **`abstract_submitted` neither freezes nor verifies** **(decided)**.
   Abstracts are rarely rerun, and freezing them would stop most active
   studies for most of their life.
5. **`install()` is guarded** **(decided)**. It installs every member, so it
   moves versions as `update()` does.
6. **Registering a new, distinctly named dataset in a frozen study passes**
   **(decided)**. It changes nothing the submission read.
7. **`_archive/` keeps today's protection, the hash check** **(decided)**. A
   share-level retention rule on `_archive/` is raised separately with whoever
   owns the share, because only it survives a user with write access.
   Rejected: `Sys.chmod()` at a freezing checkpoint, which a group-writable
   share may not honour.
   Moving the study into git and Azure DevOps does not cover this: data never
   enters the study's repository (`.cp_data_ext()` and `.cp_data_dirs()` deny
   it, and no PHI goes in a repo). That work will protect the record of which
   version was submitted and its hash, so a deletion is provable; only the
   retention rule, or a governed data store, makes it recoverable.
8. **The restore helper is built in this round, as `study_restore()`
   (section 4.4)** **(decided, amended 2026-12-01)**. Originally deferred to
   section 5; reversed because going back to a submitted state is a need of
   its own, not only a step of the reproduce job.
9. **An unverified audit does not block the checkpoint** **(decided)**. It is
   recorded in `CHECKPOINT.yml` and shown by `study_status()`; the record of
   a real event is never refused.
10. **The audit covers the latest render of every job with a render record,
    narrowed to declared outputs when the analyst gives them** **(decided)**,
    through `attributes` or a `submission.yml`. Nothing today ties a figure to
    the `.docx` it was pasted into, so the full set is the only default that
    needs no new habit, and a declared list is the honest answer when an
    analyst knows.
11. **`code` compares the job file plus the study's shared code folders**
    **(decided)**, and lists which file differs. The job file alone misses a
    change to a helper it sources; the whole snapshot flags every figure when
    any unrelated job changes.
12. **Section 5 gets its own design, after sections 1 to 4 ship**
    **(decided)**. It is the only real proof, but it is a large piece of work
    and runs occasionally, not on every submission.
13. **`revision_requested` thaws a frozen study** **(decided 2026-12-01)**.
    It is a new row in the Study Tracker kinds table (manual, numbered,
    Manuscript task type), added by its administrator, because extension
    happens there and the thaw then reaches `CORR_STUDIES` as part of the
    study's history. hvtiRutilities ships the base row in
    `inst/checkpoint-kinds.yml` and knows the kind as thawing. Until the live
    table carries it, `after_submission = TRUE` on each command still works.
    Rejected: a hvtiRutilities-only `study_thaw()`, which would record the
    thaw nowhere the Tracker sees.
14. **`study_restore()` writes a separate folder, never the live study**
    **(decided 2026-12-01)**. Rejected: restoring in place after copying the
    current state aside, which overwrites revision work if the copy step is
    wrong and makes the two analyses impossible to run side by side.
15. **The submitted manuscript is checked for and hashed, never committed**
    **(decided 2026-12-01)**. It lives in
    `50_documents/submitted/<date sent>/manuscript/`, with letters in a
    sibling `correspondence/`. Every file under `submitted/` is a D9 document
    whatever its extension, so a `.qmd` manuscript is hashed, not committed.
    The `manuscript` audit check reports a submission checkpoint with no new
    file in a `manuscript/` subfolder. Rejected: committing the `.docx` and PDF to the study's repository,
    which would make them recoverable from Azure DevOps but reopen the PHI
    boundary D9 closed, on each analyst's judgement of what a supplement holds;
    and a `checkpoint: include:` pattern, which cannot reach them, because the
    output extensions are hard-denied.

## Testing

All through temp studies (`study_setup(renv = FALSE)`, as the `study_close()`
example does) and mocked seams. Nothing installs; nothing runs on the Mac
against a study share.

- **State:** a study checkpointed through each kind, then rejected, reopened
  and closed, asserting `frozen` after each; an unknown kind neither freezes
  nor verifies.
- **Non-transition kinds do not thaw:** `manuscript_submitted`, then
  `abstract_submitted`, then an automatic `data_received`, then an abandoned
  entry, then a closure with outcome `abandoned`: still frozen after each, and
  `tag` still names `manuscript_submitted-1`.
- **Event date, not log order:** ST1370's real sequence, `manuscript_published`
  dated 2026-06-12 logged before `manuscript_accepted` dated 2026-05-26:
  frozen, and `tag` names `manuscript_published-1`. Then a backfilled
  `revision_requested` dated before a logged-earlier `revision_submitted`:
  still frozen. Two transitions on the same date follow log order.
- **The verdict is in the tag:** after a freezing checkpoint,
  `git show <tag>:CHECKPOINT.yml` carries `submission_audit`, and
  `study_freeze_state()` reports it after the working tree's `CHECKPOINT.yml`
  is overwritten by a later snapshot. An audit that errors records
  `verdict: error` and the checkpoint is still committed and tagged.
- **Verify:** one render record per check, each made to fail on its own (an
  edited job, a changed `renv.lock`, a newer data version, an edited output,
  an output with no record), asserting the verdict names exactly that output
  and check, and that the checkpoint is still committed and tagged.
- **Manuscript:** a `manuscript_submitted` checkpoint with a `.docx` in
  `50_documents/submitted/2026-12-01/manuscript/` passes `manuscript`, and
  `git ls-tree -r <tag>` does not contain it while `documents:` carries its
  sha256. With the folder empty, the verdict names `no_manuscript` and the
  checkpoint is still tagged. A `revision_submitted` with only the first
  round's file reports `no_manuscript`; one that adds only
  `2026-12-20/correspondence/response.docx` also reports `no_manuscript`;
  adding `2026-12-20/manuscript/` with a new file passes.
  `abstract_submitted` and `manuscript_accepted` skip the check.
- **`.qmd` under `submitted/`:** `manuscript.qmd` and `refs.bib` in
  `submitted/2026-12-01/manuscript/` are absent from `git ls-tree -r <tag>`
  and present in `documents:` with their sha256, and they satisfy
  `manuscript`; a `paper.qmd` directly in `50_documents/` is still committed
  and absent from `documents:`.
- **Environment:** `CHECKPOINT.yml` carries every field in section 3.
- **Data freeze:** in a frozen study, `update_manifest()` with a changed
  source stops and leaves `manifest.yaml`, the current parquet and `_archive/`
  byte-identical; with the override it registers and records the checkpoint
  it moved past. `register_data()` of a new dataset passes; of an existing
  one, stops.
- **Recovery path:** after an overridden update, restoring the tag's
  `manifest.yaml` makes `read_built()` return the submitted version from
  `_archive/`. Section 5 depends on this, so it is pinned now.
- **Revision cycle:** `manuscript_submitted` → `revision_requested` →
  `revision_submitted`, asserting frozen, thawed, frozen; `update_manifest()`
  passes without the override only while thawed.
- **Restore:** after a revision moves the data and the lockfile,
  `study_restore(tag, to)` produces a copy whose `renv.lock` and
  `manifest.yaml` are byte-identical to the tag's, whose `read_built()`
  returns the submitted version, and whose `_study.yml` carries
  `restored_from`. The live study is byte-identical before and after. An
  existing `to`, an unknown tag, and a missing archived version each stop
  with the name. A checkpoint in the copy stops.
- **hvtiR:** `local_mocked_bindings()` over a wrapper, `freeze_state()`,
  returning each shape; for each command, `install_members()` is or is not
  called and the message names the tag. `setup(upgrade = FALSE)` passes. A
  frozen study does **not** trigger `utilities_fn()`'s install (the bootstrap
  regression test). The one-call `pak` test is unaffected.

## Release order

1. hvtiRutilities: sections 1 to 4.2, 4.4, the state export, the
   `revision_requested` base row and `vignette("study-lifecycle")`, a patch
   bump. Ask the Study Tracker
   administrator to add `revision_requested` to the live table.
2. hvtiR: section 4.3, a patch bump. Its floor on hvtiRutilities does not
   move (the bootstrap problem).
3. Section 5, after its own design.

Each step is a patch digit. Whether the set warrants a minor is John's call.
