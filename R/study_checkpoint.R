# Study checkpoints: an allow-listed snapshot of the study committed and
# tagged in .checkpoint/repo and recorded in the outbox, then delivered. The
# outbox entry is written (state: committing) before any git change and
# completed after it, so a tag never exists without an entry; delivery never
# undoes a local checkpoint.

.cp_tag_message <- function(entry) {
  body <- entry[setdiff(names(entry), c("delivery", "git_commit", "tag", "state"))]
  c(paste0(entry$type, " ", entry$tag, " (ST ", entry$st_id, ")"), "",
    strsplit(yaml::as.yaml(body), "\n", fixed = TRUE)[[1]])
}

.cp_commit_of <- function(repo, ref) {
  res <- .cp_git(repo, c("rev-parse", "-q", "--verify", paste0(ref, "^{commit}")))
  if (res$ok) res$out[1] else NA_character_
}

# Spec 5.1a: free text leaves the study folder, so say so whenever any is
# given. A message rather than a warning: study_reopen() always has a reason.
.cp_free_text_notice <- function(...) {
  given <- vapply(list(...), function(v) {
    vals <- unlist(v, use.names = FALSE)
    length(vals) > 0L && any(!is.na(vals) & nzchar(as.character(vals)))
  }, logical(1))
  # Deliberately not .hvti_inform(): a caution about patient information is
  # not silenced by quiet mode.
  if (any(given)) {
    message("note/reason/attributes leave the study folder (git and ST); ",
            "they must not contain patient information.")
  }
  invisible(any(given))
}

# A crash can land the commit on main before the crash prevents the tag from
# being written. The commit and tag share the same message file, so main's
# HEAD names the entry id when this happened; with no tag pointing at HEAD,
# that commit was never delivered and must not seed the next checkpoint or be
# reachable for a later push. Move main back to HEAD's parent, or drop the
# branch entirely when HEAD had none.
.cp_reconcile_orphan <- function(repo, id) {
  head <- .cp_head(repo)
  if (is.na(head)) return(invisible(FALSE))
  msg <- .cp_git(repo, c("log", "-1", "--format=%B", "HEAD"))
  if (!msg$ok || !any(grepl(id, msg$out, fixed = TRUE))) {
    return(invisible(FALSE))
  }
  at_head <- .cp_git(repo, c("tag", "--points-at", "HEAD"))
  if (at_head$ok && any(nzchar(at_head$out))) return(invisible(FALSE))
  parent <- .cp_git(repo, c("rev-parse", "-q", "--verify", "HEAD~1"))
  if (parent$ok) {
    .cp_git_do(repo, c("reset", "-q", "--hard", "HEAD~1"))
  } else {
    .cp_git_do(repo, c("update-ref", "-d", "refs/heads/main"))
  }
  invisible(TRUE)
}

# Repair entries a crash left in state "committing". The tag message carries
# the entry id, so a tag that names the id proves the commit and tag both
# happened: the entry is completed from it. Otherwise the entry is abandoned,
# never to be delivered; the commit may still have landed without its tag,
# which .cp_reconcile_orphan() removes from main. Entries are visited newest
# first, so orphans stacked by successive crashes peel from the top.
.cp_reconcile <- function(root) {
  linked <- .cp_link_corrections(.cp_log_read(root))
  if (!identical(linked, .cp_log_read(root))) .cp_log_write(root, linked)
  log <- .cp_log_read(root)
  open <- which(vapply(log, function(e) identical(e$state, "committing"),
                       logical(1)))
  if (!length(open)) return(invisible(log))
  repo <- .cp_repo_path(root)
  has_repo <- .cp_has_repo(repo)
  for (i in rev(open)) {
    e <- log[[i]]
    sha <- NA_character_
    if (has_repo && !is.null(e$tag)) {
      msg <- .cp_git(repo, c("tag", "-l", "--format=%(contents)", e$tag))
      if (msg$ok && any(grepl(.cp_entry_id(e), msg$out, fixed = TRUE))) {
        sha <- .cp_commit_of(repo, e$tag)
      }
    }
    if (is.na(sha)) {
      log[[i]]$state <- "abandoned"
      if (has_repo) .cp_reconcile_orphan(repo, .cp_entry_id(e))
    } else {
      log[[i]]$state <- "committed"
      log[[i]]$git_commit <- sha
    }
  }
  .cp_log_write(root, .cp_link_corrections(log))
  invisible(log)
}

# Milestones belong on main: the commits and tags land wherever HEAD points,
# and reconciliation and sync reset it. Render commits never move it, so
# anything else was done by hand. Each entry point calls this before any of
# them writes; a study with no repository yet gets one on main.
.cp_check_main <- function(root, caller) {
  repo <- .cp_repo_path(root)
  if (!.cp_has_repo(repo)) return(invisible(TRUE))
  head_ref <- .cp_git(repo, c("symbolic-ref", "-q", "HEAD"))
  if (!head_ref$ok || !identical(head_ref$out[1], "refs/heads/main")) {
    stop(caller, "(): .checkpoint/repo is not on main (HEAD is ",
         if (head_ref$ok) head_ref$out[1] else "detached", "). Run ",
         "`git -C .checkpoint/repo checkout main` and try again.",
         call. = FALSE)
  }
  invisible(TRUE)
}

# Select, copy, describe, log, commit, tag and complete the log entry.
# `tag_fn(repo)` names the tag, so checkpoints, closures and the unnumbered
# workspace_created share one transaction. Any failure puts the repository
# back as it was and, once the entry exists, marks it abandoned.
.cp_snapshot <- function(root, study, tag_fn, entry, caller, held = NULL) {
  repo <- .cp_repo_init(root, study$remote)
  .cp_check_main(root, caller)
  tag <- tag_fn(repo)
  sel <- .cp_select(root, study$include)
  .cp_lock_touch(held)
  if (nrow(sel$skipped)) {
    warning(caller, "(): skipped over the 50 MB cap: ",
            paste(sel$skipped$path, collapse = ", "), call. = FALSE)
  }
  id <- .cp_entry_id(entry)
  head_before <- .cp_head(repo)
  logged <- FALSE
  done <- FALSE
  undo <- function() {
    .cp_rollback(repo, head_before, tag)
    if (logged) {
      try(.cp_log_update(root, id, list(state = "abandoned")), silent = TRUE)
    }
  }
  on.exit(if (!done) undo(), add = TRUE)

  entry$tag <- tag
  .cp_sync_tree(repo, root, sel$files)
  .cp_write_meta(repo, root, entry, sel)
  # A lost lock belongs to another session, which may already have committed:
  # rolling back to head_before would erase its work, so stop without the
  # undo. Nothing is logged or tagged yet; the next snapshot's sync rewrites
  # the working tree.
  tryCatch(.cp_lock_touch(held), hvtiRutilities_cp_lock_lost = function(e) {
    done <<- TRUE
    stop(e)
  })
  entry$state <- "committing"
  entry$delivery$git <- "pending"
  .cp_log_append(root, entry)
  logged <- TRUE
  sha <- .cp_commit_tag(repo, tag, .cp_tag_message(entry))
  entry <- .cp_log_update(root, id, list(state = "committed", git_commit = sha))
  done <- TRUE
  .cp_lock_touch(held)
  list(entry = entry, selection = sel, repo = repo)
}

# attributes travel to CHECKPOINT.yml, the tag and the ST record as flat
# key: value pairs, so only a named list of single atomic values is taken.
.cp_check_attributes <- function(attributes, caller) {
  if (is.null(attributes)) return(invisible(NULL))
  nms <- names(attributes)
  ok <- is.list(attributes) && !is.object(attributes) &&
    (!length(attributes) ||
       (!is.null(nms) && all(!is.na(nms) & nzchar(nms)) &&
          all(vapply(attributes, function(v) is.atomic(v) && length(v) == 1L,
                     logical(1)))))
  if (!ok) {
    stop(caller, "(): attributes must be NULL or a named list of single ",
         "values, for example list(journal = \"JTCVS\")", call. = FALSE)
  }
  invisible(attributes)
}

.cp_log_find <- function(root, id) {
  for (e in .cp_log_read(root)) {
    if (identical(.cp_entry_id(e), id)) return(e)
  }
  NULL
}

.cp_result <- function(entry, snap) {
  structure(
    list(type = entry$type, tag = entry$tag, commit = entry$git_commit,
         files = if (is.null(snap)) 0L else length(snap$selection$files),
         skipped = if (is.null(snap)) NULL else snap$selection$skipped,
         delivery = entry$delivery, entry = entry),
    class = "study_checkpoint"
  )
}

#' Record a study checkpoint
#'
#' @description
#' Commits an allow-listed snapshot of the study (code, identity and
#' reproducibility files) to a private git repository in
#' `.checkpoint/repo/`, tags it with the checkpoint kind and, for a
#' numbered kind, a sequence number, records it in the outbox `.checkpoint/log.yml`, and pushes it
#' when `_study.yml` names a remote. Known data formats, credentials and
#' symbolic links are never committed, even through `include:` patterns,
#' and neither is anything under `00_datasets/` or `90_estimates/`
#' or an output file type. Files in
#' `50_documents/` other than `.qmd` and `.bib` sources are not
#' committed; `CHECKPOINT.yml` records their size and checksum.
#' An exploration set up with `derived_from` is
#' committed and tagged locally and pushed only after
#' [study_promote()].
#'
#' @details
#' The kind comes from the StudyTracker checkpoint vocabulary, for example
#' `"abstract_submitted"` or `"manuscript_submitted"`. Automatic
#' kinds such as `"data_received"` are logged without a snapshot.
#' A checkpoint is committed locally before anything is pushed, so an
#' unreachable remote never loses one; [study_checkpoint_push()]
#' retries later.
#'
#' One session at a time: this function, [study_checkpoint_push()],
#' [study_close()], `study_reopen()`,
#' [study_promote()] and [study_render_commit()] hold the lock
#' `.checkpoint/lock` while they run. A call that finds it held by
#' another session stops, naming the holder; retry once that session has
#' finished. The holder refreshes the lock between phases (selection, the
#' snapshot's `CHECKPOINT.yml`, the commit and tag, delivery), so a lock
#' not refreshed for 6 hours was left by a crashed session and is taken over
#' with a warning.
#'
#' `note` and `attributes` are written to the snapshot, the tag and
#' the outbox, so they leave the study folder. A message says so whenever
#' either is given: they must not contain patient information.
#'
#' @param kind Character(1). A checkpoint kind. `study_promoted` is
#'   recorded by [study_promote()], and by hand only on a promoted
#'   study whose promotion snapshot failed.
#' @param note Optional character(1), stored with the checkpoint.
#' @param attributes Optional named list of kind-specific details, each a
#'   single value, for example `list(journal = "JTCVS")`.
#' @param occurred_at Date the event happened. Defaults to today.
#' @param root Character. Study root. Defaults to the study that contains the working
#'   directory, found by its `_study.yml`; outside a study the function
#'   stops and writes nothing.
#'
#' @return An object of class `"study_checkpoint"`, returned invisibly,
#'   with the tag, commit, file count, skipped files and delivery states.
#'
#' @seealso [study_checkpoint_push()], [study_close()],
#'   [study_status()]
#'
#' @export
#'
#' @examples
#' \donttest{
#' if (nzchar(Sys.which("git"))) {
#'   root <- file.path(tempdir(), "checkpoint-example")
#'   study_setup(root, "Checkpoint example", 1267L, renv = FALSE)
#'   writeLines("x <- 1", file.path(root, "30_analyses", "fit.R"))
#'   # A throwaway identity, so the example commits on a machine with no
#'   # git user configured.
#'   withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
#'                        GIT_AUTHOR_EMAIL = "example@example.org",
#'                        GIT_COMMITTER_NAME = "Example",
#'                        GIT_COMMITTER_EMAIL = "example@example.org"), {
#'     cp <- study_checkpoint("abstract_submitted", root = root)
#'     print(cp$tag)
#'   })
#'   unlink(root, recursive = TRUE)
#' }
#' }
study_checkpoint <- function(kind, note = NULL, attributes = NULL,
                             occurred_at = Sys.Date(), root = study_root()) {
  .cp_require_git("study_checkpoint")
  root <- normalizePath(root, mustWork = TRUE)
  held <- .cp_lock(root, "study_checkpoint")
  on.exit(.cp_unlock(held), add = TRUE)
  .cp_check_main(root, "study_checkpoint")
  .cp_reconcile(root)
  study <- .cp_study(root, "study_checkpoint")
  row <- .cp_kind_check(.cp_kinds(root), kind, "study_checkpoint")
  if (identical(kind, "study_promoted")) {
    # Recorded by study_promote(); by hand only to recover a promotion whose
    # snapshot failed, so only on a study that is already promoted. Snapshot
    # it as study_promote() does, whatever the live vocabulary says.
    raw <- .read_study_yml(file.path(root, "_study.yml"), "study_checkpoint")
    if (!identical(.study_identity_state(raw), "promoted")) {
      stop("study_checkpoint(): the study_promoted kind is recorded by ",
           "study_promote(); by hand only on a promoted study whose ",
           "promotion snapshot failed.", call. = FALSE)
    }
    row$trigger <- "manual"
    row$numbered <- FALSE
  }
  if (!is.null(note)) .cp_check_string(note, "study_checkpoint", "note")
  .cp_check_attributes(attributes, "study_checkpoint")
  .cp_sync(root, study)
  closed <- .cp_is_closed(root)
  if (is.na(closed)) {
    warning("study_checkpoint(): ", .cp_unknown_reason(), "; recording the ",
            "checkpoint anyway. Run study_checkpoint_push() while the remote ",
            "is reachable.", call. = FALSE)
  } else if (closed) {
    warning("study_checkpoint(): the study is closed; recording the ",
            "checkpoint anyway", call. = FALSE)
  }
  .cp_free_text_notice(note, attributes)
  final <- .cp_record(root, study, row, kind, note, attributes, occurred_at,
                      held, "study_checkpoint")
  # The automatic path returns early in .cp_record(), without the message.
  if (identical(kind, "manuscript_published") &&
        identical(row$trigger, "manual")) {
    .hvti_inform("The study can now be closed as published: ",
                 "study_close(\"published\", publication = list(...))")
  }
  invisible(final)
}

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

# Log, snapshot and deliver one checkpoint of `kind` (its vocabulary row is
# `row`) under the lock `held`, which the caller has taken, and after the
# caller has checked main and reconciled. Returns the study_checkpoint result.
# study_checkpoint() and study_promote() share it.
.cp_record <- function(root, study, row, kind, note, attributes, occurred_at,
                       held, caller, extra = list()) {
  entry <- list(
    type = "checkpoint", checkpoint_id = uuid::UUIDgenerate(),
    st_id = .cp_or(study$st_id, study$provisional_id),
    workspace_id = study$workspace_id, kind = kind,
    occurred_at = .cp_date(occurred_at, "study_checkpoint(): `occurred_at`"), trigger = row$trigger,
    artifact = NULL, git_commit = NULL, note = note, attributes = attributes,
    tag = NULL, state = NULL, delivery = list(git = "none", st = "pending")
  )
  # Correction and carry fields (supersedes, carried_from) and a preset id.
  for (k in names(extra)) entry[[k]] <- extra[[k]]

  if (!identical(row$trigger, "manual")) {
    entry$state <- "recorded"
    .cp_log_append(root, entry)
    # Spec 6.1: every call retries pending deliveries, snapshot or not.
    .cp_lock_touch(held)
    .cp_deliver(root, study)
    return(.cp_result(entry, NULL))
  }

  tag_fn <- .cp_tag_namer(row, kind, caller)
  snap <- .cp_snapshot(root, study, tag_fn, entry, caller, held)
  .cp_lock_touch(held)
  .cp_deliver(root, study)
  final <- .cp_or(.cp_log_find(root, entry$checkpoint_id), snap$entry)
  .cp_result(final, snap)
}

#' @export
print.study_checkpoint <- function(x, ...) {
  cat(x$type, if (!is.null(x$tag)) paste0(" ", x$tag), "\n", sep = "")
  cat("  commit:   ", .cp_or(x$commit, "none (no snapshot)"), "\n", sep = "")
  cat("  files:    ", x$files, "\n", sep = "")
  cat("  git:      ", x$delivery$git,
      if (!is.null(x$delivery$reason)) paste0(" (", x$delivery$reason, ")"),
      "\n", sep = "")
  cat("  ST:       ", x$delivery$st, "\n", sep = "")
  invisible(x)
}

#' Push pending study checkpoints
#'
#' @description
#' Retries delivery of every checkpoint, closure and reopening in
#' `.checkpoint/log.yml` that has not reached the remote yet.
#' [study_checkpoint()] does this on every call; use this function
#' after a network outage, or once [study_verify()] has verified a
#' manually entered identity. A promoted exploration's held checkpoints are
#' delivered once `checkpoint: remote:` is set; promotion does not set it.
#' On an exploration set up with `derived_from` that has not been
#' promoted, it stops with an error and pushes nothing; run
#' [study_promote()] first.
#'
#' @details
#' An entry that a crash left half-written is settled first: completed when
#' its tag exists, otherwise marked `abandoned`. Abandoned entries are
#' never pushed.
#'
#' @param root Character. Study root. Defaults to the study that contains the working
#'   directory, found by its `_study.yml`; outside a study the function
#'   stops and writes nothing.
#'
#' @return A data frame, returned invisibly, with one row per logged event and
#'   columns `type`, `tag`, `state`, `git`, `st` and
#'   `reason`.
#'
#' @section Repairing a stuck delivery:
#' Two failures leave an entry pending in a way that retrying
#' `study_checkpoint_push()` cannot fix by itself. Each is reported as a
#' warning that names the tag and points back here.
#'
#' \itemize{
#'   \item **Not on main** (a log write was lost after a replay).
#'   This one usually repairs itself. Delivery finds the entry's replayed
#'   commit in one of three ways, in order: another entry in the log already
#'   records the same old commit as its `replayed_from`; exactly one
#'   commit on `main` carries the entry's own id (`checkpoint_id`
#'   or `closure_id`); or exactly one commit on `main` carries the
#'   id in the old commit's own message. The last way covers a reopening,
#'   whose `reopening_id` is only in its tag: it tags an existing commit,
#'   a closure's or that of a checkpoint taken while the study was closed.
#'   Delivery then points the entry at that commit, keeps the old value as
#'   `replayed_from`, and delivers as normal. Only when none of these
#'   finds exactly one commit does the entry stay pending with a warning.
#'   Then repair it by hand: look the id up with
#'   `git -C .checkpoint/repo log --fixed-strings --grep=<id>
#'   --format=%H main`, choose the right commit, set the entry's
#'   `git_commit` in `.checkpoint/log.yml` to it, and set its
#'   `replayed_from` to the old `git_commit`. Then run
#'   `study_checkpoint_push()` again. Do not skip `replayed_from`:
#'   a later entry that names the same old commit, such as a reopening,
#'   heals from it. If no such commit exists, set the entry's `state` to
#'   `"abandoned"` instead; an abandoned entry is never delivered.
#'   \item **Unnumbered tag clash** (two copies of the study each
#'   recorded the same unnumbered tag, for example `workspace_created`).
#'   The two copies have diverged. Keep one copy's `.checkpoint/`
#'   directory, normally the one whose history is already on the remote,
#'   move the other copy's `.checkpoint/` aside, and run
#'   `study_checkpoint_push()` again from the kept copy.
#' }
#'
#' @seealso [study_checkpoint()], [study_promote()]
#'
#' @examples
#' \donttest{
#' if (nzchar(Sys.which("git"))) {
#'   root <- file.path(tempdir(), "checkpoint-push-example")
#'   invisible(study_setup(root, "Checkpoint example", 1267L, renv = FALSE))
#'   # A throwaway identity, so the example commits on a machine with no
#'   # git user configured.
#'   withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
#'                        GIT_AUTHOR_EMAIL = "example@example.org",
#'                        GIT_COMMITTER_NAME = "Example",
#'                        GIT_COMMITTER_EMAIL = "example@example.org"), {
#'     invisible(study_checkpoint("abstract_submitted", root = root))
#'     # No remote is configured, so nothing leaves the machine: the
#'     # checkpoint stays pending, and the reason says why.
#'     print(study_checkpoint_push(root))
#'   })
#'   unlink(root, recursive = TRUE)
#' }
#' }
#'
#' @export
study_checkpoint_push <- function(root = study_root()) {
  .cp_require_git("study_checkpoint_push")
  root <- normalizePath(root, mustWork = TRUE)
  held <- .cp_lock(root, "study_checkpoint_push")
  on.exit(.cp_unlock(held), add = TRUE)
  .cp_reconcile(root)
  study <- .cp_study(root, "study_checkpoint_push")
  if (isTRUE(study$provisional)) {
    stop("study_checkpoint_push(): this exploration (", study$provisional_id,
         ") has no Study Tracker ID; register it with study_promote() first",
         call. = FALSE)
  }
  .cp_lock_touch(held)
  invisible(.cp_log_frame(.cp_deliver(root, study)))
}
