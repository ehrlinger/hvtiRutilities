# The compliance auditor. One read-only function serves both ends of a study's
# life: study_setup() calls it to report what a new study still lacks, and
# close-out can call it to grade a publication record. Two near-identical
# scanners would drift.
#
# Every check is reported, never raised. A study with no _study.yml is the
# finding, not a failure -- and the studies that most need describing are
# exactly the ones that would make a strict version error out.

# Directories excluded from every count. A study's renv/ holds a package
# library with thousands of .R files that say nothing about the study, and
# counting them would make the R-file count meaningless. Hidden directories
# (.git, .Rproj.user) are already skipped by list.files().
.status_excluded <- function() {
  c("renv", "packrat", "renv.cache")
}

# Files under `root` matching `pattern`, with excluded directories pruned at
# any depth -- a nested analyses/*/renv/ must be dropped too, not just a
# top-level one.
.status_files <- function(root, pattern) {
  hits <- list.files(root, pattern = pattern, recursive = TRUE,
                     full.names = TRUE)
  if (!length(hits)) return(character(0))
  parts <- strsplit(hits, .Platform$file.sep, fixed = TRUE)
  drop  <- vapply(parts, function(p) any(p %in% .status_excluded()),
                  logical(1))
  hits[!drop]
}

.status_row <- function(item, status, detail) {
  data.frame(item = item, status = status, detail = detail,
             stringsAsFactors = FALSE)
}

.status_update <- function(cfg, dataset) {
  contract <- tryCatch(.study_dataset(cfg, dataset), error = function(e) e)
  if (inherits(contract, "error") || is.null(contract$release)) return(NULL)

  report <- .check_data_updates(cfg, dataset)
  pinned_bad <- report$scope == "pinned" &
    report$status %in% c("FAIL", "WITHDRAWN")
  if (any(pinned_bad)) {
    rows <- report[pinned_bad, , drop = FALSE]
    return(.status_row(
      paste0("update:", dataset),
      "FAIL",
      paste(rows$detail, collapse = "; ")
    ))
  }

  available <- report$status == "UPDATE AVAILABLE"
  if (any(available)) {
    rows <- report[available, , drop = FALSE]
    latest <- rows[which.max(rows$sequence), , drop = FALSE]
    return(.status_row(
      paste0("update:", dataset),
      "UPDATE AVAILABLE",
      latest$detail
    ))
  }

  uncertain <- report$status %in% c("FAIL", "UPDATE STATUS UNKNOWN")
  if (any(uncertain)) {
    rows <- report[uncertain, , drop = FALSE]
    return(.status_row(
      paste0("update:", dataset),
      "UPDATE STATUS UNKNOWN",
      paste(rows$detail, collapse = "; ")
    ))
  }

  .status_row(
    paste0("update:", dataset),
    "CURRENT",
    report$detail[report$scope == "pinned"]
  )
}

# A combined dataset whose parents have moved on since it was built.
.status_out_of_date <- function(cfg, dataset) {
  tryCatch({
    contract <- .study_dataset(cfg, dataset)
    manifest_path <- file.path(cfg$root, "manifest.yaml")
    if (!identical(contract$kind, "combined") || !file.exists(manifest_path)) return(NULL)
    manifest <- .read_manifest(manifest_path)
    entry <- Filter(function(e) identical(e$file, contract$built), manifest$datasets)
    if (!length(entry)) return(NULL)
    stale <- .stale_parents(cfg, dataset, entry[[1L]], manifest)
    if (!nrow(stale)) return(NULL)
    .status_row(paste0("out_of_date:", dataset), "OUT OF DATE", .parent_changed_text(contract, stale, "status"))
  }, error = function(e) .status_row(paste0("out_of_date:", dataset), "FAIL", conditionMessage(e)))
}

# A dataset the study names that has no dated version: a final render or Rscript job stops when it reads it; a draft may read it.
# A release-pinned dataset is exempt from the gate, so it is exempt here.
.status_dated_version <- function(cfg, dataset) {
  contract <- tryCatch(.study_dataset(cfg, dataset), error = function(e) NULL)
  if (is.null(contract) || !is.null(contract$release) || is.null(contract$built)) return(NULL)
  entry <- tryCatch(.manifest_entry(file.path(cfg$root, "manifest.yaml"), contract$built), error = function(e) NULL)
  if (.is_versioned(entry)) return(NULL)
  .status_row(paste0("dated_version:", dataset), "PENDING",
              paste0(contract$built, " has no dated version, so a final render or an Rscript job stops when it reads it, ",
                     "and a draft that reads it is marked a draft. Run hvtiRutilities::update_manifest()."))
}

.status_named_dataset <- function(cfg, dataset) {
  data_item <- paste0("dataset:", dataset)
  path <- tryCatch(built_path(cfg, dataset), error = function(e) e)
  if (inherits(path, "error")) {
    return(.status_row(data_item, "FAIL", conditionMessage(path)))
  }

  .status_data_row(data_item, cfg$root, path)
}

# The file read_built() serves for `path`: the registered version when there
# is one, so a retired or moved source is not reported as missing.
.status_data_row <- function(item, root, path) {
  entry <- tryCatch(.manifest_entry(file.path(root, "manifest.yaml"), path), error = function(e) NULL)
  served <- .authoritative_path(entry, path)
  if (!file.exists(served)) {
    return(.status_row(item, "MISSING", paste("not found:", served)))
  }
  detail <- if (identical(served, path)) basename(path) else paste0(basename(path), ", registered as ", basename(served))
  .status_row(item, "OK", detail)
}

# verify_manifest(stop_on_error = FALSE) reports failures through warning()
# and returns the report invisibly. tryCatch() with a warning handler would
# capture the condition and discard the report, so the warning is muffled with
# a calling handler instead and the return value kept.
.status_manifest <- function(root) {
  path <- file.path(root, "manifest.yaml")
  if (!file.exists(path)) {
    return(.status_row("manifest.yaml", "MISSING",
                       "no manifest.yaml; register_data() creates it"))
  }

  rep <- tryCatch(
                  withCallingHandlers(
                                      verify_manifest(manifest_path = path,
                                                      data_dir      = study_dir("datasets", root),
                                                      stop_on_error = FALSE,
                                                      verbose       = FALSE),
                                      warning = function(w) invokeRestart("muffleWarning")),
                  error = function(e) e)

  if (inherits(rep, "error")) {
    return(.status_row("manifest.yaml", "FAIL", conditionMessage(rep)))
  }
  if (nrow(rep) == 0L) {
    return(.status_row("manifest.yaml", "MISSING",
                       "manifest.yaml lists no datasets"))
  }

  pending <- rep[rep$status == "PENDING", , drop = FALSE]
  rep <- rep[rep$status != "PENDING", , drop = FALSE]
  drift <- rep[rep$status == "FAIL", , drop = FALSE]

  # A registered dataset reports one row per version; count datasets.
  datasets <- unique(.verify_row_dataset(rep$file))
  # A build record is checked beside its version but is not a version.
  nfiles <- sum(!grepl("[.]build[.]yml[)]$", rep$file))
  if (nrow(drift)) {
    failed <- unique(.verify_row_dataset(drift$file))
    .status_row("manifest.yaml", "FAIL",
                paste0(length(failed), " of ", length(datasets), " entries failed: ",
                       paste(failed, collapse = ", ")))
  } else {
    # Re-deriving a .sas7bdat row count needs
    # options(manifest.allow_heavy_rowcount = TRUE), so on a real study those
    # entries pass on their checksum alone. That is a check which did not run,
    # not a check which passed, and the audit says which.
    detail  <- paste0(length(datasets), " dataset entr",
                      if (length(datasets) == 1L) "y" else "ies",
                      " verified by checksum",
                      if (nfiles > length(datasets)) paste0(" (", nfiles, " files, counting earlier versions)"))
    skipped <- sum(!rep$row_count_checked)
    if (skipped) {
      detail <- paste0(detail, " (row count not re-derived for ",
                       skipped, ")")
    }
    if (nrow(pending)) {
      return(.status_row("manifest.yaml", "PENDING",
                         paste0(detail, "; rebuilt since registration: ",
                                paste(sub(" [(]source[)]$", "", pending$file), collapse = ", "),
                                ". Run hvtiRutilities::update_manifest() to register ",
                                if (nrow(pending) == 1L) "it." else "them.")))
    }
    .status_row("manifest.yaml", "OK", detail)
  }
}

# The denominator is .qmd/.Rmd sources, not rendered outputs. A legacy study
# holds decades of .pdf and Word-exported documents that are not analysis
# outputs; counting them would report unrecorded results on every such study
# and teach the reader to ignore this check.
#
# Matching is by file name, not by path. record_provenance() writes the sidecar
# beside the *output*, and Quarto's output-dir means that is often not the
# source's directory, so a path comparison would report every rendered job as
# unrecorded. The cost is that two sources sharing a name cannot be told apart,
# which is a real gap rather than a cosmetic one -- a sidecar for one would
# otherwise vouch for the other -- so duplicated names are named in the detail.
.status_provenance <- function(root) {
  src   <- .status_files(root, "[.](qmd|Rmd)$")
  cars  <- .status_files(root, "[.]provenance[.]json$")
  stems <- sub("[.]provenance$", "",
               tools::file_path_sans_ext(basename(cars)))

  if (!length(src)) {
    return(.status_row("provenance", "MISSING",
                       paste0("no .qmd/.Rmd sources found; ", length(cars),
                              " sidecar",
                              if (length(cars) == 1L) "" else "s")))
  }

  # Names, deduplicated: the comparison is set-based, so the counts reported
  # must be over distinct names too, or a study with a repeated name yields an
  # arithmetically impossible "11 of 12".
  names_all <- tools::file_path_sans_ext(basename(src))
  want      <- unique(names_all)
  missing   <- setdiff(want, stems)

  dup     <- unique(names_all[duplicated(names_all)])
  dup_note <- if (length(dup)) {
    paste0(" (", length(dup), " name",
           if (length(dup) == 1L) "" else "s",
           " used by more than one source and so indistinguishable here: ",
           paste(dup, collapse = ", "), ")")
  } else {
    ""
  }

  if (!length(missing)) {
    .status_row("provenance", "OK",
                paste0("all ", length(want),
                       " .qmd/.Rmd source names have a provenance sidecar",
                       dup_note))
  } else {
    .status_row("provenance", "FAIL",
                paste0(length(missing), " of ", length(want),
                       " .qmd/.Rmd source names have no provenance sidecar: ",
                       paste(missing, collapse = ", "), dup_note))
  }
}

# Checkpoint and closure rows. Absent for a study that has never been
# checkpointed, so the audit of a plain study is unchanged. Abandoned entries
# (a checkpoint that never committed) are not events and are not counted.
# Withdrawn entries (study_checkpoint_withdraw()) are counted apart, never as
# recorded or pending.
.status_checkpoints <- function(root) {
  if (!dir.exists(file.path(root, ".checkpoint"))) return(NULL)
  log <- Filter(function(e) !identical(e$state, "abandoned"),
                .cp_log_read(root))
  withdrawn <- vapply(log, function(e) identical(e$state, "withdrawn"),
                      logical(1))
  # A withdrawn entry moved to another ST is counted as moved, not withdrawn.
  wd_moved <- unlist(lapply(log[withdrawn], function(e) e$moved_to))
  n_withdrawn <- sum(withdrawn) - length(wd_moved)
  log <- log[!withdrawn]
  is_corr <- vapply(log, function(e) identical(e$type, "correction"), logical(1))
  corrections <- Filter(function(e) .cp_or(e$state, "") %in% c("committed", "recorded"),
                        log[is_corr])
  corrected <- vapply(log, function(e) !is.null(e$corrected_by), logical(1))
  moved <- c(unlist(lapply(corrections, function(e) e$moved_to)), wd_moved)
  shown <- log[!is_corr & !corrected]
  git_pending <- sum(vapply(log, function(e) {
    identical(e$state, "committed") && identical(e$delivery$git, "pending")
  }, logical(1)))
  st_pending <- sum(vapply(log, function(e) identical(e$delivery$st, "pending"),
                           logical(1)))
  last <- if (length(shown)) shown[[length(shown)]] else NULL
  when <- .cp_or(last$occurred_at,
                 .cp_or(last$closed_at, last$reopened_at))
  detail <- paste0(
    length(shown), " recorded",
    if (!is.null(last$tag)) paste0(" (last ", last$tag, ", ", when, ")"),
    if (git_pending) paste0("; ", git_pending, " not pushed"),
    if (st_pending) paste0("; ", st_pending, " not in ST"),
    if (sum(corrected)) paste0("; ", sum(corrected), " corrected"),
    if (length(moved)) {
      tab <- table(moved)
      paste0("; ", as.integer(tab), " moved to ST", names(tab), collapse = "")
    },
    if (n_withdrawn) paste0("; ", n_withdrawn, " withdrawn")
  )
  rows <- .status_row("checkpoints",
                      if (git_pending) "PENDING" else "OK",
                      detail)
  # Never syncs: a status read must not touch the network. With a remote,
  # the answer is only as fresh as the last fetch, and the row says so.
  # A git failure is not evidence the study is open: NA reports UNKNOWN, as a
  # missing remote ref does.
  closed <- tryCatch(.cp_is_closed(root), error = function(e) NA)
  remote <- tryCatch(.cp_study(root, "study_status")$remote,
                     error = function(e) NULL)
  closures <- Filter(function(e) identical(e$type, "closure"), log)
  if (is.na(closed)) {
    rows <- rbind(rows, .status_row("closure", "UNKNOWN",
                                    paste0(.cp_unknown_reason(), "; run ",
                                           "study_checkpoint_push()")))
  } else if (closed && length(closures)) {
    lc <- closures[[length(closures)]]
    rows <- rbind(rows, .status_row("closure", "CLOSED",
                                    paste0(lc$outcome, " (", lc$closed_at,
                                           ")",
                                           if (!is.null(remote)) {
                                             "; as of the last fetch"
                                           })))
  }
  rows
}

#' Audit a study's reproducibility readiness
#'
#' @description
#' Reports, without writing anything, whether a study has the four things a
#' later result needs in order to be re-derivable: a valid `_study.yml`,
#' an `renv.lock`, a `manifest.yaml` whose checksums still match the
#' data, and a provenance sidecar for every `.qmd` or `.Rmd` source.
#'
#' Every finding is reported rather than raised. A study with no
#' `_study.yml` is the thing this function exists to describe, so it must
#' not error on one. Checks that cannot run because an earlier one failed are
#' reported `"MISSING"`, never `"FAIL"` -- a check that could not run
#' is not a check that failed, and conflating the two makes the audit
#' unreadable on exactly the legacy studies it is most needed for.
#'
#' `"EXPLORATORY"` means a study set up with `derived_from` that
#' has not yet been promoted with [study_promote()].
#'
#' A `_study.yml` whose identity was entered by hand and not yet
#' confirmed against Study Tracker (`identity_verified: false`) is
#' reported `"UNVERIFIED"`. A manifest without the field is a Tracker
#' identity and is reported `"OK"`.
#'
#' A study that has been checkpointed (it has a `.checkpoint/`
#' directory) adds a `checkpoints` row: `"OK"` when every
#' checkpoint, closure and reopening has reached the remote, or
#' `"PENDING"` when some are saved locally and not yet pushed. Its detail
#' counts the recorded events, names the last tag, and counts those not yet
#' pushed or not yet in ST. Corrected checkpoints are counted apart from
#' `recorded`, and a checkpoint moved to another study, voided or withdrawn
#' with `moved_to`, names that ST. Checkpoints withdrawn with
#' [study_checkpoint_withdraw()] are counted apart, as withdrawn, and never
#' as pending; one withdrawn with `moved_to` counts as moved, not withdrawn.
#' A closed study then adds a `closure` row with status `"CLOSED"` and the outcome and date of the latest closure; see
#' [study_close()]. This function never contacts the remote, so
#' when one is configured that row adds *as of the last fetch*. When a
#' closure or reopening tag in this copy is not on its `main`, the state
#' cannot be determined and the row has status `"UNKNOWN"`.
#'
#' The `manifest.yaml` row is `"PENDING"` when a dataset registered
#' as a dated parquet has had its source file rebuilt since registration. Jobs
#' keep reading the registered version; the detail names the datasets and
#' [update_manifest()], which registers the rebuild.
#'
#' A dataset that `_study.yml` names and `manifest.yaml` does not register as a dated version adds a
#' `dated_version:<dataset>` row with status `"PENDING"`: a final render or an
#' `Rscript` job stops when it reads it, and a draft that reads it is marked a draft. The detail names
#' [update_manifest()]. A dataset pinned to a catalog release adds no such row.
#'
#' Release-aware datasets add an `update:<dataset>` row with status
#' `"CURRENT"`, `"UPDATE AVAILABLE"`,
#' `"UPDATE STATUS UNKNOWN"`, or `"FAIL"`. Legacy studies retain
#' the five base rows and their existing dataset rows.
#'
#' A combined dataset built from parents that have since been updated adds an
#' `out_of_date:<dataset>` row with status `"OUT OF DATE"`. Its detail
#' names the parents' recorded and current versions and the commands that bring
#' the combined data up to date. A combined dataset with no recorded parent
#' versions is reported the same way, with the parent versions shown as
#' `unrecorded`. If that check itself cannot run, for example because
#' `manifest.yaml` cannot be parsed, the row has status `"FAIL"`
#' and the error as its detail.
#'
#' Unlike [study_config()], this function does **not** walk up
#' the directory tree. It asks whether `root` itself is a study root, so
#' that a subdirectory of a study is never mistaken for one.
#'
#' The provenance check matches sidecars to sources **by file name**,
#' because [record_provenance()] writes the sidecar beside the
#' rendered output and Quarto's output directory is usually not the source's
#' directory. Two sources sharing a name therefore cannot be distinguished; the
#' repeated names are reported in the check's detail so the gap is visible
#' rather than silent.
#'
#' @param root Character. The study root to audit. Defaults to `getwd()`.
#'
#' @return An object of class `"study_status"`: a list with `root`,
#'   `checks` (a data frame of `item`, `status` --
#'   `"OK"`, `"MISSING"`, `"FAIL"`, `"UNVERIFIED"`,
#'   `"EXPLORATORY"`,
#'   `"CURRENT"`,
#'   `"UPDATE AVAILABLE"`, `"UPDATE STATUS UNKNOWN"`,
#'   `"OUT OF DATE"`, `"PENDING"`, `"CLOSED"`, or `"UNKNOWN"` -- and
#'   `detail`). The five base rows are followed by release-aware update
#'   rows, by dataset and update rows for each named dataset, and by the
#'   `checkpoints` and `closure` rows when they apply.
#'   `counts` lists `r_files`, `qmd`,
#'   `sas_jobs` and `sidecars`.
#'
#' @seealso [study_setup()], [study_checklist()]
#'
#' @export
#'
#' @examples
#' root <- file.path(tempdir(), "study-status-example")
#' dir.create(root, showWarnings = FALSE)
#' study_status(root)
#' unlink(root, recursive = TRUE)
study_status <- function(root = getwd()) {
  root <- normalizePath(root, mustWork = TRUE)

  # _study.yml. Checked at root by file.exists() rather than by calling
  # study_config() first, because study_config() walks up: on a subdirectory
  # of a real study it would succeed and report the parent's manifest as this
  # directory's.
  yml <- file.path(root, "_study.yml")
  cfg <- NULL
  if (!file.exists(yml)) {
    row_yml <- .status_row("_study.yml", "MISSING",
                           paste0("no _study.yml at this root; ",
                                  "study_recover() restores it from ",
                                  "CORR_STUDIES once that is available ",
                                  "(planned, not live yet)"))
  } else {
    parsed <- tryCatch(
      study_config(root, require_data = FALSE),
      error = function(e) e
    )
    if (inherits(parsed, "error")) {
      row_yml <- .status_row("_study.yml", "FAIL", conditionMessage(parsed))
    } else {
      cfg <- parsed
      row_yml <- if (identical(.study_identity_state(cfg), "provisional")) {
        .status_row("_study.yml", "EXPLORATORY",
                    paste0("study: ", cfg$study, "; exploratory, derived ",
                           "from ST ", cfg$derived_from, ", provisional ID ",
                           cfg$provisional_id, "; register it with ",
                           "study_promote(<id>)"))
      } else if (isFALSE(cfg$identity_verified)) {
        .status_row("_study.yml", "UNVERIFIED",
                    paste0("study: ", cfg$study, "; identity entered by ",
                           "hand; study_verify() confirms it against ",
                           "Study Tracker once that is available ",
                           "(planned, not live yet)"))
      } else {
        .status_row("_study.yml", "OK", paste0("study: ", cfg$study))
      }
    }
  }

  row_lock <- if (file.exists(file.path(root, "renv.lock"))) {
    .status_row("renv.lock", "OK", "renv.lock present")
  } else {
    # hvtiR::setup() builds the study's environment; renv::init() would start
    # its library over without the family. The call is spelled out, from
    # _study.yml, so it can be pasted as it stands.
    id <- cfg$study_tracker_id
    provisional <- !is.null(cfg) &&
      identical(.study_identity_state(cfg), "provisional")
    if (!is.null(cfg) && !provisional && !(length(id) == 1L && !is.na(id))) {
      # An older _study.yml can lack the ID, and setup() refuses a study
      # without one; no tool adds it to an existing file, so it is typed in.
      .status_row("renv.lock", "MISSING",
                  paste0("no renv.lock, and _study.yml has no study_tracker_id, which hvtiR::setup() needs. ",
                         "Add the line study_tracker_id: <the study's Study Tracker ID> to _study.yml, then run ",
                         "hvtiRutilities::study_status(", encodeString(root, quote = "\""),
                         ") again for the setup command. Not renv::init()"))
    } else {
      setup_call <- if (is.null(cfg)) {
        "hvtiR::setup()"
      } else {
        sprintf("hvtiR::setup(study = %s, %s = %dL, root = %s, adopt = TRUE)",
                encodeString(cfg$study, quote = "\""),
                if (provisional) "derived_from" else "study_tracker_id",
                as.integer(if (provisional) cfg$derived_from else id),
                encodeString(root, quote = "\""))
      }
      .status_row("renv.lock", "MISSING",
                  paste0("no renv.lock; set the study up with ", setup_call,
                         ", run with no project open, not renv::init(). ",
                         "Adopting deletes tp.* files: see hvtiR's \"Start here\" first"))
    }
  }

  row_man <- .status_manifest(root)

  if (is.null(cfg)) {
    row_data <- .status_row("dataset", "MISSING",
                            "requires a valid _study.yml")
  } else if (is.null(cfg$built)) {
    row_data <- .status_row(
      "dataset",
      "MISSING",
      "no default dataset registered; run register_data()"
    )
  } else {
    p <- tryCatch(built_path(cfg), error = function(e) e)
    if (inherits(p, "error")) {
      row_data <- .status_row("dataset", "FAIL", conditionMessage(p))
    } else {
      row_data <- .status_data_row("dataset", root, p)
    }
  }

  default_update <- .status_update(cfg, "study")
  named_rows <- lapply(names(cfg$additional_datasets), function(dataset) {
    rbind(
      .status_named_dataset(cfg, dataset),
      .status_update(cfg, dataset),
      .status_out_of_date(cfg, dataset)
    )
  })
  if (length(named_rows)) {
    named_rows <- do.call(rbind, named_rows)
  } else {
    named_rows <- NULL
  }

  version_rows <- if (is.null(cfg)) {
    NULL
  } else {
    do.call(rbind, lapply(c(if (!is.null(cfg$built)) "study", names(cfg$additional_datasets)),
                          function(dataset) .status_dated_version(cfg, dataset)))
  }

  out <- list(
    root   = root,
    checks = rbind(row_yml, row_lock, row_man, row_data,
                   default_update,
                   named_rows,
                   version_rows,
                   .status_provenance(root),
                   .status_checkpoints(root)),
    counts = list(
      r_files  = length(.status_files(root, "[.]R$")),
      qmd      = length(.status_files(root, "[.](qmd|Rmd)$")),
      sas_jobs = length(.status_files(root, "[.]sas$")),
      sidecars = length(.status_files(root, "[.]provenance[.]json$"))
    )
  )
  class(out) <- "study_status"
  out
}

#' @export
print.study_status <- function(x, ...) {
  mark <- c(
    OK = "[x]",
    MISSING = "[ ]",
    FAIL = "[!]",
    CURRENT = "[x]",
    "UPDATE AVAILABLE" = "[~]",
    "OUT OF DATE" = "[~]",
    "UPDATE STATUS UNKNOWN" = "[?]",
    PENDING = "[~]",
    UNVERIFIED = "[~]",
    EXPLORATORY = "[x]",
    CLOSED = "[x]",
    UNKNOWN = "[?]"
  )
  cat("Study: ", x$root, "\n\n", sep = "")
  for (i in seq_len(nrow(x$checks))) {
    cat(mark[[x$checks$status[i]]], " ", x$checks$item[i],
        " \u2014 ", x$checks$detail[i], "\n", sep = "")
  }
  cat("\n", x$counts$r_files, " .R  |  ", x$counts$qmd, " .qmd/.Rmd  |  ",
      x$counts$sas_jobs, " .sas  |  ", x$counts$sidecars,
      " provenance sidecars\n", sep = "")
  invisible(x)
}
