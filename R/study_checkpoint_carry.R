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
#' needs either a correction there whose `moved_to` is this study's ST
#' number, or the checkpoint itself withdrawn with that `moved_to`, so the
#' correction always comes first. Carrying the same checkpoint twice is an
#' error.
#'
#' When the original was withdrawn rather than voided, which happens when it
#' was never delivered, `carried_from` has no `git_commit` or `tag`: the
#' withdrawn commit was taken off the origin's `main` and never pushed, and
#' its tag was deleted, so there is nothing to point at.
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
  # A voided entry has a correction carrying moved_to; a withdrawn one
  # carries moved_to itself.
  moved <- Filter(function(e) {
    to_us <- identical(as.integer(.cp_or(e$moved_to, NA)), study$st_id)
    corrected <- identical(e$type, "correction") && identical(e$corrects, id) &&
      .cp_or(e$state, "") %in% c("committed", "recorded")
    withdrawn <- identical(e$checkpoint_id, id) && identical(e$state, "withdrawn")
    to_us && (corrected || withdrawn)
  }, .cp_log_read(from))
  if (!length(moved)) {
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
    git_commit = if (!identical(src$state, "withdrawn")) src$git_commit,
    tag = if (!identical(src$state, "withdrawn")) src$tag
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
