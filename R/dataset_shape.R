# Dataset shape: what kind of dataset a contract names, which columns make its
# rows unique, and, for a combined dataset, which registered datasets it was
# built from. Design: hvtiR dev/specs/2026-10-07-ancillary-datasets-design.md.

.study_kinds <- c("built", "subset", "ancillary", "combined")

.study_validate_shape <- function(contract, found, name, known, default, caller = "study_config") {
  bad <- function(what) {
    stop(caller, "(): ", found, " ", what, " for dataset '", name, "'.", call. = FALSE)
  }
  kind <- contract$kind
  key <- contract$key
  parents <- contract$parents
  if (!is.null(kind)) {
    if (!(is.character(kind) && length(kind) == 1L && kind %in% .study_kinds)) {
      bad(paste0("has an invalid kind; expected one of ", toString(.study_kinds)))
    }
    if (default && !identical(kind, "built")) bad(paste0("has kind '", kind, "'; the study dataset is kind built"))
    if (!default && identical(kind, "built")) bad("has kind built, which only the study dataset may have")
  }
  if (!is.null(key) &&
        !(is.character(key) && length(key) >= 1L && !anyNA(key) && all(nzchar(key)) && !anyDuplicated(key))) {
    bad("has an invalid key; expected one or more distinct column names")
  }
  if (identical(kind, "combined")) {
    valid <- is.character(parents) && length(parents) >= 1L && !anyNA(parents) && !anyDuplicated(parents) &&
      all(parents %in% known) && !name %in% parents
    unknown <- if (is.character(parents)) setdiff(parents, known) else character()
    if (!valid) bad(paste0("needs parents naming other registered datasets",
                           if (length(unknown)) paste0(", and ", toString(unknown), " is not one")))
  } else if (!is.null(parents)) {
    bad("has parents but is not kind combined")
  }
  invisible(TRUE)
}

# "built" is a second name for "study" in parents too, as in every argument
# that names a dataset; it is stored as "study".
.canonical_parents <- function(parents) {
  if (is.character(parents)) parents[parents %in% "built"] <- "study"
  parents
}

.study_validate_shapes <- function(raw, found, caller = "study_config") {
  for (name in names(raw$additional_datasets)) {
    if (!is.null(raw$additional_datasets[[name]]$parents)) {
      raw$additional_datasets[[name]]$parents <- .canonical_parents(raw$additional_datasets[[name]]$parents)
    }
  }
  known <- c(if (!is.null(raw$built)) "study", names(raw$additional_datasets))
  .study_validate_shape(raw[c("kind", "key", "parents")], found, "study", known, default = TRUE, caller = caller)
  for (name in names(raw$additional_datasets)) {
    .study_validate_shape(raw$additional_datasets[[name]], found, name, known, default = FALSE, caller = caller)
  }
  .study_validate_no_cycle(raw, found, caller)
  raw
}

# A dataset may not be, however indirectly, its own parent: the staleness walk
# recurses over parents. Names datasets, never values.
.study_validate_no_cycle <- function(raw, found, caller = "study_config") {
  edges <- lapply(raw$additional_datasets, function(x) x$parents)
  visit <- function(name, path) {
    if (name %in% path) {
      cycle <- c(path[match(name, path):length(path)], name)
      stop(caller, "(): ", found, " has a cycle among dataset parents: ", paste(cycle, collapse = " -> "),
           ".", call. = FALSE)
    }
    for (p in edges[[name]]) visit(p, c(path, name))
  }
  for (name in names(edges)) visit(name, character())
  invisible(TRUE)
}

# Names are matched ignoring case, because read_built() lowercases them.
.check_registration_key <- function(d, key, file, caller) {
  if (is.null(key)) return(invisible(TRUE))
  hit <- match(tolower(key), tolower(names(d)))
  if (anyNA(hit)) {
    stop(caller, "(): key names a column ", file, " does not have: ", toString(key[is.na(hit)]),
         ". Nothing was written.", call. = FALSE)
  }
  k <- d[names(d)[hit]]
  if (any(duplicated(k))) {
    stop(caller, "(): the key (", toString(key), ") is not unique in ", file, ": ",
         .describe_key_repeats(d, k),
         " Collapse them to one row per key, or add a column that tells them apart, such as a date.",
         " Nothing was written.", call. = FALSE)
  }
  invisible(TRUE)
}

# Counts and column names only: a repeated key's values can identify a patient.
# Says how many key values repeat and on how many rows, how many of those rows
# are exact copies, and which other columns differ within a repeated key.
.describe_key_repeats <- function(d, k, show = 5L) {
  on_repeat <- duplicated(k) | duplicated(k, fromLast = TRUE)
  rows <- sum(on_repeat)
  # Count with duplicated() alone, the check that found the repeats, so the
  # two cannot disagree. Pasting merged NA and "NA", sorting put NA beside
  # NaN, and match() on a list compares doubles to 15 digits only.
  sub_k <- k[on_repeat, , drop = FALSE]
  n_keys <- sum(!duplicated(sub_k))
  sub <- d[on_repeat, , drop = FALSE]
  copies <- sum(duplicated(sub))
  others <- setdiff(names(d), names(k))
  differs <- vapply(others, function(col) {
    kc <- cbind(sub_k, .v = sub[[col]])
    # One row per distinct (key, value); a key left on two rows has two values.
    kk <- sub_k[!duplicated(kc), , drop = FALSE]
    r <- duplicated(kk) | duplicated(kk, fromLast = TRUE)
    sum(!duplicated(kk[r, , drop = FALSE]))
  }, integer(1))
  differs <- sort(differs[differs > 0], decreasing = TRUE)
  out <- paste0(n_keys, if (n_keys == 1L) " value of it is" else " values of it are", " on ", rows, " rows.")
  copy_note <- if (copies == 0L) {
    " None are exact copies."
  } else {
    paste0(" ", copies, if (copies == 1L) " row is an exact copy" else " rows are exact copies",
           " of another; dplyr::distinct() removes ", if (copies == 1L) "it." else "them.")
  }
  out <- paste0(out, copy_note)
  if (length(differs)) {
    shown <- utils::head(differs, show)
    out <- paste0(out, " Columns that differ within a repeated key (keys affected): ",
                  paste0(names(shown), " (", shown, ")", collapse = ", "),
                  if (length(differs) > show) paste0(", and ", length(differs) - show, " more"), ".")
  }
  out
}

# A registered dataset's version: its dated parquet (design 2), its pinned
# release, or, for an unconverted registration, its checksum.
.dataset_version <- function(cfg, name, manifest) {
  contract <- .study_dataset(cfg, name)
  if (!is.null(contract$release)) return(contract$release$release_id)
  hit <- Filter(function(e) identical(e$file, contract$built), manifest$datasets)
  if (!length(hit)) return(NA_character_)
  if (.is_versioned(hit[[1L]])) hit[[1L]]$parquet else hit[[1L]]$sha256
}

.parent_versions <- function(cfg, parents, manifest) {
  stats::setNames(lapply(parents, function(p) .dataset_version(cfg, p, manifest)), parents)
}

# Order datasets so each comes after every parent it was combined from (a
# post-order walk over parents; study_config() has already refused a cycle).
# A parent outside `targets` is not added: it is not being updated.
.parents_first <- function(cfg, targets) {
  visit <- function(out, name) {
    if (name %in% out) return(out)
    for (p in .study_dataset(cfg, name)$parents) if (p %in% targets) out <- visit(out, p)
    c(out, name)
  }
  Reduce(visit, targets, character())
}

# A parent registered before dated versions is recorded by its source's
# checksum. Migrating it unchanged converts that same source, so its current
# version, whose source_sha256 is the recorded checksum, holds the same data.
.migrated_unchanged <- function(cfg, name, manifest, recorded) {
  built <- .study_dataset(cfg, name)$built
  hit <- Filter(function(e) identical(e$file, built), manifest$datasets)
  length(hit) > 0L && .is_versioned(hit[[1L]]) && identical(hit[[1L]]$source_sha256, recorded)
}

# The parents of a combined dataset whose version now differs from the one
# recorded in its manifest entry. A parent recorded or found without a version
# (NA), or an entry that records no parent versions at all, is never current:
# it reads as "unrecorded", so update_manifest() has something to clear.
.stale_parents <- function(cfg, name, entry, manifest) {
  contract <- .study_dataset(cfg, name)
  empty <- data.frame(parent = character(), recorded = character(), current = character())
  if (!identical(contract$kind, "combined")) return(empty)
  rows <- lapply(contract$parents, function(p) {
    recorded <- as.character(entry$parent_versions[[p]] %||% NA_character_)
    current <- as.character(.dataset_version(cfg, p, manifest))
    if (!is.na(recorded) && !is.na(current) &&
          (identical(recorded, current) || .migrated_unchanged(cfg, p, manifest, recorded))) {
      return(NULL)
    }
    data.frame(parent = p, recorded = if (is.na(recorded)) "unrecorded" else recorded,
               current = if (is.na(current)) "unregistered" else current)
  })
  rows <- Filter(Negate(is.null), rows)
  if (!length(rows)) empty else do.call(rbind, rows)
}

# The words for one context, built from parts so each reads naturally:
# "read" is a job that has just used the older data, "status" an audit line,
# "update" a line in update_manifest()'s report. Each ends with the fix, which
# for a release-aware dataset starts with removing its retired release: block.
.parent_changed_text <- function(contract, stale, context = c("read", "status", "update")) {
  context <- match.arg(context)
  was <- paste0(stale$parent, " was ", stale$recorded, " and is now ", stale$current, collapse = "; ")
  # update_manifest() skips a release-aware dataset until its release: block is removed.
  fix <- if (is.null(contract$release)) {
    paste0("rebuild ", contract$built, " with the job or script that writes it, then run ",
           "hvtiRutilities::update_manifest().")
  } else {
    paste0("remove the release: block from _study.yml, rebuild ", contract$built, ", then run ",
           "hvtiRutilities::update_manifest(), which registers the file as a dated version.")
  }
  switch(context,
    read = paste0(contract$dataset, " (", contract$built, ") was built from older versions of its parents: ", was,
                  ". This job used the older combined data. To update it, ", fix),
    status = paste0("built from older versions of its parents: ", was, ". To update it, ", fix),
    update = paste0(contract$dataset, " is out of date (", contract$built, "): built from older versions of its ",
                    "parents: ", was, ". To update it, ", fix)
  )
}

.parent_changed_condition <- function(contract, stale) {
  structure(
    class = c("hvtiRutilities_parent_changed", "hvtiRutilities_out_of_date", "message", "condition"),
    list(message = paste0(.parent_changed_text(contract, stale, "read"), "\n"), call = NULL)
  )
}
