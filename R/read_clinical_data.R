# One-shot deprecation flags, keyed by name. An environment rather than a
# package variable so a warning fires once per session rather than once per
# call: a study reading forty datasets should be told once.
.hvti_deprecated <- new.env(parent = emptyenv())

#' Read and prepare a clinical dataset in one step
#'
#' @description
#' A convenience wrapper that detects the file type, reads the data with the
#' appropriate reader, and optionally runs [r_data_types()] to
#' convert column types. This saves novice users from having to remember
#' which package reads which format and ensures labels are preserved.
#'
#' Supported formats:
#' \describe{
#'   \item{`.sas7bdat`}{SAS datasets via `haven::read_sas()`}
#'   \item{`.csv`}{Comma-separated files via `utils::read.csv()` with
#'     `check.names = FALSE`, so column names are preserved exactly as
#'     written in the file (spaces, hyphens, and special characters are not
#'     silently converted to `.`).}
#'   \item{`.xlsx`, `.xls`}{Excel workbooks via
#'     `readxl::read_excel()`}
#'   \item{`.rds`}{R serialized objects via `readRDS()`}
#'   \item{`.rda`, `.RData`}{R data files via `load()`. The file must hold
#'     exactly one data frame, which is returned; other objects saved with
#'     it, such as a list of labels, are ignored.}
#'   \item{`.parquet`}{Parquet files via `arrow::read_parquet()`. Needs
#'     the arrow package, which is suggested rather than imported; without
#'     it, [study_need()] installs it or says how.}
#' }
#'
#' @details
#' **SAS format catalogs.** A `.sas7bdat` file stores a format's
#' *name* -- `YESNOF.` -- and not its values. The code-to-text
#' mapping lives in a separate `.sas7bcat` catalog. Without one, reading
#' a SAS dataset yields numeric codes and no value labels, however the read is
#' written, and no amount of downstream work can recover text that never
#' arrived. Pass `catalog_file` to read the two together.
#'
#' A catalog on its own is only half the journey. With
#' `convert_types = TRUE`, [r_data_types()] discards value
#' labels unless `use_value_labels = TRUE` is passed through `...`,
#' so supplying a catalog without it warns.
#'
#' **Column types depend on the format.** Each reader decides its own
#' types, and `read_clinical_data()` does not reconcile them:
#' \itemize{
#'   \item `.sas7bdat`: a date-formatted variable is `Date`, and a
#'     formatted numeric is `haven_labelled` when a catalog is read.
#'   \item `.xlsx`, `.xls`: a date cell is `POSIXct`, not
#'     `Date`, and every number is double.
#'   \item `.csv`: a date is *character*. With
#'     `convert_types = TRUE` it then becomes a factor, as every character
#'     column does; convert it with `as.Date()` first, or name it in
#'     `skip_cols`.
#'   \item `.rds`, `.parquet`: the types that were written.
#' }
#' [r_data_types()] never alters a `Date` or `POSIXct`
#' column.
#'
#' **The dots go to `r_data_types()` only.** Reader options --
#' `sheet`, `na`, `skip` -- are not passed to the reader. A
#' name in `...` that [r_data_types()] does not take is an
#' error, and so is any argument in `...` when `convert_types` is
#' `FALSE`, since it would otherwise be dropped without effect.
#'
#' @param file Character. Path to the dataset file.
#' @param convert_types Logical. Apply [r_data_types()] to the data
#'   after reading. Defaults to `FALSE`: the file is returned as read.
#'   `TRUE` converts any two-valued numeric column to logical, which is
#'   wrong for 0/1 event and censoring flags, so type conversion belongs to a
#'   declared variable-derivation step rather than to reading.
#' @param ... Additional arguments passed to [r_data_types()]
#'   (e.g., `factor_size`, `skip_cols`, `binary_factor`,
#'   `use_value_labels`). Must be named. An error when
#'   `convert_types = FALSE`, or for a name `r_data_types()` does
#'   not take.
#' @param catalog_file Character. Path to a SAS format catalog
#'   (`.sas7bcat`), passed to `haven::read_sas()`. Defaults to
#'   `NULL`, which is what was read before this argument existed, so no
#'   existing call changes. Only valid for a `.sas7bdat` data file;
#'   supplying one with any other format is an error rather than a silent
#'   no-op. Must be named, because it follows `...`.
#'
#' @return A data frame with labels preserved and (optionally) types
#'   converted.
#'
#' @seealso [r_data_types()] for details on type conversion,
#'   [label_map()] to extract labels after reading.
#'
#' @export
#'
#' @examples
#' # Read a CSV
#' tmp <- tempfile(fileext = ".csv")
#' write.csv(mtcars, tmp, row.names = FALSE)
#' dta <- read_clinical_data(tmp, convert_types = FALSE)
#' str(dta[, 1:5])
#' unlink(tmp)
#'
#' # Read without type conversion
#' tmp <- tempfile(fileext = ".csv")
#' write.csv(mtcars, tmp, row.names = FALSE)
#' dta_raw <- read_clinical_data(tmp, convert_types = FALSE)
#' str(dta_raw[, 1:5])
#' unlink(tmp)
#'
#' # Read an RDS file
#' tmp <- tempfile(fileext = ".rds")
#' saveRDS(iris, tmp)
#' dta <- read_clinical_data(tmp, convert_types = TRUE, factor_size = 5)
#' str(dta)
#' unlink(tmp)
read_clinical_data <- function(file, convert_types = FALSE, ...,
                               catalog_file = NULL) {
  if (missing(convert_types) && is.null(.hvti_deprecated$convert_types)) {
    .hvti_deprecated$convert_types <- TRUE
    warning(
      "read_clinical_data(): 'convert_types' now defaults to FALSE, so ",
      "columns are returned as read. It previously defaulted to TRUE, which ",
      "converted any two-valued numeric column to logical -- including 0/1 ",
      "event and censoring flags. Pass convert_types = TRUE to restore the ",
      "old behaviour, or FALSE to silence this warning.",
      call. = FALSE
    )
  }

  # The dots reach r_data_types() and nothing else, so a reader option such as
  # sheet = 2 or na = "." used to vanish without a word when convert_types was
  # FALSE, and failed as an opaque "unused argument" when it was TRUE.
  dots <- list(...)
  if (length(dots)) {
    dot_names <- names(dots)
    if (is.null(dot_names) || any(!nzchar(dot_names))) {
      stop("read_clinical_data(): arguments in `...` must be named; they are ",
           "passed to r_data_types().", call. = FALSE)
    }
    if (!isTRUE(convert_types)) {
      stop("read_clinical_data(): `...` (", paste(dot_names, collapse = ", "),
           ") is passed only to r_data_types(), which does not run when ",
           "`convert_types` is FALSE. Drop them, or pass convert_types = TRUE.",
           call. = FALSE)
    }
    unknown <- setdiff(dot_names, setdiff(names(formals(r_data_types)), "data"))
    if (length(unknown)) {
      stop("read_clinical_data(): r_data_types() has no argument ",
           paste0("`", unknown, "`", collapse = ", "), ". Arguments in `...` ",
           "are not passed to the file reader, so reader options such as ",
           "`sheet` or `na` cannot be set here; read the file directly instead.",
           call. = FALSE)
    }
  }

  # Supplying a catalog states an intent -- the code-to-text mapping is
  # wanted -- and r_data_types() discards it unless use_value_labels is TRUE.
  # Reading a catalog and then throwing away what it decoded is the silent
  # loss this argument exists to end, so it is named rather than left to the
  # once-per-session warning in r_data_types(), which may already be spent.
  # The test is on the VALUE, not on whether the name was passed. An explicit
  # use_value_labels = FALSE alongside a catalog is the same waste as omitting
  # it -- the catalog is read and everything it decoded is then thrown away --
  # and both escapes named in the message are honest: dropping catalog_file
  # yields byte-identical output, since a catalog whose labels are zapped
  # changes nothing.
  if (!is.null(catalog_file) && isTRUE(convert_types) &&
        !isTRUE(list(...)[["use_value_labels"]])) {
    warning(
      "read_clinical_data(): a 'catalog_file' was supplied, but ",
      "'use_value_labels' is not TRUE, so r_data_types() will convert the ",
      "value labels the catalog decoded back to their numeric codes and ",
      "discard the level text. Pass use_value_labels = TRUE to keep it, or ",
      "drop catalog_file -- without it the result is the same.",
      call. = FALSE
    )
  }

  if (!is.character(file) || length(file) != 1L) {
    stop("'file' must be a single file path.", call. = FALSE)
  }
  if (!file.exists(file)) {
    stop("File not found: ", file, call. = FALSE)
  }

  ext <- tolower(tools::file_ext(file))

  if (!is.null(catalog_file)) {
    if (!is.character(catalog_file) || length(catalog_file) != 1L) {
      stop("'catalog_file' must be a single file path.", call. = FALSE)
    }
    if (ext != "sas7bdat") {
      stop("'catalog_file' only applies to .sas7bdat files; '", file,
           "' is .", ext, ". A format catalog is a SAS artefact and no ",
           "other reader can use one.", call. = FALSE)
    }
    if (!file.exists(catalog_file)) {
      # Named as the catalog rather than reusing "File not found": with two
      # path arguments, a caller cannot act on a message that does not say
      # which of them is missing.
      stop("Format catalog not found: ", catalog_file, call. = FALSE)
    }
  }

  if (!nzchar(ext))
    stop(
      "Cannot determine file type: '", file, "' has no extension. ",
      "Supported formats: .sas7bdat, .csv, .xlsx, .xls, .rds, .rda, .RData, .parquet",
      call. = FALSE
    )

  data <- switch(
    ext,
    sas7bdat = haven::read_sas(file, catalog_file = catalog_file),
    csv      = utils::read.csv(file, stringsAsFactors = FALSE,
                               check.names = FALSE),
    xlsx     = ,
    xls      = readxl::read_excel(file),
    rds      = readRDS(file),
    rda      = ,
    rdata    = .read_rdata(file),
    parquet  = {
      if (!requireNamespace("arrow", quietly = TRUE)) study_need("arrow", caller = "read_clinical_data")
      arrow::read_parquet(file, mmap = FALSE)
    },
    stop(
      "Unsupported file type: '.", ext, "' in '", file, "'. ",
      "Supported formats: .sas7bdat, .csv, .xlsx, .xls, .rds, .rda, .RData, .parquet",
      call. = FALSE
    )
  )

  # Ensure we always return a plain data.frame
  data <- as.data.frame(data)
  if (identical(ext, "sas7bdat")) data <- .haven_meta_to_attrs(data)

  if (convert_types) {
    data <- r_data_types(data, ...)
  }

  data
}

# haven 2.6.0 moved a SAS column's format from the plain `format.sas`
# attribute into an S7 `haven_meta` object, on each column and on the frame.
# arrow drops that object, so a parquet written from the frame fails the
# identical() round-trip check, and dataset_schema() and proc_contents(),
# which read `format.sas`, would record no format. Restore `format.sas` from
# the object and drop it. S7 keeps properties as attributes, so this reads
# them without depending on S7. A frame from haven < 2.6 passes unchanged.
.haven_meta_to_attrs <- function(data) {
  attr(data, "haven_meta") <- NULL
  for (i in seq_along(data)) {
    x <- data[[i]]
    meta <- attr(x, "haven_meta", exact = TRUE)
    if (is.null(meta)) next
    fmt <- attr(meta, "format", exact = TRUE)
    if (is.null(attr(x, "format.sas", exact = TRUE)) &&
          is.character(fmt) && length(fmt) == 1L && !is.na(fmt) && nzchar(fmt)) {
      attr(x, "format.sas") <- fmt
    }
    attr(x, "haven_meta") <- NULL
    data[[i]] <- x
  }
  data
}

# An .rda/.RData file holds named objects rather than one value. The dataset is
# its one data frame; anything saved beside it (labels, a codebook) is ignored.
# None, or more than one, is ambiguous, so the reader names what it found.
# `caller` prefixes the message with the function that refused the file and
# says nothing was written, for a caller that writes only after reading.
.read_rdata <- function(file, caller = NULL) {
  refuse <- function(...) {
    stop(if (!is.null(caller)) paste0(caller, "(): "), ..., if (!is.null(caller)) " Nothing was written.",
         call. = FALSE)
  }
  env <- new.env(parent = emptyenv())
  # A file that is not an R save warns ("has magic number") before it errors;
  # the error says it all, so warnings are held back and passed on only after
  # a load that worked.
  held <- new.env(parent = emptyenv())
  held$warnings <- list()
  objects <- tryCatch(
    withCallingHandlers(load(file, envir = env), warning = function(w) {
      held$warnings <- c(held$warnings, list(w))
      invokeRestart("muffleWarning")
    }),
    error = function(e) {
      refuse(basename(file), " is not an R data file (.rda/.RData) that load() can read: ", conditionMessage(e), ".")
    }
  )
  for (w in held$warnings) warning(w)
  frames <- objects[vapply(objects, function(o) is.data.frame(env[[o]]), logical(1))]
  if (length(frames) != 1L) {
    found <- if (length(frames)) {
      paste0(length(frames), " data frames (", paste(frames, collapse = ", "), ")")
    } else {
      paste0("no data frame (it holds ", if (length(objects)) paste(objects, collapse = ", ") else "nothing", ")")
    }
    refuse(basename(file), " holds ", found, ". A dataset file must hold exactly one data frame; save the one ",
           "to read on its own, or as an .rds.")
  }
  env[[frames]]
}
