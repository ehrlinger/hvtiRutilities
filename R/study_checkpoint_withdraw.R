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
#' back, even on a retry after an interrupted withdrawal: the call stops, as
#' it does when the remote cannot be reached or another tag, such as a
#' reopening, names the same commit.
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
#' @seealso [study_checkpoint()], [study_checkpoint_push()], [study_checkpoint_correct()],
#'   [study_status()]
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
  .cp_check_main(root, caller)
  .cp_reconcile(root)
  entry <- .cp_log_find(root, id)
  if (is.null(entry)) {
    stop(caller, "(): no outbox entry with checkpoint_id ", id, call. = FALSE)
  }
  .cp_withdraw_check(entry, id, caller)
  entry <- .cp_withdraw_entry(root, entry, reason, held, caller)
  .hvti_inform("Withdrew ", .cp_or(entry$tag, entry$kind), " (", id,
               "); it will not be delivered.")
  invisible(entry)
}

# A refusal because the commit is already out (on the remote, or named by
# another tag). study_checkpoint_correct() catches this class and takes the
# void route instead; study_checkpoint_withdraw() lets it stop the call.
.cp_withdraw_refuse <- function(...) {
  stop(structure(class = c("hvtiRutilities_cp_published", "error", "condition"),
                 list(message = paste0(...), call = NULL)))
}

# TRUE when `commit`'s CHECKPOINT.yml names checkpoint `id`: the entry made
# that snapshot. FALSE when it is readable and names a different id (a reuse
# replacement tags a commit it does not own). NA when it cannot be told: git
# cannot read the file, or it does not parse or names no id. Callers treat NA
# as owned, so every check still runs; it never fails open.
.cp_owns_commit <- function(repo, commit, id) {
  res <- .cp_git(repo, c("show", paste0(commit, ":CHECKPOINT.yml")))
  if (!res$ok) return(NA)
  meta <- tryCatch(yaml::yaml.load(paste(res$out, collapse = "\n")),
                   error = function(e) NULL)
  found <- if (is.list(meta)) meta$checkpoint_id else NULL
  if (!is.character(found) || length(found) != 1L) return(NA)
  identical(found, id)
}

# Everything a withdrawal does once the entry is known to be withdrawable.
# `extra` adds fields to the withdrawn entry (replaced_by, from a correction).
.cp_withdraw_entry <- function(root, entry, reason, held, caller,
                               extra = list()) {
  repo <- .cp_repo_path(root)
  id <- entry$checkpoint_id
  # The commit comes off main before the log says withdrawn. Interrupted
  # before main moves, nothing changed and a retry starts over. Interrupted
  # after, the entry still reads pending, but its commit is off main, so
  # delivery stops at the not-on-main backstop rather than push it, and a
  # retry finds nothing left to drop and completes (see #330).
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

# The local tags whose message names checkpoint `id` as its own
# (`checkpoint_id:` line): the entry's own tag, under whatever name a
# renumbering gave it. A tag that only mentions the id elsewhere, as a
# correction's `replaced_by:` does, is not the entry's.
.cp_withdraw_own_tags <- function(repo, id) {
  if (!.cp_has_repo(repo)) return(character(0))
  tags <- .cp_git_do(repo, c("tag", "-l"))
  Filter(function(t) {
    msg <- .cp_git(repo, c("tag", "-l", "--format=%(contents)", t))
    if (!msg$ok) return(FALSE)
    own <- grep("^(checkpoint|closure)_id: *[^ ]", msg$out, value = TRUE)
    id %in% gsub("^[a-z_]+: *|['\"]", "", own)
  }, tags)
}

# Delete the withdrawn entry's local tags, which were never pushed. Only a
# tag whose message carries the entry's id is deleted, so a tag of the same
# name made by another entry is never touched. The log already says
# withdrawn, so a failure here leaves nothing to deliver; it stops with the
# command that finishes the job.
.cp_withdraw_tag <- function(repo, entry, caller) {
  for (tag in .cp_withdraw_own_tags(repo, entry$checkpoint_id)) {
    res <- .cp_git(repo, c("tag", "-d", tag))
    if (!res$ok) {
      stop(caller, "(): the entry is withdrawn, but its tag ", tag,
           " could not be deleted: ", .cp_last(res$out), ". Run `git -C ",
           repo, " tag -d ", tag, "`.", call. = FALSE)
    }
  }
  invisible(TRUE)
}

# The commit on local main that must come off it, or NULL when none is
# there. A commit the entry does not own (its CHECKPOINT.yml names another
# id) never comes off: the remote is still read, and the call stops only when
# the entry's own tag is already there. NA ownership takes the full path.
# The snapshot is found by the checkpoint id in its message as well
# as by the logged commit, since an interrupted delivery replay can leave the
# log naming the pre-replay commit. Stops when withdrawal cannot be done
# safely: the remote cannot be read, the remote already holds either commit
# (checked even when nothing is left on main, which an interrupted
# withdrawal leaves and another copy may have pushed meanwhile), a delivered
# entry descends from it, or another tag names it. Runs before anything is
# written, so a refusal changes nothing.
.cp_withdraw_plan <- function(root, repo, entry, caller) {
  w <- entry$git_commit
  if (is.null(w) || !.cp_has_repo(repo)) return(NULL)
  id <- entry$checkpoint_id
  owned <- .cp_owns_commit(repo, w, id)
  anc <- function(a, b) {
    .cp_git(repo, c("merge-base", "--is-ancestor", a, b))$ok
  }
  hits <- character(0)
  if (!is.na(.cp_head(repo))) {
    res <- .cp_git_do(repo, c("log", "--fixed-strings", paste0("--grep=", id),
                              "--format=%H", "HEAD"))
    hits <- res[nzchar(res)]
  }
  if (length(hits) > 1L) {
    stop(caller, "(): ", length(hits), " commits on main carry ", id,
         "; repair .checkpoint/repo by hand", call. = FALSE)
  }
  remote <- .cp_study(root, caller)$remote
  if (!is.null(remote)) {
    .cp_set_remote(repo, remote)
    probe <- .cp_remote_probe(repo)
    if (!probe$reachable) {
      stop(caller, "(): the remote cannot be reached, so it cannot be ",
           "checked for ", .cp_or(entry$tag, w), "'s commit; retry when ",
           "it can", call. = FALSE)
    }
    refspecs <- "+refs/tags/*:refs/remote-tags/*"
    if (probe$has_main) {
      refspecs <- c("+refs/heads/main:refs/remotes/origin/main", refspecs)
    }
    .cp_git_do(repo, c("fetch", "-q", "--no-tags", "origin", refspecs))
  }
  if (isFALSE(owned)) {
    # A commit this entry does not own (a reuse replacement's) stays on main
    # and is expected to be out: only the entry's own tag goes, and that tag
    # must not be on the remote already.
    own_tags <- unique(c(entry$tag, .cp_withdraw_own_tags(repo, id)))
    pushed <- .cp_git(repo, c("for-each-ref", "--format=%(refname)",
                              "refs/remote-tags"))
    if (!pushed$ok) {
      stop(caller, "(): the remote tags of ", .cp_or(entry$tag, id),
           " could not be read (", .cp_last(pushed$out), "), so it cannot be ",
           "checked; retry when they can", call. = FALSE)
    }
    hit <- intersect(paste0("refs/remote-tags/", own_tags), pushed$out)
    if (length(hit)) {
      .cp_withdraw_refuse(caller, "(): the tag of ", .cp_or(entry$tag, id),
                          " is already on the remote and cannot be taken back")
    }
    return(NULL)
  }
  origin <- .cp_commit_of(repo, "refs/remotes/origin/main")
  delivered <- Filter(function(e) {
    identical(e$delivery$git, "delivered") && !is.null(e$git_commit)
  }, .cp_log_read(root))
  for (cm in unique(c(w, hits))) {
    remote_tags <- .cp_git(repo, c("for-each-ref", "--contains", cm,
                                   "--format=%(refname)", "refs/remote-tags"))
    if ((!is.na(origin) && anc(cm, origin)) ||
          (remote_tags$ok && any(nzchar(remote_tags$out))) ||
          any(vapply(delivered, function(e) anc(cm, e$git_commit),
                     logical(1)))) {
      .cp_withdraw_refuse(caller, "(): the commit of ", .cp_or(entry$tag, w),
                          " (", cm, ") is already on the remote and cannot ",
                          "be taken back")
    }
  }
  if (!length(hits)) return(NULL)
  own <- .cp_withdraw_own_tags(repo, id)
  others <- setdiff(.cp_git_do(repo, c("tag", "--points-at", hits)), own)
  if (length(others)) {
    .cp_withdraw_refuse(caller, "(): the commit of ", .cp_or(entry$tag, w),
                        " is also tagged ", paste(others, collapse = ", "),
                        "; it cannot be taken off main")
  }
  hits
}

# Take commit `w` off main: replay every later commit onto w's parent with
# commit-tree (a snapshot's tree never depends on its parent), then move
# main and every tag on a replayed commit in ONE update-ref transaction, so
# an interruption leaves either every ref where it was or every ref moved.
# An annotated tag gets a new tag object, its old one with only the object
# line changed. Only then are the outbox entries pointed at the replayed
# commits, with replayed_from, as .cp_replay() and .cp_apply_map() do; an
# interruption before that log write leaves entries naming commits off main,
# which delivery heals by their id.
.cp_withdraw_drop <- function(root, repo, w) {
  head <- .cp_head(repo)
  base <- .cp_commit_of(repo, paste0(w, "~1"))
  later <- .cp_git_do(repo, c("rev-list", "--reverse", "--first-parent",
                              paste0(w, "..HEAD")))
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
  ops <- if (is.na(base)) {
    paste("delete refs/heads/main", head)
  } else {
    paste("update refs/heads/main", base, head)
  }
  for (old in names(map)) {
    refs <- .cp_git_do(repo, c("for-each-ref", "--points-at", old,
                               paste("--format=%(refname) %(objectname)",
                                     "%(objecttype)"),
                               "refs/tags"))
    for (r in strsplit(refs[nzchar(refs)], " ", fixed = TRUE)) {
      obj <- if (identical(r[3], "tag")) {
        .cp_withdraw_retag_object(repo, r[2], map[[old]])
      } else {
        map[[old]]
      }
      ops <- c(ops, paste("update", r[1], obj, r[2]))
    }
  }
  .cp_withdraw_update_refs(repo, ops)
  if (!is.na(base)) .cp_git(repo, c("reset", "-q", "--hard", "HEAD"))
  if (length(map)) {
    log <- .cp_log_read(root)
    .cp_log_write(root, lapply(log, .cp_apply_map, map = map))
  }
  invisible(map)
}

# A new annotated tag object: tag object `obj` with its object line pointing
# at `commit`, everything else (name, tagger, message) kept.
.cp_withdraw_retag_object <- function(repo, obj, commit) {
  body <- .cp_git_do(repo, c("cat-file", "tag", obj))
  body[1] <- paste("object", commit)
  path <- tempfile("cp-tag-")
  on.exit(unlink(path), add = TRUE)
  .cp_write_lf(body, path)
  .cp_git_do(repo, c("hash-object", "-t", "tag", "-w", path))[1]
}

# Apply update-ref commands as one transaction: all or none.
.cp_withdraw_update_refs <- function(repo, ops) {
  path <- tempfile("cp-refs-")
  on.exit(unlink(path), add = TRUE)
  .cp_write_lf(ops, path)
  out <- suppressWarnings(system2("git", shQuote(c("-C", repo, "update-ref",
                                                   "--stdin")),
                                  stdin = path, stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status"))) {
    stop("git update-ref failed:\n", paste(out, collapse = "\n"),
         call. = FALSE)
  }
  invisible(TRUE)
}
