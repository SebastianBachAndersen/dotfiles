; extends

; Color the class in `new Foo()` like other class names (green), as VS Code
; and PhpStorm do. nvim-treesitter captures it as @constructor (blue).
(object_creation_expression
  [
    (name) @type
    (qualified_name
      (name) @type)
    (relative_name
      (name) @type)
  ])
