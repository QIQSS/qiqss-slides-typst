# QIQSS Presentation Slides Template

This typst template is made for the QIQSS research group in Université de Sherbrooke.
It can serve as example for anyone not a member of the group.

This template was made using [touying](https://github.com/touying-typ/touying).
Refer to the example in the `template/` folder for the usage of the template.

## Local installation

To use locally you can simply download the assets and the `lib.typ` file and place them
in your project. You would then import the template as
```typst
#import "lib.typ": *
```

You can also use [this small CLI program](https://github.com/yalap13/typi) to install the
template in the typst local data directory. You can then import the template as
```typst
#import "@local/qiqss-slides-typst:0.3.0": *
```

## Now using Typstage 0.3.0 as backend

The Typstage 0.3.0 package allows for html, pdf or bundle (html + pdf + pdf handout) export
of the presentation. This means it is now possible to add animations to the slides or add videos
and gifs (when exporting in html). Refer to [Typstage's documentation](https://loewe1000.github.io/typstage/)
for more information on its functionalities.

With Typst 0.15 or later, run this from the repository root to build the example.

```sh
typst compile --root . --features bundle,html --format bundle template/main.typ out
```

Open `out/talk.html` to present. The example also writes `out/slides.pdf` and a
three-slides-per-page `out/handout.pdf`. In `qiqss-theme.with(...)`, use
`bundle: (html: "talk.html", slides: "slides.pdf", handout: "handout.pdf", per-sheet: 3)`
to choose filenames and the handout layout. Set a filename to `none` to omit that output.
