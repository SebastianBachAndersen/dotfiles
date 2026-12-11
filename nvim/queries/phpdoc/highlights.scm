; extends

; Don't spell check type names in docblocks. nvim-treesitter only does this
; for union types, so a lone `bool` or `\PhpOffice\PhpSpreadsheet\Exception`
; gets underlined.
[
  (array_type)
  (primitive_type)
  (named_type)
  (optional_type)
] @nospell
