* `study_setup()` now turns off `.RData` restore and save in an existing `.Rproj` that leaves them at `Default` or leaves
  them out, so an adopted study no longer follows the user's global RStudio setting. An explicit `Yes` is kept, and an
  `.Rproj` that is a symbolic link is left alone with a message. The files changed are named in the new
  `"rproj_workspace"` attribute.
