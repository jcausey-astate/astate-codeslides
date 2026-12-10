// Quarto metadata bridge for A-State CS Typst template

// `---` starts a new slide that inherits the current slide's title bar.
#let horizontalrule = continuation-slide()

#show: template.with(
$if(title)$
  title: [$title$],
$endif$
$if(subtitle)$
  subtitle: [$subtitle$],
$endif$
$if(by-author)$
  authors: (
$for(by-author)$
$if(it.name.literal)$
    ( name: [$it.name.literal$] ),
$endif$
$endfor$
  ),
$endif$
$if(institute)$
  institute: [$for(institute)$$institute$$sep$, $endfor$],
$endif$
$if(textbook)$
  textbook: [$textbook$],
$endif$
$if(date)$
  date: [$date$],
$endif$
$if(course)$
  course: [$course$],
$endif$
$if(footer)$
  footer: [$footer$],
$endif$
$if(code-scale)$
  code-scale: $code-scale$,
$endif$
$if(decktitle)$
  decktitle: [$decktitle$],
$endif$
)
