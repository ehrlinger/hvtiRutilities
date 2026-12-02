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
#' A checkpoint recorded in the wrong study is corrected here with
#' `moved_to`, then recorded in the right study with
#' [study_checkpoint_carry()]. On the void route `moved_to` is recorded on
#' the correction entry. On the withdrawal route, the common case for a
#' study without a remote, it is recorded on the withdrawn entry itself, and
#' [study_checkpoint_carry()] accepts that entry. Either way Study Tracker
#' never receives the wrong record.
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
  if (identical(out$route, "withdraw")) {
    extra <- c(if (!is.null(rid)) list(replaced_by = rid),
               if (!is.null(moved_to)) list(moved_to = moved_to))
    out$withdrawn <- .cp_withdraw_entry(root, orig, reason, held, caller, extra = extra)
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

# A reuse replacement on the withdrawal route. The withdrawn commit must never
# reach the remote, so the replacement is a NEW commit on main built from its
# tree, with CHECKPOINT.yml rewritten for the replacement. read-tree -u --reset
# puts that tree in the index and working tree without moving main; the usual
# commit-and-tag then lands it on main's tip.
.cp_correct_rebuild <- function(root, study, orig, spec, rid, held, caller) {
  repo <- .cp_repo_path(root)
  tree <- .cp_git(repo, c("rev-parse", paste0(orig$git_commit, "^{tree}")))
  if (!tree$ok) {
    stop(caller, "(): the commit of ", .cp_or(orig$tag, orig$checkpoint_id),
         " is no longer in the clone (it was withdrawn and pruned), so its ",
         "tree cannot be reused; pass `snapshot = \"new\"` to take a fresh ",
         "snapshot instead", call. = FALSE)
  }
  tree <- tree$out[1]
  entry <- .cp_correct_entry(study, orig, spec, rid)
  entry$tag <- .cp_tag_namer(spec$row, spec$kind, caller)(repo)
  head_before <- .cp_head(repo)
  .cp_log_append(root, entry)
  done <- FALSE
  on.exit(if (!done) {
    # An unborn HEAD (the withdrawal removed the only commit) has nothing to
    # reset to, so drop what read-tree staged.
    if (is.na(head_before)) {
      .cp_git(repo, c("rm", "-r", "-q", "-f", "--ignore-unmatch", "."))
    } else {
      .cp_git(repo, c("reset", "-q", "--hard", "HEAD"))
    }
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
