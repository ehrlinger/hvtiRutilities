* `register_data()` and `update_manifest()` say more when the key repeats:
  how many key values repeat and on how many rows, how many of those rows are
  exact copies, and which other columns differ within a repeated key, with
  the number of keys each affects. Counts and column names only, never a
  value. Before, the message gave one count and suggested adding a date.
