#' Withdraw a checkpoint before it is delivered
#'
#' @description
#' Stops a checkpoint recorded in the wrong study from ever being delivered.
#' The outbox entry in `.checkpoint/log.yml` is kept, marked
#' `state: withdrawn` with the reason and the time, and its local tag in
#' `.checkpoint/repo` is deleted. Neither [study_checkpoint_push()] nor
#' the institution layer delivers a withdrawn entry.
#'
#' @details
#' Only a checkpoint that has not been delivered anywhere can be withdrawn. A
#' pushed tag is never moved, so an entry whose git or StudyTracker delivery
#' is `delivered` stops with an error, as do closures, reopenings, entries
#' that never committed (`abandoned`) and entries already withdrawn.
#'
#' The snapshot commit is taken off `.checkpoint/repo`'s `main` too, so it
#' never reaches the remote. Later commits on `main` are replayed onto the
#' commit before it, with the same content; their tags move with them and
#' their outbox entries record the old commit as `replayed_from`, as a
#' delivery replay does. Each snapshot holds the whole study as it was, so
#' no later snapshot carries anything that only the withdrawn one added.
#' When the study has a remote, it is fetched first, and a commit the remote
#' already holds (its `main` was pushed but its tag was not) cannot be taken
#' back: the call stops, as it does when the remote cannot be reached or
#' another tag, such as a reopening, names the same commit.
#'
#' The function holds the checkpoint lock `.checkpoint/lock` while it runs,
#' as [study_checkpoint()] does, and first settles any entry a crash left
#' half-written. Record the checkpoint in the right study with
#' [study_checkpoint()].
#'
#' @param id Character(1). The entry's `checkpoint_id`, as
#'   `.checkpoint/log.yml` shows it.
#' @param reason Character(1). Why it is withdrawn, for example
#'   `"recorded in ST1319, belongs to ST1398"`. Kept in the outbox; it must
#'   not contain patient information.
#' @param root Character. Study root. Defaults to the study that contains the
#'   working directory.
#' @return The withdrawn outbox entry, as a list, invisibly.
#' @seealso [study_checkpoint()], [study_checkpoint_push()], [study_status()]
#' @export
#' @examples
#' \donttest{
#' if (nzchar(Sys.which("git"))) {
#'   root <- file.path(tempdir(), "withdraw-example")
#'   study_setup(root, "Withdraw example", 1267L, renv = FALSE)
#'   withr::with_envvar(c(GIT_AUTHOR_NAME = "Example",
#'                        GIT_AUTHOR_EMAIL = "example@example.org",
#'                        GIT_COMMITTER_NAME = "Example",
#'                        GIT_COMMITTER_EMAIL = "example@example.org"), {
#'     cp <- study_checkpoint("abstract_submitted", root = root)
#'     study_checkpoint_withdraw(cp$entry$checkpoint_id,
#'                               reason = "recorded in the wrong study",
#'                               root = root)
#'   })
#'   unlink(root, recursive = TRUE)
#' }
#' }
study_checkpoint_withdraw <- function(id, reason, root = study_root()) {
  caller <- "study_checkpoint_withdraw"
  .cp_require_git(caller)
  if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
    stop(caller, "(): id must be one non-empty checkpoint_id", call. = FALSE)
  }
  if (missing(reason) || !is.character(reason) || length(reason) != 1L ||
        is.na(reason) || !nzchar(trimws(reason))) {
    stop(caller, "(): reason must be one non-empty string", call. = FALSE)
  }
  root <- normalizePath(root, mustWork = TRUE)
  held <- .cp_lock(root, caller)
  on.exit(.cp_unlock(held), add = TRUE)
  .cp_reconcile(root)
  entry <- .cp_log_find(root, id)
  if (is.null(entry)) {
    stop(caller, "(): no outbox entry with checkpoint_id ", id, call. = FALSE)
  }
  .cp_withdraw_check(entry, id, caller)
  repo <- .cp_repo_path(root)
  # The commit comes off main before the log says withdrawn. Interrupted
  # before main moves, nothing changed and a retry starts over. Interrupted
  # after, the entry still reads pending, but its commit is off main, so
  # delivery stops at the not-on-main backstop rather than push it, and a
  # retry finds nothing left to drop and completes.
  if (.cp_withdraw_plan(root, repo, entry, caller)) {
    .cp_withdraw_drop(root, repo, entry$git_commit)
  }
  .cp_lock_touch(held)
  entry <- .cp_log_update(root, id, list(
    state = "withdrawn",
    delivery = list(git = "withdrawn", st = "withdrawn", reason = reason),
    withdrawn_at = .cp_utc(Sys.time())
  ))
  .cp_lock_touch(held)
  .cp_withdraw_tag(repo, entry, caller)
  .hvti_inform("Withdrew ", .cp_or(entry$tag, entry$kind), " (", id,
               "); it will not be delivered.")
  invisible(entry)
}

# Stop unless `entry` is a checkpoint that may still be withdrawn: committed
# or recorded, and delivered nowhere. A pushed tag is never moved.
.cp_withdraw_check <- function(entry, id, caller) {
  if (!identical(entry$type, "checkpoint")) {
    stop(caller, "(): ", id, " is a ", .cp_or(entry$type, "unknown"),
         " entry; only a checkpoint can be withdrawn", call. = FALSE)
  }
  delivered <- c(git = identical(entry$delivery$git, "delivered"),
                 ST = identical(entry$delivery$st, "delivered"))
  if (any(delivered)) {
    stop(caller, "(): ", .cp_or(entry$tag, id), " is already delivered to ",
         paste(names(delivered)[delivered], collapse = " and "),
         "; a delivered checkpoint cannot be withdrawn", call. = FALSE)
  }
  state <- .cp_or(entry$state, "unknown")
  if (!state %in% c("committed", "recorded")) {
    stop(caller, "(): ", .cp_or(entry$tag, id), " is ", state,
         "; only a committed or recorded checkpoint can be withdrawn",
         call. = FALSE)
  }
  invisible(TRUE)
}

# Delete the withdrawn entry's local tag, which was never pushed. Only a tag
# whose message carries the entry's id is deleted, so a tag of the same name
# made by another entry is never touched. The log already says withdrawn, so
# a failure here leaves nothing to deliver; it stops with the command that
# finishes the job.
.cp_withdraw_tag <- function(repo, entry, caller) {
  tag <- entry$tag
  if (is.null(tag) || !.cp_has_repo(repo) ||
        is.na(.cp_commit_of(repo, paste0("refs/tags/", tag)))) {
    return(invisible(FALSE))
  }
  msg <- .cp_git(repo, c("tag", "-l", "--format=%(contents)", tag))
  if (!msg$ok || !any(grepl(entry$checkpoint_id, msg$out, fixed = TRUE))) {
    warning(caller, "(): tag ", tag, " does not name ", entry$checkpoint_id,
            "; it is left in place", call. = FALSE)
    return(invisible(FALSE))
  }
  res <- .cp_git(repo, c("tag", "-d", tag))
  if (!res$ok) {
    stop(caller, "(): the entry is withdrawn, but its tag ", tag,
         " could not be deleted: ", .cp_last(res$out), ". Run `git -C ",
         repo, " tag -d ", tag, "`.", call. = FALSE)
  }
  invisible(TRUE)
}

# TRUE when the entry's commit is on local main and must be taken off it.
# Stops when that cannot be done safely: the remote cannot be read, the
# remote already holds the commit, a delivered entry descends from it, or
# another tag names it. Runs before the log is written, so a refusal
# changes nothing.
.cp_withdraw_plan <- function(root, repo, entry, caller) {
  w <- entry$git_commit
  if (is.null(w) || !.cp_has_repo(repo) || is.na(.cp_head(repo))) {
    return(FALSE)
  }
  anc <- function(a, b) {
    .cp_git(repo, c("merge-base", "--is-ancestor", a, b))$ok
  }
  if (!anc(w, "HEAD")) return(FALSE)
  .cp_check_main(root, caller)
  remote <- .cp_study(root, caller)$remote
  if (!is.null(remote)) {
    .cp_set_remote(repo, remote)
    probe <- .cp_remote_probe(repo)
    if (!probe$reachable) {
      stop(caller, "(): the remote cannot be reached, so it cannot be ",
           "checked for ", entry$tag, "'s commit; retry when it can",
           call. = FALSE)
    }
    if (probe$has_main) {
      .cp_git_do(repo, c("fetch", "-q", "--no-tags", "origin",
                         "+refs/heads/main:refs/remotes/origin/main"))
    }
  }
  origin <- .cp_commit_of(repo, "refs/remotes/origin/main")
  delivered <- Filter(function(e) {
    identical(e$delivery$git, "delivered") && !is.null(e$git_commit)
  }, .cp_log_read(root))
  on_remote <- (!is.na(origin) && anc(w, origin)) ||
    any(vapply(delivered, function(e) anc(w, e$git_commit), logical(1)))
  if (on_remote) {
    stop(caller, "(): the commit of ", entry$tag, " (", w, ") is already ",
         "on the remote's main and cannot be taken back", call. = FALSE)
  }
  others <- setdiff(.cp_git_do(repo, c("tag", "--points-at", w)), entry$tag)
  if (length(others)) {
    stop(caller, "(): the commit of ", entry$tag, " is also tagged ",
         paste(others, collapse = ", "), "; it cannot be taken off main",
         call. = FALSE)
  }
  TRUE
}

# Take commit `w` off main: replay every later commit onto w's parent with
# commit-tree (a snapshot's tree never depends on its parent), move every
# tag on a replayed commit, then point the outbox entries at the replayed
# commits with replayed_from, as .cp_replay() and .cp_apply_map() do. The
# refs move before the log is written; an interruption between the two
# leaves entries naming commits off main, which delivery heals by id.
.cp_withdraw_drop <- function(root, repo, w) {
  parent <- .cp_commit_of(repo, paste0(w, "~1"))
  later <- .cp_git_do(repo, c("rev-list", "--reverse", "--first-parent",
                              paste0(w, "..HEAD")))
  base <- parent
  map <- character(0)
  for (old in later) {
    tree <- .cp_git_do(repo, c("rev-parse", paste0(old, "^{tree}")))[1]
    msg <- .cp_message_file(.cp_git_do(repo, c("log", "-1", "--format=%B",
                                               old)))
    new <- .cp_git_do(repo, c("commit-tree", tree,
                              if (!is.na(base)) c("-p", base), "-F", msg))[1]
    unlink(msg)
    map[[old]] <- new
    base <- new
  }
  for (old in names(map)) {
    for (t in .cp_git_do(repo, c("tag", "--points-at", old))) {
      .cp_withdraw_move_tag(repo, t, map[[old]])
    }
  }
  if (is.na(base)) {
    .cp_git_do(repo, c("update-ref", "-d", "refs/heads/main"))
  } else {
    .cp_git_do(repo, c("reset", "-q", "--hard", base))
  }
  if (length(map)) {
    log <- .cp_log_read(root)
    .cp_log_write(root, lapply(log, .cp_apply_map, map = map))
  }
  invisible(map)
}

# Point tag `t` at `commit`, keeping an annotated tag's message.
.cp_withdraw_move_tag <- function(repo, t, commit) {
  type <- .cp_git_do(repo, c("for-each-ref", "--format=%(objecttype)",
                             paste0("refs/tags/", t)))[1]
  if (identical(type, "tag")) {
    msg <- .cp_message_file(.cp_git_do(repo, c("tag", "-l",
                                               "--format=%(contents)", t)))
    on.exit(unlink(msg), add = TRUE)
    .cp_git_do(repo, c("tag", "-f", "-a", t, "-F", msg, commit))
  } else {
    .cp_git_do(repo, c("tag", "-f", t, commit))
  }
  invisible(t)
}
