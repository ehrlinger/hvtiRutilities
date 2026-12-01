#' Record a study's checkpoint remote
#'
#' Writes `checkpoint: remote:` in the study's `_study.yml`, the URL that
#' [study_checkpoint_push()] delivers checkpoints to. The institution layer
#' calls this after creating the study's repository; it is the only writer of
#' that key. Other keys, including `checkpoint: include:`, are kept.
#' `_study.yml` is rewritten, so comments in it are not kept.
#'
#' @param remote Character(1). The repository URL. It must not carry a
#'   password; git's credential helper authenticates.
#' @param root Character. Study root. Defaults to the study that contains the
#'   working directory.
#' @param replace Logical(1). Replace a different remote already recorded.
#'   Default `FALSE`, which stops instead.
#' @return `TRUE`, invisibly, when `_study.yml` was written; `FALSE` when it
#'   already named `remote`.
#' @seealso [study_checkpoint_push()]
#' @export
#' @examples
#' \donttest{
#' root <- file.path(tempdir(), "remote-example")
#' study_setup(root, "Remote example", 1267L, renv = FALSE)
#' study_checkpoint_remote("https://example.org/st-1267-remote-example",
#'                         root = root)
#' unlink(root, recursive = TRUE)
#' }
study_checkpoint_remote <- function(remote, root = study_root(),
                                    replace = FALSE) {
  caller <- "study_checkpoint_remote"
  if (is.null(remote)) {
    stop(caller, "(): checkpoint: remote: in _study.yml must be one ",
         "non-empty URL or path", call. = FALSE)
  }
  remote <- .cp_check_remote(remote, caller)
  path <- file.path(root, "_study.yml")
  if (!file.exists(path)) {
    stop(caller, "(): no _study.yml at ", root, "; run study_setup() first",
         call. = FALSE)
  }
  raw <- yaml::read_yaml(path)
  current <- raw$checkpoint$remote
  if (identical(current, remote)) return(invisible(FALSE))
  if (!is.null(current) && !isTRUE(replace)) {
    stop(caller, "(): ", root, " already has checkpoint remote ", current,
         "; pass replace = TRUE to change it", call. = FALSE)
  }
  checkpoint <- if (is.list(raw$checkpoint)) raw$checkpoint else list()
  checkpoint$remote <- remote
  raw$checkpoint <- checkpoint
  .study_write_atomic(raw, path)
  invisible(TRUE)
}
