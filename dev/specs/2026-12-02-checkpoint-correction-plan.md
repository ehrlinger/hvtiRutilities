# Correcting a delivered study checkpoint: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `study_checkpoint_correct()` and `study_checkpoint_carry()` to hvtiRutilities, so a checkpoint that was wrong (wrong ST, kind, date, note or snapshot) can be corrected after delivery without moving anything already pushed.

**Architecture:** A correction is a `type: correction` outbox entry plus an annotated `corrected-<n>` tag added to the original commit; a replacement is an ordinary checkpoint carrying `supersedes`. `study_checkpoint_correct()` routes: an entry that can still be withdrawn goes through the #330 withdrawal internals, any other gets the void route. The wrong-ST case is two calls, one per study. Design: `dev/specs/2026-12-02-checkpoint-correction-design.md` (here "the spec").

**Tech Stack:** R, git through `system2()` (the `.cp_git*()` helpers), `yaml`, `uuid`, testthat edition 3 with a local bare repository as the remote.

## Global Constraints

- History stays append-only: no force push; a pushed tag never moves or disappears. Tags are only ever **added** to pushed commits.
- A withdrawn commit never reaches the remote (decided for #330). On the withdrawal route a `"reuse"` replacement copies the original's **tree** into a new commit; it never names the withdrawn commit.
- Every writing entry point takes the checkpoint lock (`.cp_lock()`), calls `.cp_check_main()` and `.cp_reconcile()` before writing, and refreshes the lease (`.cp_lock_touch(held)`) between phases.
- The outbox is written before any git change (`state: committing`) and completed after it; a tag never exists without an entry.
- Free text (`reason`, `note`, `attributes`) triggers `.cp_free_text_notice()`.
- `study_checkpoint_correct()` never calls `.cp_sync()` before routing: `.cp_sync()` delivers pending entries first, so it would push the very checkpoint that should be withdrawn. A `corrected-<n>` number that clashes with the remote is renumbered at delivery (`.cp_renumber()`), as every numbered tag is.
- The outbox is append-only per entry id: never append a second entry with an id already in the log (`.cp_log_update()` stops on duplicates). A resumed replacement gets a fresh id.
- `devtools::test()` passes; `devtools::check()` is 0 errors, 0 warnings, 0 notes; `lintr::lint_package()` is clean at width 135; `devtools::document()` run and `man/`, `NAMESPACE` committed.
- Every new export goes in `_pkgdown.yml` under **Study Checkpoints** (pkgdown errors otherwise).
- Roxygen is markdown. No em dashes in prose. No PHI and no real study paths in examples or tests; use ST numbers 1267, 1001, 1002.
- Versioning: do not touch `Version:` or `NEWS.md`. The entry goes in `news/feat-checkpoint-correct.md` (branch `feat/checkpoint-correct`).
- Git: work on `feat/checkpoint-correct`, open a PR, never push to `main`.

## Spec amendments this plan makes

Task 8 writes these into the spec, so spec and code agree:

1. **Order on the void route** (spec §5.1 step 3): the `corrected-<n>` tag is written **before** the replacement, and each is its own committing transaction. A crash in between leaves the original voided with no replacement, which is safe (never two live records), rather than a live replacement whose original is not voided.
2. **Resume** (spec §3.1 refusals, §6.1 last paragraph): an entry that is corrected or withdrawn, carries `replaced_by`, and whose replacement is missing or `abandoned`, is not refused. Calling `study_checkpoint_correct()` again with the same arguments records the replacement only. This replaces "record the right checkpoint with `study_checkpoint()`".
3. **Withdrawal route records `replaced_by` and `moved_to`** on the withdrawn entry (`replaced_by` is needed by the resume rule, `moved_to` by `study_checkpoint_carry()`), and writes no correction entry (the withdrawn entry's `delivery.reason` is the trail). `study_checkpoint_carry()` accepts either a committed correction with `moved_to` equal to its ST, or the original itself withdrawn with that `moved_to`. A checkpoint filed in the wrong study before it had a remote, the ST1319 case, takes the second form.
4. **Reconcile links corrections**: a committed correction always leaves its original with `corrected_by` set (and `delivery.st: withdrawn` when the correction's is), even after a crash between the tag and the log write.
5. **Tag-only withdrawal checks the remote.** A withdrawal of an entry that does not own its commit (a `"reuse"` replacement) deletes only the entry's own tag, but first checks the remote exactly as an owning withdrawal does: an unreachable remote stops the call, and an own tag already on the remote is refused as published. Without the check, a replacement whose tag push succeeded but whose log write was lost (still `pending`) would be marked withdrawn while the remote keeps its tag.

## File structure

| File | Change | Responsibility |
|---|---|---|
| `R/checkpoint_log.R` | modify | `.cp_entry_id()` knows `correction_id` |
| `R/checkpoint_git.R` | modify | `.cp_tag_commit()`: annotated tag on a named commit |
| `R/study_checkpoint.R` | modify | `.cp_tag_namer()` extracted; `.cp_record()` takes `extra`; `.cp_reconcile()` links corrections |
| `R/study_checkpoint_withdraw.R` | modify | classed refusals; `.cp_withdraw_entry()` extracted; tag-only withdrawal of a commit the entry does not own |
| `R/study_checkpoint_correct.R` | create | `study_checkpoint_correct()`, routing, void route, replacements, print method |
| `R/study_checkpoint_carry.R` | create | `study_checkpoint_carry()` |
| `R/study_status.R` | modify | corrected and moved counts |
| `R/checkpoint_deliver.R` | modify | `.cp_log_frame()` gains `corrects`, `supersedes` |
| `tests/testthat/test-checkpoint_correct_plumbing.R` | create | Task 1 |
| `tests/testthat/test-study_checkpoint_withdraw.R` | modify | Task 2 |
| `tests/testthat/test-study_checkpoint_correct.R` | create | Tasks 3 to 5 |
| `tests/testthat/test-study_checkpoint_carry.R` | create | Task 6 |
| `tests/testthat/test-checkpoint_folder_split.R` | create | Task 7 |
| `_pkgdown.yml`, `news/feat-checkpoint-correct.md`, the spec | modify/create | Task 8 |

---

### Task 1: Plumbing (entry id, tag on a commit, tag namer, `extra` fields)

**Files:**
- Modify: `R/checkpoint_log.R:26-28`
- Modify: `R/checkpoint_git.R` (after `.cp_tag_head()`, line 175)
- Modify: `R/study_checkpoint.R:318-350` (`.cp_record()`)
- Test: `tests/testthat/test-checkpoint_correct_plumbing.R`

**Interfaces:**
- Produces: `.cp_entry_id(entry)` returns `correction_id` for a correction; `.cp_tag_commit(repo, tag, message, commit)` returns `commit`; `.cp_tag_namer(row, kind, caller)` returns `function(repo)` giving the tag name; `.cp_record(root, study, row, kind, note, attributes, occurred_at, held, caller, extra = list())` where each element of `extra` is set on the entry before it is logged (an `extra$checkpoint_id` replaces the generated id).

- [ ] **Step 1: Write the failing tests**

```r
# tests/testthat/test-checkpoint_correct_plumbing.R
test_that(".cp_entry_id() reads a correction_id", {
  expect_equal(.cp_entry_id(list(type = "correction", correction_id = "c1")), "c1")
  expect_equal(.cp_entry_id(list(checkpoint_id = "k1")), "k1")
})

test_that(".cp_tag_commit() tags a commit that is not HEAD", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  first <- study_checkpoint("abstract_submitted", root = root)
  study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  sha <- .cp_tag_commit(repo, "corrected-1", c("correction", "", "x: 1"),
                        first$commit)
  expect_equal(sha, first$commit)
  expect_equal(git_out(repo, c("rev-parse", "corrected-1^{commit}")), first$commit)
  expect_equal(git_out(repo, c("cat-file", "-t", "corrected-1")), "tag")
})

test_that(".cp_record() sets extra fields and a preset checkpoint_id", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  study <- .cp_study(root, "t")
  row <- .cp_kind_check(.cp_kinds(root), "abstract_submitted", "t")
  held <- .cp_lock(root, "t")
  on.exit(.cp_unlock(held), add = TRUE)
  res <- .cp_record(root, study, row, "abstract_submitted", NULL, NULL,
                    Sys.Date(), held, "t",
                    extra = list(checkpoint_id = "fixed-id", supersedes = "old-id"))
  e <- .cp_log_find(root, "fixed-id")
  expect_equal(e$supersedes, "old-id")
  meta <- yaml::yaml.load(paste(git_out(.cp_repo_path(root),
                                        c("show", "HEAD:CHECKPOINT.yml")),
                                collapse = "\n"))
  expect_equal(meta$supersedes, "old-id")
  expect_match(paste(git_out(.cp_repo_path(root),
                             c("tag", "-l", "--format=%(contents)", res$tag)),
                     collapse = "\n"), "supersedes: old-id", fixed = TRUE)
})
```

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-checkpoint_correct_plumbing.R")'`
Expected: FAIL (`.cp_entry_id` returns NULL for the correction; `.cp_tag_commit` not found; unused argument `extra`).

- [ ] **Step 3: Implement**

`R/checkpoint_log.R`, replace `.cp_entry_id()`:

```r
.cp_entry_id <- function(entry) {
  .cp_or(entry$checkpoint_id,
         .cp_or(entry$closure_id,
                .cp_or(entry$reopening_id, entry$correction_id)))
}
```

`R/checkpoint_git.R`, after `.cp_tag_head()`:

```r
# An annotated tag on `commit`, which need not be HEAD: a correction marks
# the commit of the checkpoint it corrects. Adding a tag changes nothing that
# was pushed.
.cp_tag_commit <- function(repo, tag, message, commit) {
  msg <- .cp_message_file(message)
  on.exit(unlink(msg), add = TRUE)
  .cp_git_do(repo, c("tag", "-a", tag, "-F", msg, commit))
  commit
}
```

`R/study_checkpoint.R`, add above `.cp_record()` and use it there:

```r
# The tag a new checkpoint of `kind` gets: numbered kinds take the next free
# number; an unnumbered kind is recorded once per study.
.cp_tag_namer <- function(row, kind, caller) {
  function(repo) {
    if (row$numbered) return(.cp_next_tag(repo, kind))
    if (length(.cp_tags(repo, paste0("^", kind, "$")))) {
      stop(caller, "(): '", kind, "' is already recorded for this ",
           "study", call. = FALSE)
    }
    kind
  }
}
```

In `.cp_record()`: add the argument `extra = list()` last; after the `entry <- list(...)` literal add

```r
  # Correction and carry fields (supersedes, carried_from) and a preset id.
  for (k in names(extra)) entry[[k]] <- extra[[k]]
```

and replace the inline `tag_fn <- function(repo) {...}` with `tag_fn <- .cp_tag_namer(row, kind, caller)`.

- [ ] **Step 4: Run to verify they pass, and the existing checkpoint tests still pass**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-checkpoint_correct_plumbing.R"); testthat::test_file("tests/testthat/test-study_checkpoint.R")'`
Expected: PASS, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add R/checkpoint_log.R R/checkpoint_git.R R/study_checkpoint.R tests/testthat/test-checkpoint_correct_plumbing.R
git commit -m "feat: checkpoint plumbing for corrections (entry id, tag on a commit, extra fields)"
```

---

### Task 2: Withdrawal internals the correction reuses

**Files:**
- Modify: `R/study_checkpoint_withdraw.R` (`study_checkpoint_withdraw()` body, `.cp_withdraw_plan()`)
- Test: `tests/testthat/test-study_checkpoint_withdraw.R`

**Interfaces:**
- Consumes: Task 1.
- Produces: `.cp_withdraw_entry(root, entry, reason, held, caller, extra = list())` returns the withdrawn entry (does everything `study_checkpoint_withdraw()` did after `.cp_withdraw_check()`); refusals that mean "already out" signal class `hvtiRutilities_cp_published`; `.cp_owns_commit(repo, commit, id)` returns TRUE when that commit's `CHECKPOINT.yml` names `id`.

- [ ] **Step 1: Write the failing tests** (append to `tests/testthat/test-study_checkpoint_withdraw.R`)

```r
test_that("an already-published commit is refused with a catchable class", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint("abstract_submitted", root = root)
  entry <- .cp_log_find(root, cp$entry$checkpoint_id)
  entry$delivery$git <- "pending"   # as if the tag push had failed
  expect_error(.cp_withdraw_plan(root, .cp_repo_path(root), entry, "t"),
               class = "hvtiRutilities_cp_published")
})

test_that("withdrawing an entry that shares another's commit deletes only its tag", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  # A second entry tagged on the same commit, as a reuse replacement is.
  e2 <- list(type = "checkpoint", checkpoint_id = "shared-2", st_id = 1267L,
             kind = "revision_submitted", git_commit = cp$commit,
             tag = "revision_submitted-1", state = "committed",
             delivery = list(git = "pending", st = "pending"))
  .cp_log_append(root, e2)
  .cp_tag_commit(repo, "revision_submitted-1", .cp_tag_message(e2), cp$commit)
  suppressMessages(study_checkpoint_withdraw("shared-2", "wrong", root = root))
  expect_equal(git_out(repo, c("rev-parse", "HEAD")), cp$commit)
  expect_equal(git_out(repo, c("tag", "-l")), "manuscript_submitted-1")
  expect_true(.cp_owns_commit(repo, cp$commit, cp$entry$checkpoint_id))
  expect_false(.cp_owns_commit(repo, cp$commit, "shared-2"))
})

# A shared-commit entry on a study with a remote: the original is delivered,
# the second entry's tag is on the remote, and its log still says pending (the
# push succeeded, the log write after it was lost).
shared_pushed <- function(dir) {
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint("manuscript_submitted", root = root)
  repo <- .cp_repo_path(root)
  e2 <- list(type = "checkpoint", checkpoint_id = "shared-2", st_id = 1267L,
             kind = "revision_submitted", git_commit = cp$commit,
             tag = "revision_submitted-1", state = "committed",
             delivery = list(git = "pending", st = "pending"))
  .cp_log_append(root, e2)
  .cp_tag_commit(repo, "revision_submitted-1", .cp_tag_message(e2), cp$commit)
  git_out(repo, c("push", "-q", bare, "refs/tags/revision_submitted-1"))
  list(root = root, repo = repo, bare = bare)
}

test_that("a shared-commit entry whose tag is on the remote is refused", {
  skip_if_no_git()
  local_git_env()
  fx <- shared_pushed(withr::local_tempdir())
  before <- readLines(.cp_log_path(fx$root))
  expect_error(study_checkpoint_withdraw("shared-2", "wrong", root = fx$root),
               "revision_submitted-1 is already on the remote",
               class = "hvtiRutilities_cp_published")
  expect_equal(readLines(.cp_log_path(fx$root)), before)
  expect_true("revision_submitted-1" %in% git_out(fx$repo, c("tag", "-l")))
})

test_that("a shared-commit withdrawal stops when the remote cannot be reached", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- shared_pushed(dir)
  set_study_keys(fx$root, checkpoint = list(remote = file.path(dir, "none.git")))
  before <- readLines(.cp_log_path(fx$root))
  expect_error(study_checkpoint_withdraw("shared-2", "wrong", root = fx$root),
               "remote cannot be reached")
  expect_equal(readLines(.cp_log_path(fx$root)), before)
  expect_true("revision_submitted-1" %in% git_out(fx$repo, c("tag", "-l")))
})
```

Prove the remote check by mutation before Step 5: move the `.cp_owns_commit()` block above the `if (!is.null(remote))` probe and both tests above must fail (the first withdraws, the second never reaches the probe); move it back.

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_withdraw.R")'`
Expected: FAIL (plain error, no class; the second stops with "is also tagged ...").

- [ ] **Step 3: Implement**

Add to `R/study_checkpoint_withdraw.R`:

```r
# A refusal because the commit is already out (on the remote, or named by
# another tag). study_checkpoint_correct() catches this class and takes the
# void route instead; study_checkpoint_withdraw() lets it stop the call.
.cp_withdraw_refuse <- function(...) {
  stop(structure(class = c("hvtiRutilities_cp_published", "error", "condition"),
                 list(message = paste0(...), call = NULL)))
}

# TRUE when `commit`'s CHECKPOINT.yml names checkpoint `id`: the entry made
# that snapshot. A reuse replacement tags a commit it does not own.
.cp_owns_commit <- function(repo, commit, id) {
  res <- .cp_git(repo, c("show", paste0(commit, ":CHECKPOINT.yml")))
  if (!res$ok) return(FALSE)
  meta <- tryCatch(yaml::yaml.load(paste(res$out, collapse = "\n")),
                   error = function(e) NULL)
  identical(meta$checkpoint_id, id)
}

# Everything a withdrawal does once the entry is known to be withdrawable.
# `extra` adds fields to the withdrawn entry (replaced_by, from a correction).
.cp_withdraw_entry <- function(root, entry, reason, held, caller,
                               extra = list()) {
  repo <- .cp_repo_path(root)
  id <- entry$checkpoint_id
  # The commit comes off main before the log says withdrawn (see #330).
  target <- .cp_withdraw_plan(root, repo, entry, caller)
  if (!is.null(target)) .cp_withdraw_drop(root, repo, target)
  .cp_lock_touch(held)
  entry <- .cp_log_update(root, id, c(list(
    state = "withdrawn",
    delivery = list(git = "withdrawn", st = "withdrawn", reason = reason),
    withdrawn_at = .cp_utc(Sys.time())
  ), extra))
  .cp_lock_touch(held)
  .cp_withdraw_tag(repo, entry, caller)
  entry
}
```

In `study_checkpoint_withdraw()`, replace everything from `repo <- .cp_repo_path(root)` through `.cp_withdraw_tag(repo, entry, caller)` with

```r
  entry <- .cp_withdraw_entry(root, entry, reason, held, caller)
```

keeping the `.hvti_inform()` and `invisible(entry)` lines.

In `.cp_withdraw_plan()`:
- directly after the `if (!is.null(remote)) { ... }` block (the probe and fetch), and before `origin <- ...`, add
  ```r
  # A commit this entry does not own (a reuse replacement's) stays on main:
  # only the entry's own tag goes, and only if the remote does not have it.
  # This sits after the probe, so an unreachable remote has already stopped.
  if (!.cp_owns_commit(repo, w, id)) {
    own <- unique(c(entry$tag, .cp_withdraw_own_tags(repo, id)))
    out <- own[!is.na(vapply(paste0("refs/remote-tags/", own),
                             function(r) .cp_commit_of(repo, r),
                             character(1)))]
    if (length(out)) {
      .cp_withdraw_refuse(caller, "(): ", paste(out, collapse = ", "),
                          " is already on the remote and cannot be taken back")
    }
    return(NULL)
  }
  ```
  *Approved deviation:* the code sets `owned <- .cp_owns_commit(...)`, which is tri-state (TRUE, FALSE, or NA when unreadable); the remote probe and fetch always run; if `isFALSE(owned)` it refuses with class `hvtiRutilities_cp_published` when the entry's own tag is in `refs/remote-tags`, otherwise returns NULL; NA takes the full owned path.
  It must not go before the probe: the shared commit is on the remote through the original's delivery, so the loop below would refuse it, but the replacement's own tag can be on the remote too (pushed, with the log write lost), and only the remote can say so.
- change the two `stop(caller, "(): the commit of ", ...)` calls (already on the remote; also tagged) to `.cp_withdraw_refuse(caller, "(): the commit of ", ...)` with the same message pieces and no `call. =` argument.

- [ ] **Step 4: Run the whole withdraw file**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_withdraw.R")'`
Expected: PASS, every pre-existing test included (their message regexes are unchanged).

- [ ] **Step 5: Commit**

```bash
git add R/study_checkpoint_withdraw.R tests/testthat/test-study_checkpoint_withdraw.R
git commit -m "refactor: withdrawal internals reusable by a correction; tag-only withdrawal of a shared commit"
```

---

### Task 3: `study_checkpoint_correct()`, the void route

**Files:**
- Create: `R/study_checkpoint_correct.R`
- Modify: `R/study_checkpoint.R` (`.cp_reconcile()`)
- Test: `tests/testthat/test-study_checkpoint_correct.R`

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces: `study_checkpoint_correct(id, reason, kind = NULL, occurred_at = NULL, note = NULL, attributes = NULL, snapshot = c("reuse", "new"), action = c("replace", "void"), moved_to = NULL, root = study_root())` returning, invisibly, a list of class `study_checkpoint_correction` with elements `route` (`"void"` or `"withdraw"`), `correction` (entry or NULL), `withdrawn` (entry or NULL), `replacement` (a `study_checkpoint` result or NULL). Internals used by Tasks 4 and 5: `.cp_correct_replace(root, study, orig, spec, rid, route, held, caller)`, `.cp_correct_spec(...)`, `.cp_link_corrections(log)`.

This task builds the function with the void route and `action = "void"` / `moved_to`; Task 4 adds replacements, Task 5 the withdrawal route. Until Task 5, `.cp_correct_route()` is complete but `"withdraw"` stops with a not-yet message; Task 5 removes that stop.

- [ ] **Step 1: Write the failing tests**

```r
# tests/testthat/test-study_checkpoint_correct.R
pushed_study <- function(dir, kind = "manuscript_accepted") {
  root <- make_checkpoint_study(dir)
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  cp <- study_checkpoint(kind, root = root)
  list(root = root, bare = bare, cp = cp, id = cp$entry$checkpoint_id,
       repo = .cp_repo_path(root))
}

test_that("a pushed checkpoint moved to another ST is voided by an added tag", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  head_before <- git_out(fx$repo, c("rev-parse", "HEAD"))
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "belongs to ST1002", moved_to = 1002L, root = fx$root))
  expect_equal(res$route, "void")
  expect_null(res$replacement)
  corr <- res$correction
  expect_equal(corr$type, "correction")
  expect_equal(corr$corrects, fx$id)
  expect_equal(corr$action, "void")
  expect_equal(corr$moved_to, 1002L)
  expect_equal(corr$tag, "corrected-1")
  expect_equal(corr$delivery$git, "delivered")
  # Nothing moved: no new commit, the original tag where it was, locally and remotely.
  expect_equal(git_out(fx$repo, c("rev-parse", "HEAD")), head_before)
  expect_equal(git_out(fx$bare, c("rev-parse", "manuscript_accepted-1^{commit}")),
               fx$cp$commit)
  expect_equal(git_out(fx$bare, c("rev-parse", "corrected-1^{commit}")),
               fx$cp$commit)
  expect_equal(.cp_log_find(fx$root, fx$id)$corrected_by, corr$correction_id)
  expect_match(paste(git_out(fx$repo, c("tag", "-l", "--format=%(contents)",
                                        "corrected-1")), collapse = "\n"),
               fx$id, fixed = TRUE)
})

test_that("C3: an original ST never received is skipped there, with its void", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "did not happen", action = "void", root = fx$root))
  expect_equal(.cp_log_find(fx$root, fx$id)$delivery$st, "withdrawn")
  expect_equal(res$correction$delivery$st, "withdrawn")
})

test_that("an original already in ST gets a void posted to ST", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  log <- .cp_log_read(fx$root)
  log[[length(log)]]$delivery$st <- "delivered"
  .cp_log_write(fx$root, log)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "did not happen", action = "void", root = fx$root))
  expect_equal(.cp_log_find(fx$root, fx$id)$delivery$st, "delivered")
  expect_equal(res$correction$delivery$st, "pending")
})

test_that("refusals write nothing", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  before <- readLines(.cp_log_path(fx$root))
  expect_error(study_checkpoint_correct(fx$id, "", action = "void", root = fx$root),
               "reason must be one non-empty string")
  expect_error(study_checkpoint_correct("nope", "x", action = "void", root = fx$root),
               "no outbox entry")
  expect_error(study_checkpoint_correct(fx$id, "x", moved_to = 1002L,
                                        kind = "revision_submitted", root = fx$root),
               "moved_to voids only")
  expect_equal(readLines(.cp_log_path(fx$root)), before)
  suppressMessages(study_checkpoint_correct(fx$id, "x", action = "void", root = fx$root))
  expect_error(study_checkpoint_correct(fx$id, "x", action = "void", root = fx$root),
               "already corrected")
  corr_id <- .cp_log_find(fx$root, fx$id)$corrected_by
  expect_error(study_checkpoint_correct(corr_id, "x", action = "void", root = fx$root),
               "only a checkpoint can be corrected")
})

test_that("an automatic checkpoint is voided with no tag", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("data_received", root = root)
  log <- .cp_log_read(root)
  log[[length(log)]]$delivery$st <- "delivered"
  .cp_log_write(root, log)
  res <- suppressMessages(study_checkpoint_correct(
    cp$entry$checkpoint_id, "never received", action = "void", root = root))
  expect_equal(res$route, "void")
  expect_null(res$correction$tag)
  expect_equal(res$correction$state, "recorded")
  expect_equal(res$correction$delivery$git, "none")
  expect_length(git_out(.cp_repo_path(root), c("tag", "-l", "corrected-*")), 0L)
})

test_that("an unverified study corrects locally and pushes nothing", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  set_study_keys(fx$root, identity_verified = FALSE)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "x", action = "void", root = fx$root))
  expect_equal(res$correction$delivery$git, "pending")
  expect_equal(res$correction$delivery$reason, "identity unverified")
  expect_length(git_out(fx$bare, c("tag", "-l", "corrected-*")), 0L)
})

test_that("reconcile links a committed correction whose log write was lost", {
  log <- list(
    list(type = "checkpoint", checkpoint_id = "o1", state = "committed",
         delivery = list(git = "delivered", st = "pending")),
    list(type = "correction", correction_id = "c1", corrects = "o1",
         state = "committed", delivery = list(git = "pending", st = "withdrawn")))
  out <- .cp_link_corrections(log)
  expect_equal(out[[1]]$corrected_by, "c1")
  expect_equal(out[[1]]$delivery$st, "withdrawn")
})
```

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R")'`
Expected: FAIL, `study_checkpoint_correct` not found.

- [ ] **Step 3: Implement `R/study_checkpoint_correct.R`**

```r
# Correcting a checkpoint that may already be delivered. Nothing pushed ever
# moves: the void route adds a corrected-<n> tag to the original commit and a
# correction entry to the outbox; a replacement is an ordinary checkpoint
# carrying supersedes. An entry that can still be withdrawn is withdrawn
# instead (study_checkpoint_withdraw(), #330). Design:
# dev/specs/2026-12-02-checkpoint-correction-design.md.

#' Correct a study checkpoint, delivered or not
#'
#' @description
#' Corrects a checkpoint recorded with the wrong kind, date, note,
#' attributes or snapshot, or in the wrong study. Nothing already pushed
#' moves. A checkpoint delivered to the remote or to Study Tracker is
#' **voided**: a `corrected-<n>` tag is added to its commit and a
#' correction entry is written to `.checkpoint/log.yml`, to be delivered
#' like any other. A checkpoint delivered nowhere is **withdrawn** instead,
#' as [study_checkpoint_withdraw()] does. Either way, a replacement
#' checkpoint carrying `supersedes` is then recorded, unless `action` is
#' `"void"`.
#'
#' @details
#' The replacement copies the original's `kind`, `occurred_at`, `note`
#' and `attributes`; the arguments given override them. With
#' `snapshot = "reuse"` it keeps the original's files: on the void route it
#' tags the original commit, and on the withdrawal route it copies that
#' commit's tree into a new commit, so the withdrawn commit never reaches
#' the remote. With `snapshot = "new"` it takes a fresh snapshot.
#'
#' A checkpoint recorded in the wrong study is voided here with
#' `moved_to`, then recorded in the right study with
#' [study_checkpoint_carry()].
#'
#' When Study Tracker never received the original, it receives neither the
#' original nor the void; only the replacement is posted.
#'
#' If the replacement fails after the original was voided or withdrawn,
#' call this function again with the same arguments: it records the
#' replacement only.
#'
#' `reason`, `note` and `attributes` leave the study folder; they must not
#' contain patient information.
#'
#' @param id Character(1). The `checkpoint_id` of the entry to correct.
#' @param reason Character(1). Why, for example `"recorded as submitted,
#'   it was a revision"`.
#' @param kind,occurred_at,note,attributes Replacement values; `NULL` keeps
#'   the original's.
#' @param snapshot `"reuse"` (the default) keeps the original's files;
#'   `"new"` takes a fresh snapshot.
#' @param action `"replace"` (the default) records a replacement; `"void"`
#'   records none, for an event that did not happen.
#' @param moved_to Integer(1). The ST number the checkpoint belongs to.
#'   Implies `action = "void"`.
#' @param root Character. Study root. Defaults to the study that contains
#'   the working directory.
#' @return A list of class `"study_checkpoint_correction"`, invisibly, with
#'   `route` (`"void"` or `"withdraw"`), `correction`, `withdrawn` and
#'   `replacement`.
#' @seealso [study_checkpoint_carry()], [study_checkpoint_withdraw()],
#'   [study_status()]
#' @export
#' @examples
#' \donttest{
#' if (nzchar(Sys.which("git"))) {
#'   root <- file.path(tempdir(), "correct-example")
#'   study_setup(root, "Correct example", 1267L, renv = FALSE)
#'   withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
#'                        GIT_AUTHOR_EMAIL = "example@example.org",
#'                        GIT_COMMITTER_NAME = "Example",
#'                        GIT_COMMITTER_EMAIL = "example@example.org"), {
#'     cp <- study_checkpoint("manuscript_submitted", root = root)
#'     study_checkpoint_correct(cp$entry$checkpoint_id,
#'                              reason = "it was a revision",
#'                              kind = "revision_submitted", root = root)
#'   })
#'   unlink(root, recursive = TRUE)
#' }
#' }
study_checkpoint_correct <- function(id, reason, kind = NULL,
                                     occurred_at = NULL, note = NULL,
                                     attributes = NULL,
                                     snapshot = c("reuse", "new"),
                                     action = c("replace", "void"),
                                     moved_to = NULL, root = study_root()) {
  caller <- "study_checkpoint_correct"
  .cp_require_git(caller)
  snapshot <- match.arg(snapshot)
  action <- match.arg(action)
  .cp_correct_args(id, reason, kind, occurred_at, note, attributes,
                   moved_to, caller)
  if (!is.null(moved_to)) {
    moved_to <- as.integer(moved_to)
    action <- "void"
  }
  root <- normalizePath(root, mustWork = TRUE)
  held <- .cp_lock(root, caller)
  on.exit(.cp_unlock(held), add = TRUE)
  .cp_check_main(root, caller)
  .cp_reconcile(root)
  study <- .cp_study(root, caller)
  orig <- .cp_log_find(root, id)
  if (is.null(orig)) {
    stop(caller, "(): no outbox entry with checkpoint_id ", id, call. = FALSE)
  }
  resume <- .cp_correct_check(root, orig, id, caller)
  spec <- if (identical(action, "replace")) {
    .cp_correct_spec(root, orig, kind, occurred_at, note, attributes,
                     snapshot, caller)
  }
  .cp_free_text_notice(reason, note, attributes)
  out <- list(route = NULL, correction = NULL, withdrawn = NULL,
              replacement = NULL)
  if (resume) {
    if (is.null(spec)) {
      stop(caller, "(): ", id, " is waiting for its replacement; call again ",
           "with the same replacement arguments", call. = FALSE)
    }
    # The abandoned replacement keeps its id; the retry gets a fresh one, and
    # the entry that names it (the correction, or the withdrawn original) is
    # pointed at the new id.
    out$route <- if (identical(orig$state, "withdrawn")) "withdraw" else "void"
    holder <- if (identical(out$route, "void")) orig$corrected_by else id
    rid <- uuid::UUIDgenerate()
    .cp_log_update(root, holder, list(replaced_by = rid))
    out$replacement <- .cp_correct_replace(root, study, orig, spec, rid,
                                           out$route, held, caller)
    return(invisible(structure(out, class = "study_checkpoint_correction")))
  }
  rid <- if (!is.null(spec)) uuid::UUIDgenerate()
  out$route <- .cp_correct_route(root, orig, caller)
  # Task 3 only; Task 5 deletes this line.
  if (identical(out$route, "withdraw")) stop("the withdrawal route arrives in Task 5", call. = FALSE)
  if (identical(out$route, "withdraw")) {
    out$withdrawn <- .cp_withdraw_entry(
      root, orig, reason, held, caller,
      # moved_to rides on the withdrawn entry: there is no correction entry
      # on this route, and study_checkpoint_carry() reads it from here.
      extra = c(if (!is.null(rid)) list(replaced_by = rid),
                if (!is.null(moved_to)) list(moved_to = moved_to)))
    orig <- out$withdrawn
  } else {
    out$correction <- .cp_correct_void(root, study, orig, reason, action,
                                       moved_to, rid, held, caller)
  }
  if (!is.null(spec)) {
    out$replacement <- .cp_correct_replace(root, study, orig, spec, rid,
                                           out$route, held, caller)
  } else {
    .cp_lock_touch(held)
    .cp_deliver(root, study)
    if (!is.null(out$correction)) {
      out$correction <- .cp_log_find(root, out$correction$correction_id)
    }
  }
  .hvti_inform("Corrected ", .cp_or(orig$tag, orig$kind), " (", id, ") by ",
               if (identical(out$route, "void")) "voiding it" else "withdrawing it",
               if (!is.null(out$replacement)) {
                 paste0("; replaced by ", .cp_or(out$replacement$tag,
                                                 out$replacement$entry$kind))
               }, ".")
  invisible(structure(out, class = "study_checkpoint_correction"))
}

#' @export
print.study_checkpoint_correction <- function(x, ...) {
  cat("correction (", x$route, ")\n", sep = "")
  if (!is.null(x$correction)) {
    cat("  tag:         ", .cp_or(x$correction$tag, "none (no snapshot)"), "\n", sep = "")
  }
  if (!is.null(x$withdrawn)) cat("  withdrawn:   ", x$withdrawn$checkpoint_id, "\n", sep = "")
  if (!is.null(x$replacement)) {
    cat("  replacement: ", .cp_or(x$replacement$tag, x$replacement$entry$kind), "\n", sep = "")
  }
  invisible(x)
}

.cp_correct_args <- function(id, reason, kind, occurred_at, note, attributes,
                             moved_to, caller) {
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
    stop(caller, "(): id must be one non-empty checkpoint_id", call. = FALSE)
  }
  if (missing(reason) || !is.character(reason) || length(reason) != 1L ||
        is.na(reason) || !nzchar(trimws(reason))) {
    stop(caller, "(): reason must be one non-empty string", call. = FALSE)
  }
  if (!is.null(moved_to)) {
    st <- suppressWarnings(as.integer(moved_to))
    if (length(st) != 1L || is.na(st) || st < 1L) {
      stop(caller, "(): moved_to must be one ST number", call. = FALSE)
    }
    if (!is.null(kind) || !is.null(occurred_at) || !is.null(note) ||
          !is.null(attributes)) {
      stop(caller, "(): moved_to voids only; record the checkpoint in the ",
           "right study with study_checkpoint_carry()", call. = FALSE)
    }
  }
  if (!is.null(note)) .cp_check_string(note, caller, "note")
  .cp_check_attributes(attributes, caller)
  invisible(TRUE)
}

# FALSE for a fresh correction, TRUE to resume one whose replacement never
# committed; stops for anything that cannot be corrected.
.cp_correct_check <- function(root, orig, id, caller) {
  if (!identical(orig$type, "checkpoint")) {
    stop(caller, "(): ", id, " is a ", .cp_or(orig$type, "unknown"),
         " entry; only a checkpoint can be corrected", call. = FALSE)
  }
  state <- .cp_or(orig$state, "unknown")
  done <- !is.null(orig$corrected_by) || identical(state, "withdrawn")
  if (done) {
    # replaced_by lives on the correction (void route) or on the withdrawn
    # original (withdrawal route).
    holder <- if (!is.null(orig$corrected_by)) .cp_log_find(root, orig$corrected_by) else orig
    rid <- holder$replaced_by
    rep <- if (!is.null(rid)) .cp_log_find(root, rid)
    if (!is.null(rid) && (is.null(rep) || identical(rep$state, "abandoned"))) {
      return(TRUE)
    }
    stop(caller, "(): ", .cp_or(orig$tag, id), " is already ",
         if (identical(state, "withdrawn")) "withdrawn" else "corrected",
         call. = FALSE)
  }
  if (!state %in% c("committed", "recorded")) {
    stop(caller, "(): ", .cp_or(orig$tag, id), " is ", state,
         "; only a committed or recorded checkpoint can be corrected",
         call. = FALSE)
  }
  FALSE
}

# "void" when the entry is out (delivered, or its commit is on the remote
# or named by another tag), "withdraw" otherwise. An unreachable remote
# stops the call: it cannot tell whether the commit is out.
.cp_correct_route <- function(root, orig, caller) {
  if (identical(orig$delivery$git, "delivered") ||
        identical(orig$delivery$st, "delivered")) {
    return("void")
  }
  tryCatch({
    .cp_withdraw_plan(root, .cp_repo_path(root), orig, caller)
    "withdraw"
  }, hvtiRutilities_cp_published = function(e) "void")
}

# The correction entry and its corrected-<n> tag on the original commit.
# One committing transaction; the original's corrected_by is set in the
# same log write that commits the correction.
.cp_correct_void <- function(root, study, orig, reason, action, moved_to,
                             rid, held, caller) {
  repo <- .cp_repo_path(root)
  skip_st <- !identical(orig$delivery$st, "delivered")
  has_commit <- !is.null(orig$git_commit)
  corr <- list(
    type = "correction", correction_id = uuid::UUIDgenerate(),
    st_id = .cp_or(study$st_id, study$provisional_id),
    workspace_id = study$workspace_id, corrects = orig$checkpoint_id,
    action = action, reason = reason,
    corrected_at = .cp_utc(Sys.time()), moved_to = moved_to,
    replaced_by = rid, git_commit = orig$git_commit,
    tag = if (has_commit) .cp_next_tag(repo, "corrected"),
    state = if (has_commit) "committing" else "recorded",
    delivery = list(git = if (has_commit) "pending" else "none",
                    st = if (skip_st) "withdrawn" else "pending")
  )
  cid <- corr$correction_id
  .cp_log_append(root, corr)
  if (has_commit) {
    done <- FALSE
    tagged <- FALSE
    on.exit(if (!done) {
      if (tagged) .cp_git(repo, c("tag", "-d", corr$tag))
      try(.cp_log_update(root, cid, list(state = "abandoned")), silent = TRUE)
    }, add = TRUE)
    .cp_tag_commit(repo, corr$tag, .cp_tag_message(corr), orig$git_commit)
    tagged <- TRUE
    log <- .cp_log_read(root)
    for (i in seq_along(log)) {
      if (identical(.cp_entry_id(log[[i]]), cid)) log[[i]]$state <- "committed"
    }
    .cp_log_write(root, .cp_link_corrections(log))
    done <- TRUE
  } else {
    .cp_log_write(root, .cp_link_corrections(.cp_log_read(root)))
  }
  .cp_lock_touch(held)
  .cp_log_find(root, cid)
}

# Pure: every committed or recorded correction leaves its original with
# corrected_by set, and with delivery.st withdrawn when the correction's is
# (C3). Run on every reconcile, so a crash between the tag and the log write
# cannot leave an original looking live.
.cp_link_corrections <- function(log) {
  ids <- vapply(log, function(e) as.character(.cp_or(.cp_entry_id(e), NA)),
                character(1))
  for (e in log) {
    if (!identical(e$type, "correction") ||
          !.cp_or(e$state, "") %in% c("committed", "recorded")) next
    i <- match(e$corrects, ids)
    if (is.na(i)) next
    log[[i]]$corrected_by <- e$correction_id
    if (identical(e$delivery$st, "withdrawn")) log[[i]]$delivery$st <- "withdrawn"
  }
  log
}
```

For Task 3, add temporary stubs at the end of the file so the void-only path runs (Task 4 replaces them):

```r
.cp_correct_spec <- function(...) stop("replacements arrive in Task 4", call. = FALSE)
.cp_correct_replace <- function(...) stop("replacements arrive in Task 4", call. = FALSE)
```


In `R/study_checkpoint.R`, `.cp_reconcile()`: as its first lines, add

```r
  linked <- .cp_link_corrections(.cp_log_read(root))
  if (!identical(linked, .cp_log_read(root))) .cp_log_write(root, linked)
```

and before its final `.cp_log_write(root, log)` replace that line with `.cp_log_write(root, .cp_link_corrections(log))`.

- [ ] **Step 4: Run**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R"); testthat::test_file("tests/testthat/test-study_checkpoint.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/study_checkpoint_correct.R R/study_checkpoint.R tests/testthat/test-study_checkpoint_correct.R
git commit -m "feat: study_checkpoint_correct() voids a delivered checkpoint by an added tag"
```

---

### Task 4: Replacements (`supersedes`, reuse and new)

**Files:**
- Modify: `R/study_checkpoint_correct.R` (replace the two stubs)
- Test: `tests/testthat/test-study_checkpoint_correct.R`

**Interfaces:**
- Consumes: Task 1 (`.cp_record(..., extra)`, `.cp_tag_namer()`, `.cp_tag_commit()`), Task 3.
- Produces: `.cp_correct_spec(root, orig, kind, occurred_at, note, attributes, snapshot, caller)` returning `list(kind, occurred_at, note, attributes, snapshot, row)`; `.cp_correct_replace(root, study, orig, spec, rid, route, held, caller)` returning a `study_checkpoint` result. Task 5 adds the `route = "withdraw"`, `snapshot = "reuse"` branch.

- [ ] **Step 1: Write the failing tests** (append)

```r
test_that("a wrong kind is replaced on the same commit (void route, reuse)", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir(), kind = "manuscript_submitted")
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "it was a revision", kind = "revision_submitted", root = fx$root))
  rep <- res$replacement$entry
  expect_equal(rep$kind, "revision_submitted")
  expect_equal(rep$supersedes, fx$id)
  expect_equal(rep$git_commit, fx$cp$commit)
  expect_equal(git_out(fx$repo, c("rev-parse", "HEAD")), fx$cp$commit)
  expect_setequal(git_out(fx$bare, c("tag", "--points-at", fx$cp$commit)),
                  c("manuscript_submitted-1", "corrected-1", "revision_submitted-1"))
  expect_equal(res$correction$replaced_by, rep$checkpoint_id)
})

test_that("a wrong snapshot is replaced by a fresh one", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  plant_files(fx$root, "30_analyses/final.R")
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "taken before the final edits", snapshot = "new", root = fx$root))
  rep <- res$replacement$entry
  expect_false(identical(rep$git_commit, fx$cp$commit))
  expect_equal(rep$occurred_at, .cp_log_find(fx$root, fx$id)$occurred_at)
  files <- git_out(fx$repo, c("ls-tree", "-r", "--name-only", rep$git_commit))
  expect_true("30_analyses/final.R" %in% files)
  meta <- yaml::yaml.load(paste(git_out(fx$repo, c("show", paste0(rep$git_commit,
                                                              ":CHECKPOINT.yml"))),
                                collapse = "\n"))
  expect_equal(meta$supersedes, fx$id)
})

test_that("a correction that changes nothing is refused", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  expect_error(study_checkpoint_correct(fx$id, "x", root = fx$root),
               "nothing to correct")
})

test_that("a failed replacement is resumed by the same call", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir(), kind = "manuscript_submitted")
  real <- .cp_tag_commit
  testthat::with_mocked_bindings(
    expect_error(suppressMessages(study_checkpoint_correct(
      fx$id, "it was a revision", kind = "revision_submitted", root = fx$root)),
      "simulated crash"),
    .cp_tag_commit = function(repo, tag, message, commit) {
      if (startsWith(tag, "revision_submitted")) stop("simulated crash")
      real(repo, tag, message, commit)
    })
  first <- .cp_log_find(fx$root, .cp_log_find(fx$root, fx$id)$corrected_by)
  expect_equal(.cp_log_find(fx$root, first$replaced_by)$state, "abandoned")
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "it was a revision", kind = "revision_submitted", root = fx$root))
  expect_equal(res$replacement$entry$supersedes, fx$id)
  corr <- Filter(function(e) identical(e$type, "correction"), .cp_log_read(fx$root))
  expect_length(corr, 1L)
  expect_equal(corr[[1]]$replaced_by, res$replacement$entry$checkpoint_id)
})
```

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R")'`
Expected: FAIL with "replacements arrive in Task 4".

- [ ] **Step 3: Implement** (replace the stubs in `R/study_checkpoint_correct.R`)

```r
# The replacement's fields: the original's, overridden by what was given.
.cp_correct_spec <- function(root, orig, kind, occurred_at, note, attributes,
                             snapshot, caller) {
  spec <- list(
    kind = .cp_or(kind, orig$kind),
    occurred_at = if (is.null(occurred_at)) orig$occurred_at else
      .cp_date(occurred_at, paste0(caller, "(): `occurred_at`")),
    note = .cp_or(note, orig$note),
    attributes = .cp_or(attributes, orig$attributes),
    snapshot = snapshot
  )
  spec$row <- .cp_kind_check(.cp_kinds(root), spec$kind, caller)
  same <- identical(spec$kind, orig$kind) &&
    identical(spec$occurred_at, orig$occurred_at) &&
    identical(spec$note, orig$note) &&
    identical(spec$attributes, orig$attributes)
  if (same && identical(snapshot, "reuse")) {
    stop(caller, "(): nothing to correct: give a changed kind, occurred_at, ",
         "note or attributes, or snapshot = \"new\"", call. = FALSE)
  }
  if (identical(spec$row$trigger, "manual") && identical(snapshot, "reuse") &&
        is.null(orig$git_commit)) {
    stop(caller, "(): the original has no snapshot to reuse; use ",
         "snapshot = \"new\"", call. = FALSE)
  }
  spec
}

# Record the replacement with checkpoint id `rid` and supersedes the
# original. An automatic kind and snapshot = "new" go through .cp_record();
# a reuse on the void route tags the original commit.
.cp_correct_replace <- function(root, study, orig, spec, rid, route, held,
                                caller) {
  extra <- list(checkpoint_id = rid, supersedes = orig$checkpoint_id)
  manual <- identical(spec$row$trigger, "manual")
  if (!manual || identical(spec$snapshot, "new")) {
    return(.cp_record(root, study, spec$row, spec$kind, spec$note,
                      spec$attributes, spec$occurred_at, held, caller,
                      extra = extra))
  }
  if (identical(route, "withdraw")) {
    return(.cp_correct_rebuild(root, study, orig, spec, rid, held, caller))
  }
  repo <- .cp_repo_path(root)
  entry <- .cp_correct_entry(study, orig, spec, rid)
  entry$tag <- .cp_tag_namer(spec$row, spec$kind, caller)(repo)
  entry$git_commit <- orig$git_commit
  .cp_log_append(root, entry)
  done <- FALSE
  tagged <- FALSE
  on.exit(if (!done) {
    if (tagged) .cp_git(repo, c("tag", "-d", entry$tag))
    try(.cp_log_update(root, rid, list(state = "abandoned")), silent = TRUE)
  }, add = TRUE)
  .cp_tag_commit(repo, entry$tag, .cp_tag_message(entry), orig$git_commit)
  tagged <- TRUE
  entry <- .cp_log_update(root, rid, list(state = "committed"))
  done <- TRUE
  .cp_lock_touch(held)
  .cp_deliver(root, study)
  .cp_result(.cp_or(.cp_log_find(root, rid), entry), NULL)
}

# A replacement checkpoint entry before its tag and commit are known.
.cp_correct_entry <- function(study, orig, spec, rid) {
  list(
    type = "checkpoint", checkpoint_id = rid,
    st_id = .cp_or(study$st_id, study$provisional_id),
    workspace_id = study$workspace_id, kind = spec$kind,
    occurred_at = spec$occurred_at, trigger = "manual", artifact = NULL,
    git_commit = NULL, note = spec$note, attributes = spec$attributes,
    supersedes = orig$checkpoint_id, tag = NULL, state = "committing",
    delivery = list(git = "pending", st = "pending")
  )
}

.cp_correct_rebuild <- function(...) {
  stop("the withdrawal route arrives in Task 5", call. = FALSE)
}
```


- [ ] **Step 4: Run**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/study_checkpoint_correct.R tests/testthat/test-study_checkpoint_correct.R
git commit -m "feat: correction replacements carry supersedes (reuse the commit or take a new snapshot)"
```

---

### Task 5: The withdrawal route, and `"reuse"` copying the tree

**Files:**
- Modify: `R/study_checkpoint_correct.R` (`.cp_correct_route()` stop removed; `.cp_correct_rebuild()` implemented; `.cp_rewrite_meta()` added)
- Test: `tests/testthat/test-study_checkpoint_correct.R`

**Interfaces:**
- Consumes: Task 2 (`.cp_withdraw_entry()`), Task 4 (`.cp_correct_entry()`, `.cp_tag_namer()`).
- Produces: `.cp_correct_rebuild(root, study, orig, spec, rid, held, caller)` returning a `study_checkpoint` result; `.cp_rewrite_meta(repo, entry)`.

- [ ] **Step 1: Write the failing tests** (append)

```r
test_that("the default call on an undelivered entry withdraws and copies the tree", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  repo <- .cp_repo_path(root)
  cp <- study_checkpoint("manuscript_submitted", root = root)
  id <- cp$entry$checkpoint_id
  res <- suppressMessages(study_checkpoint_correct(
    id, "it was a revision", kind = "revision_submitted", root = root))
  expect_equal(res$route, "withdraw")
  expect_null(res$correction)
  expect_length(git_out(repo, c("tag", "-l", "corrected-*")), 0L)
  rep <- res$replacement$entry
  expect_false(identical(rep$git_commit, cp$commit))
  # Not a descendant of the withdrawn commit.
  anc <- suppressWarnings(system2("git", shQuote(c("-C", repo, "merge-base",
                                                   "--is-ancestor", cp$commit,
                                                   rep$git_commit))))
  expect_false(identical(anc, 0L))
  # Same files apart from CHECKPOINT.yml.
  diff <- git_out(repo, c("diff", "--name-only", cp$commit, rep$git_commit))
  expect_equal(diff, "CHECKPOINT.yml")
  w <- .cp_log_find(root, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(w$replaced_by, rep$checkpoint_id)
  # The remote, once set, never holds the withdrawn commit.
  bare <- make_bare_remote(dir)
  set_study_keys(root, checkpoint = list(remote = bare))
  study_checkpoint_push(root)
  expect_equal(git_out(bare, c("tag", "-l")), "revision_submitted-1")
  res2 <- suppressWarnings(system2("git", shQuote(c("-C", bare, "cat-file", "-e",
                                                    cp$commit)),
                                   stdout = TRUE, stderr = TRUE))
  expect_false(is.null(attr(res2, "status")))
})

test_that("a crash after the withdrawal abandons the replacement, and a rerun finishes", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_submitted", root = root)
  id <- cp$entry$checkpoint_id
  testthat::with_mocked_bindings(
    expect_error(suppressMessages(study_checkpoint_correct(
      id, "it was a revision", kind = "revision_submitted", root = root)),
      "simulated crash"),
    .cp_rewrite_meta = function(repo, entry) stop("simulated crash"))
  w <- .cp_log_find(root, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(.cp_log_find(root, w$replaced_by)$state, "abandoned")
  # main is back where the withdrawal left it, with a clean working tree.
  expect_length(git_out(.cp_repo_path(root), c("status", "--porcelain")), 0L)
  res <- suppressMessages(study_checkpoint_correct(
    id, "it was a revision", kind = "revision_submitted", root = root))
  expect_equal(res$replacement$entry$supersedes, id)
})

test_that("a commit on the remote but untagged there takes the void route", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  log <- .cp_log_read(fx$root)
  log[[length(log)]]$delivery$git <- "pending"
  .cp_log_write(fx$root, log)
  res <- suppressMessages(study_checkpoint_correct(
    fx$id, "x", action = "void", root = fx$root))
  expect_equal(res$route, "void")
})

test_that("an unreachable remote stops an undelivered correction with no write", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  root <- make_checkpoint_study(dir)
  cp <- study_checkpoint("abstract_submitted", root = root)
  set_study_keys(root, checkpoint = list(remote = file.path(dir, "missing.git")))
  before <- readLines(.cp_log_path(root))
  expect_error(suppressWarnings(study_checkpoint_correct(
    cp$entry$checkpoint_id, "x", action = "void", root = root)),
    "cannot be reached")
  expect_equal(readLines(.cp_log_path(root)), before)
})
```

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R")'`
Expected: FAIL with "the withdrawal route arrives in Task 5".

- [ ] **Step 3: Implement**

Delete the Task 3 line `if (identical(out$route, "withdraw")) stop(...)` from `study_checkpoint_correct()`. Replace the `.cp_correct_rebuild()` stub:

```r
# Spec 6.1: a reuse replacement on the withdrawal route. The withdrawn commit
# must never reach the remote, so the replacement is a NEW commit on main
# built from its tree, with CHECKPOINT.yml rewritten for the replacement.
# read-tree -u --reset puts that tree in the index and working tree without
# moving main; the usual commit-and-tag then lands it on main's tip.
.cp_correct_rebuild <- function(root, study, orig, spec, rid, held, caller) {
  repo <- .cp_repo_path(root)
  tree <- .cp_git_do(repo, c("rev-parse", paste0(orig$git_commit, "^{tree}")))[1]
  entry <- .cp_correct_entry(study, orig, spec, rid)
  entry$tag <- .cp_tag_namer(spec$row, spec$kind, caller)(repo)
  head_before <- .cp_head(repo)
  .cp_log_append(root, entry)
  done <- FALSE
  on.exit(if (!done) {
    .cp_git(repo, c("reset", "-q", "--hard", "HEAD"))
    .cp_rollback(repo, head_before, entry$tag)
    try(.cp_log_update(root, rid, list(state = "abandoned")), silent = TRUE)
  }, add = TRUE)
  .cp_git_do(repo, c("read-tree", "-u", "--reset", tree))
  .cp_rewrite_meta(repo, entry)
  .cp_lock_touch(held)
  sha <- .cp_commit_tag(repo, entry$tag, .cp_tag_message(entry))
  entry <- .cp_log_update(root, rid, list(state = "committed", git_commit = sha))
  done <- TRUE
  .cp_lock_touch(held)
  .cp_deliver(root, study)
  .cp_result(.cp_or(.cp_log_find(root, rid), entry), NULL)
}

# Rewrite the CHECKPOINT.yml in the working tree for `entry`: its own id,
# kind, dates, supersedes, tag and seq, and committed_at now. Everything
# describing the files (files, documents, skipped, denied, manifest_check,
# packages) is the original's, because the files are.
.cp_rewrite_meta <- function(repo, entry) {
  path <- file.path(repo, "CHECKPOINT.yml")
  meta <- yaml::read_yaml(path)
  fresh <- entry[setdiff(names(entry), c("delivery", "git_commit", "state"))]
  for (k in names(fresh)) meta[k] <- list(fresh[[k]])
  meta$seq <- if (grepl("-[0-9]+$", entry$tag)) .cp_seq_of(entry$tag)
  meta$committed_at <- .cp_utc(Sys.time())
  meta$user <- Sys.info()[["user"]]
  yaml::write_yaml(meta, path)
  invisible(meta)
}
```

(`meta[k] <- list(value)` keeps a NULL as `~` rather than deleting the key, as `.cp_write_meta()` writes it.)

- [ ] **Step 4: Run the correction and withdraw files**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R"); testthat::test_file("tests/testthat/test-study_checkpoint_withdraw.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/study_checkpoint_correct.R tests/testthat/test-study_checkpoint_correct.R
git commit -m "feat: correcting an undelivered checkpoint withdraws it; reuse copies the tree"
```

---

### Task 6: `study_checkpoint_carry()`

**Files:**
- Create: `R/study_checkpoint_carry.R`
- Test: `tests/testthat/test-study_checkpoint_carry.R`

**Interfaces:**
- Consumes: Task 1 (`.cp_record(..., extra)`), Task 3 (correction entries with `moved_to`), Task 5 (withdrawn entries with `moved_to`).
- Produces: `study_checkpoint_carry(from, id, occurred_at = NULL, note = NULL, attributes = NULL, root = study_root())` returning a `study_checkpoint` result invisibly.

- [ ] **Step 1: Write the failing tests**

```r
# tests/testthat/test-study_checkpoint_carry.R
two_studies <- function(dir) {
  a <- file.path(dir, "a"); b <- file.path(dir, "b")
  study_setup(a, "Origin", 1001L, renv = FALSE)
  study_setup(b, "Destination", 1002L, renv = FALSE)
  plant_files(a, "30_analyses/fit.R")
  plant_files(b, "30_analyses/cluster.R")
  bare_a <- make_bare_remote(dir, "st-1001-a.git")
  set_study_keys(a, checkpoint = list(remote = bare_a))
  list(a = a, b = b, bare_a = bare_a)
}

test_that("a checkpoint voided with moved_to is carried with a pointer", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_accepted", occurred_at = "2026-11-30",
                         note = "accepted", root = fx$a)
  id <- cp$entry$checkpoint_id
  suppressMessages(study_checkpoint_correct(id, "belongs to ST1002",
                                            moved_to = 1002L, root = fx$a))
  a_log <- readLines(.cp_log_path(fx$a))
  res <- suppressMessages(study_checkpoint_carry(fx$a, id, root = fx$b))
  e <- res$entry
  expect_equal(e$kind, "manuscript_accepted")
  expect_equal(e$occurred_at, "2026-11-30")
  expect_equal(e$note, "accepted")
  expect_equal(e$supersedes, id)
  expect_equal(e$carried_from$st_id, 1001L)
  expect_equal(e$carried_from$checkpoint_id, id)
  expect_equal(e$carried_from$repository, "st-1001-a")
  expect_equal(e$carried_from$git_commit, cp$commit)
  expect_equal(e$carried_from$tag, "manuscript_accepted-1")
  meta <- yaml::yaml.load(paste(git_out(.cp_repo_path(fx$b),
                                        c("show", "HEAD:CHECKPOINT.yml")),
                                collapse = "\n"))
  expect_equal(meta$carried_from$checkpoint_id, id)
  # The origin was only read.
  expect_equal(readLines(.cp_log_path(fx$a)), a_log)
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b), "already carried")
})

test_that("carrying needs a correction with moved_to equal to this ST", {
  skip_if_no_git()
  local_git_env()
  fx <- two_studies(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_accepted", root = fx$a)
  id <- cp$entry$checkpoint_id
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b),
               "has not been corrected with moved_to = 1002")
  suppressMessages(study_checkpoint_correct(id, "x", moved_to = 1003L, root = fx$a))
  expect_error(study_checkpoint_carry(fx$a, id, root = fx$b),
               "has not been corrected with moved_to = 1002")
  expect_error(study_checkpoint_carry(fx$b, id, root = fx$b), "is this study")
})

# The ST1319 case: the origin has no remote yet, so the correction takes the
# withdrawal route, writes no correction entry, and moved_to rides on the
# withdrawn original.
test_that("a checkpoint withdrawn with moved_to, before any remote, is carried", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  a <- file.path(dir, "a"); b <- file.path(dir, "b")
  study_setup(a, "Origin", 1001L, renv = FALSE)
  study_setup(b, "Destination", 1002L, renv = FALSE)
  plant_files(a, "30_analyses/fit.R")
  plant_files(b, "30_analyses/cluster.R")
  cp <- study_checkpoint("manuscript_accepted", occurred_at = "2026-11-30",
                         root = a)
  id <- cp$entry$checkpoint_id
  res <- suppressMessages(study_checkpoint_correct(id, "belongs to ST1002",
                                                   moved_to = 1002L, root = a))
  expect_equal(res$route, "withdraw")
  expect_null(res$correction)
  w <- .cp_log_find(a, id)
  expect_equal(w$state, "withdrawn")
  expect_equal(w$moved_to, 1002L)
  e <- suppressMessages(study_checkpoint_carry(a, id, root = b))$entry
  expect_equal(e$supersedes, id)
  expect_equal(e$occurred_at, "2026-11-30")
  expect_equal(e$carried_from$st_id, 1001L)
  expect_equal(e$carried_from$checkpoint_id, id)
  # The withdrawn commit and tag are gone; the pointer names neither.
  expect_null(e$carried_from$git_commit)
  expect_null(e$carried_from$tag)
  expect_null(e$carried_from$repository)
  expect_error(study_checkpoint_carry(a, id, root = b), "already carried")
})
```

Prove it by mutation: drop the `moved_to` element from `extra` in `study_checkpoint_correct()`'s withdrawal branch and this test must fail at `w$moved_to`; restore it.

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_carry.R")'`
Expected: FAIL, `study_checkpoint_carry` not found.

- [ ] **Step 3: Implement `R/study_checkpoint_carry.R`**

```r
#' Record, in the right study, a checkpoint filed in the wrong one
#'
#' @description
#' The second half of correcting a checkpoint recorded in the wrong study.
#' In the wrong study, [study_checkpoint_correct()] with `moved_to` voids
#' it; here, in the right study, this function records it again: a fresh
#' snapshot of this study, with the original's kind and, unless given, its
#' `occurred_at`, `note` and `attributes`. The entry records
#' `supersedes` and `carried_from` (the original's ST number, id,
#' repository, commit and tag), which also go into `CHECKPOINT.yml` and the
#' tag message, so the code as it stood at the event stays traceable.
#'
#' @details
#' The other study's outbox is only read, never locked or written. Carrying
#' needs a correction there whose `moved_to` is this study's ST number, so
#' the void always comes first. Carrying the same checkpoint twice is an
#' error.
#'
#' @param from Character. The root of the study the checkpoint was filed in.
#' @param id Character(1). Its `checkpoint_id` there.
#' @param occurred_at,note,attributes Override the original's values.
#' @param root Character. This study's root. Defaults to the study that
#'   contains the working directory.
#' @return An object of class `"study_checkpoint"`, invisibly.
#' @seealso [study_checkpoint_correct()], [study_checkpoint()]
#' @export
#' @examples
#' \donttest{
#' if (nzchar(Sys.which("git"))) {
#'   a <- file.path(tempdir(), "carry-a")
#'   b <- file.path(tempdir(), "carry-b")
#'   study_setup(a, "Filed here", 1001L, renv = FALSE)
#'   study_setup(b, "Belongs here", 1002L, renv = FALSE)
#'   withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
#'                        GIT_AUTHOR_EMAIL = "example@example.org",
#'                        GIT_COMMITTER_NAME = "Example",
#'                        GIT_COMMITTER_EMAIL = "example@example.org"), {
#'     cp <- study_checkpoint("manuscript_accepted", root = a)
#'     study_checkpoint_correct(cp$entry$checkpoint_id, "belongs to ST1002",
#'                              moved_to = 1002L, root = a)
#'     study_checkpoint_carry(a, cp$entry$checkpoint_id, root = b)
#'   })
#'   unlink(c(a, b), recursive = TRUE)
#' }
#' }
study_checkpoint_carry <- function(from, id, occurred_at = NULL, note = NULL,
                                   attributes = NULL, root = study_root()) {
  caller <- "study_checkpoint_carry"
  .cp_require_git(caller)
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
    stop(caller, "(): id must be one non-empty checkpoint_id", call. = FALSE)
  }
  from <- normalizePath(from, mustWork = TRUE)
  root <- normalizePath(root, mustWork = TRUE)
  if (identical(from, root)) {
    stop(caller, "(): `from` is this study; carry from the study the ",
         "checkpoint was filed in", call. = FALSE)
  }
  if (!is.null(note)) .cp_check_string(note, caller, "note")
  .cp_check_attributes(attributes, caller)
  src <- .cp_log_find(from, id)
  if (is.null(src) || !identical(src$type, "checkpoint")) {
    stop(caller, "(): no checkpoint ", id, " in ", from, call. = FALSE)
  }
  held <- .cp_lock(root, caller)
  on.exit(.cp_unlock(held), add = TRUE)
  .cp_check_main(root, caller)
  .cp_reconcile(root)
  study <- .cp_study(root, caller)
  to_here <- function(e) {
    identical(as.integer(.cp_or(e$moved_to, NA)), study$st_id)
  }
  # Moved by the void route (a correction entry) or by the withdrawal route
  # (the original itself, withdrawn, carries moved_to).
  withdrawn <- identical(src$state, "withdrawn")
  moved <- Filter(function(e) {
    identical(e$type, "correction") && identical(e$corrects, id) &&
      .cp_or(e$state, "") %in% c("committed", "recorded") && to_here(e)
  }, .cp_log_read(from))
  if (!length(moved) && !(withdrawn && to_here(src))) {
    stop(caller, "(): ", id, " in ", from, " has not been corrected with ",
         "moved_to = ", study$st_id, "; run study_checkpoint_correct(id, ",
         "reason, moved_to = ", study$st_id, ") there first", call. = FALSE)
  }
  dup <- Filter(function(e) {
    identical(e$carried_from$checkpoint_id, id) &&
      !.cp_or(e$state, "") %in% c("abandoned", "withdrawn")
  }, .cp_log_read(root))
  if (length(dup)) {
    stop(caller, "(): ", id, " is already carried into this study (",
         .cp_or(dup[[1]]$tag, dup[[1]]$checkpoint_id), ")", call. = FALSE)
  }
  remote <- tryCatch(.cp_study(from, caller)$remote, error = function(e) NULL)
  carried_from <- list(
    st_id = src$st_id, checkpoint_id = id,
    repository = if (!is.null(remote)) sub("\\.git$", "", basename(remote)),
    # A withdrawn original's commit was taken off main and never pushed, and
    # its tag was deleted: point at neither.
    git_commit = if (!withdrawn) src$git_commit,
    tag = if (!withdrawn) src$tag
  )
  row <- .cp_kind_check(.cp_kinds(root), src$kind, caller)
  .cp_sync(root, study)
  .cp_free_text_notice(note, attributes)
  res <- .cp_record(root, study, row, src$kind, .cp_or(note, src$note),
                    .cp_or(attributes, src$attributes),
                    .cp_or(occurred_at, src$occurred_at), held, caller,
                    extra = list(supersedes = id, carried_from = carried_from))
  invisible(res)
}
```

- [ ] **Step 4: Run**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_carry.R")'`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add R/study_checkpoint_carry.R tests/testthat/test-study_checkpoint_carry.R
git commit -m "feat: study_checkpoint_carry() records a moved checkpoint in the right study"
```

---

### Task 7: Status, log frame, divergence and the folder split

**Files:**
- Modify: `R/study_status.R:254-275` (`.status_checkpoints()`) and its roxygen paragraph on the `checkpoints` row
- Modify: `R/checkpoint_deliver.R:313-323` (`.cp_log_frame()`)
- Test: `tests/testthat/test-study_checkpoint_correct.R` (status, frame, divergence), `tests/testthat/test-checkpoint_folder_split.R`

**Interfaces:**
- Consumes: Tasks 3 to 6.
- Produces: the `checkpoints` row detail `"<n> recorded (...)[; <k> not pushed][; <k> not in ST][; <c> corrected][; <m> moved to ST<x>][; <w> withdrawn]"`; `.cp_log_frame()` columns `type, tag, state, git, st, reason, corrects, supersedes`.

- [ ] **Step 1: Write the failing tests**

Append to `tests/testthat/test-study_checkpoint_correct.R`:

```r
test_that("study_status counts corrected and moved entries apart", {
  skip_if_no_git()
  local_git_env()
  fx <- pushed_study(withr::local_tempdir())
  recorded <- function() {
    st <- study_status(fx$root)
    as.integer(sub(" recorded.*", "", st$detail[st$item == "checkpoints"]))
  }
  n_before <- recorded()
  suppressMessages(study_checkpoint_correct(fx$id, "belongs to ST1002",
                                            moved_to = 1002L, root = fx$root))
  st <- study_status(fx$root)
  row <- st[st$item == "checkpoints", ]
  expect_match(row$detail, "1 corrected")
  expect_match(row$detail, "1 moved to ST1002")
  expect_equal(recorded(), n_before - 1L)
  frame <- study_checkpoint_push(fx$root)
  expect_true(all(c("corrects", "supersedes") %in% names(frame)))
  expect_equal(frame$corrects[frame$type == "correction"], fx$id)
})

test_that("study_status counts a checkpoint moved by withdrawal", {
  skip_if_no_git()
  local_git_env()
  root <- make_checkpoint_study(withr::local_tempdir())
  cp <- study_checkpoint("manuscript_accepted", root = root)
  suppressMessages(study_checkpoint_correct(cp$entry$checkpoint_id,
                                            "belongs to ST1002",
                                            moved_to = 1002L, root = root))
  st <- study_status(root)
  row <- st[st$item == "checkpoints", ]
  expect_match(row$detail, "1 moved to ST1002")
  expect_match(row$detail, "1 withdrawn")
})

test_that("a corrected-1 clash between two copies renumbers", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  fx <- pushed_study(dir)
  copy <- file.path(dir, "copy")
  dir.create(copy)
  file.copy(list.files(fx$root, all.files = TRUE, full.names = TRUE, no.. = TRUE),
            copy, recursive = TRUE)
  suppressMessages(study_checkpoint_correct(fx$id, "x", action = "void",
                                            root = copy))
  b2 <- study_checkpoint("abstract_submitted", root = fx$root)
  suppressMessages(study_checkpoint_correct(b2$entry$checkpoint_id, "y",
                                            action = "void", root = fx$root))
  expect_setequal(git_out(fx$bare, c("tag", "-l", "corrected-*")),
                  c("corrected-1", "corrected-2"))
})
```

Check what `study_status()` returns before writing the status assertions: read `R/study_status.R:400-530` and use its column names (`item`, `status`, `detail`, from `.status_row()`).

Create `tests/testthat/test-checkpoint_folder_split.R`, following spec section 8 step by step:

```r
test_that("a folder split after the remote exists follows spec section 8", {
  skip_if_no_git()
  local_git_env()
  dir <- withr::local_tempdir()
  parent <- file.path(dir, "shared")
  study_setup(parent, "Shared folder", 1001L, renv = FALSE)
  plant_files(parent, c("a_work/fit.R", "b_work/cluster.R"))
  bare_a <- make_bare_remote(dir, "st-1001-shared.git")
  set_study_keys(parent, checkpoint = list(remote = bare_a))
  mine <- study_checkpoint("abstract_submitted", root = parent)
  theirs <- study_checkpoint("manuscript_accepted", root = parent)

  # Step 2: void what belongs to B.
  suppressMessages(study_checkpoint_correct(theirs$entry$checkpoint_id,
                                            "belongs to ST1002", moved_to = 1002L,
                                            root = parent))
  # Step 3: A's subfolder becomes the root, .checkpoint/ and all.
  a <- file.path(parent, "a")
  dir.create(a)
  for (f in c("_study.yml", ".checkpoint", "a_work", "renv.lock", "README.md")) {
    if (file.exists(file.path(parent, f))) file.rename(file.path(parent, f), file.path(a, f))
  }
  # Step 4: B gets its own study.
  b <- file.path(parent, "b")
  dir.create(b)
  file.rename(file.path(parent, "b_work"), file.path(b, "b_work"))
  study_setup(b, "B", 1002L, renv = FALSE)
  # Step 5: carry.
  carried <- suppressMessages(study_checkpoint_carry(a, theirs$entry$checkpoint_id,
                                                     root = b))
  expect_equal(carried$entry$carried_from$repository, "st-1001-shared")
  # Step 6: A's next checkpoint continues the same history and remote.
  nxt <- study_checkpoint("manuscript_submitted", root = a)
  expect_equal(nxt$delivery$git, "delivered")
  files <- git_out(bare_a, c("ls-tree", "-r", "--name-only", "manuscript_submitted-1"))
  expect_false(any(startsWith(files, "b_work/")))
  expect_true(all(c("abstract_submitted-1", "corrected-1") %in%
                    git_out(bare_a, c("tag", "-l"))))
})
```

- [ ] **Step 2: Run to verify they fail**

Run: `Rscript -e 'devtools::load_all(); testthat::test_file("tests/testthat/test-study_checkpoint_correct.R"); testthat::test_file("tests/testthat/test-checkpoint_folder_split.R")'`
Expected: the status and frame tests FAIL; the renumber and split tests may already pass (they exercise existing delivery). If either fails, fix the delivery code it points at before Step 3, and say what failed in the commit message.

- [ ] **Step 3: Implement**

In `.status_checkpoints()`, change the withdrawn filter to keep the withdrawn entries (`gone <- log[withdrawn]; log <- log[!withdrawn]`), then add:

```r
  is_corr <- vapply(log, function(e) identical(e$type, "correction"), logical(1))
  corrections <- log[is_corr]
  corrected <- vapply(log, function(e) !is.null(e$corrected_by), logical(1))
  # Moved by a correction (void route) or by a withdrawal (withdrawal route).
  moved <- c(unlist(lapply(corrections, function(e) e$moved_to)),
             unlist(lapply(gone, function(e) e$moved_to)))
  shown <- log[!is_corr & !corrected]
```

Keep `git_pending` and `st_pending` computed over `log` (corrections count there). Change `last` and the `recorded` count to use `shown`:

```r
  last <- if (length(shown)) shown[[length(shown)]] else NULL
```

and in `detail`, replace `length(log), " recorded"` with `length(shown), " recorded"`, and insert before the withdrawn clause:

```r
    if (sum(corrected)) paste0("; ", sum(corrected), " corrected"),
    if (length(moved)) {
      tab <- table(moved)
      paste0("; ", as.integer(tab), " moved to ST", names(tab), collapse = "")
    },
```

Extend the roxygen paragraph on the `checkpoints` row with one sentence: "Corrected checkpoints are counted apart from `recorded`, and a checkpoint moved to another study names that ST."

In `.cp_log_frame()` add two columns:

```r
             corrects = pick(function(e) e$corrects),
             supersedes = pick(function(e) e$supersedes),
```

- [ ] **Step 4: Run the full suite**

Run: `Rscript -e 'devtools::test()'`
Expected: 0 failures, 0 errors. Any skip must be a `skip_if_no_git()` skip only.

- [ ] **Step 5: Commit**

```bash
git add R/study_status.R R/checkpoint_deliver.R tests/testthat/test-study_checkpoint_correct.R tests/testthat/test-checkpoint_folder_split.R
git commit -m "feat: study_status() and the push frame show corrections; folder-split test"
```

---

### Task 8: Docs, index, NEWS fragment, spec amendments, gates

**Files:**
- Modify: `_pkgdown.yml:162-168`
- Create: `news/feat-checkpoint-correct.md`
- Modify: `dev/specs/2026-12-02-checkpoint-correction-design.md` (status line, §3.1, §5.1, §6, §6.1)
- Modify: `R/study_checkpoint_withdraw.R` roxygen `@seealso` (add `[study_checkpoint_correct()]`)
- Generated: `man/`, `NAMESPACE`

- [ ] **Step 1: `_pkgdown.yml`**, under **Study Checkpoints**, after `study_checkpoint_withdraw`:

```yaml
  - study_checkpoint_correct
  - study_checkpoint_carry
```

- [ ] **Step 2: NEWS fragment** `news/feat-checkpoint-correct.md`:

```markdown
- `study_checkpoint_correct()` corrects a checkpoint recorded with the wrong
  kind, date, note, attributes or snapshot, or in the wrong study, after it
  has been delivered. Nothing pushed moves: a `corrected-<n>` tag is added to
  the original commit and a correction entry goes to the outbox; a
  replacement checkpoint carries `supersedes`. A checkpoint delivered nowhere
  is withdrawn instead. `study_checkpoint_carry()` records a checkpoint moved
  out of another study, with a `carried_from` pointer to the original commit.
  `study_status()` counts corrected and moved checkpoints.
```

- [ ] **Step 3: Spec amendments.** Edit the spec so it says what the code does (this plan's "Spec amendments" 1 to 5): §5.1 step 3 reads "Write the `corrected-<n>` tag and commit the correction, then record the replacement as its own transaction"; §5.1's reconciliation paragraph adds the `corrected_by` link and the resume rule; §3.1's refusal paragraph adds the resume exception; §6's withdrawal row adds "records `replaced_by` on the withdrawn entry; no correction entry"; §6.1's last paragraph replaces "use `study_checkpoint()`" with the resume rule. Add to the status line: "Implementation plan: `2026-12-02-checkpoint-correction-plan.md`; five amendments recorded there."

- [ ] **Step 4: Generate and gate**

```bash
Rscript -e 'devtools::document()'
R CMD INSTALL --no-docs .
Rscript -e 'lintr::lint_package()'
Rscript -e 'devtools::check()'
python3 .github/scripts/news.py check --base origin/main
```

Expected: `document()` adds `export(study_checkpoint_correct)`, `export(study_checkpoint_carry)` and `S3method(print,study_checkpoint_correction)` to `NAMESPACE` and two `.Rd` files; lint prints no lints; check is 0 errors, 0 warnings, 0 notes; the news check passes.

- [ ] **Step 5: Commit and open the PR**

```bash
git add _pkgdown.yml news/feat-checkpoint-correct.md dev/specs/2026-12-02-checkpoint-correction-design.md R/study_checkpoint_withdraw.R man/ NAMESPACE
git commit -m "docs: correct/carry reference index, NEWS fragment, spec amendments"
git push -u origin feat/checkpoint-correct
gh pr create --base main --title "feat: study_checkpoint_correct() and study_checkpoint_carry()"
```

The PR body lists the five spec amendments and states that `check-manual` (not a required check) was read.

## After this plan

- **qhsprograms:** Part C posting rules (spec §7.2), the CLI flags `--correct` and `--carry-from`, and a stub-writer test with a correction fixture. Its own plan in that repository.
- **hvtiR:** the folder-split article links spec section 8 in place of its "not yet supported" note.
- **ST maintenance group:** spec §9 requirements.
