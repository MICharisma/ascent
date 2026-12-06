# Text voters write for others to read keeps only characters that show. These
# make the stored text read differently from how it displays:
#
# - direction embeddings, overrides and isolates (U+202A–U+202E, U+2066–U+2069),
#   which reverse letters and carry past a name into the text beside it
# - the zero-width space (U+200B), word joiner (U+2060) and byte-order mark
#   (U+FEFF), which split a word without changing how it looks
#
# Zero-width joiners and non-joiners stay: emoji sequences and Persian spelling
# need them. Right-to-left scripts display correctly without the rest.
module PlainText
  HIDDEN = /[\u200B\u202A-\u202E\u2060\u2066-\u2069\uFEFF]/

  NORMALIZER = ->(value) { value.gsub(HIDDEN, "") }
end
