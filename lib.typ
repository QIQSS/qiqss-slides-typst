/// QIQSS presentation theme for Typstage. Apply `qiqss-theme` as a show rule.
/// Level-one headings open sections and level-two headings start content slides.

#import "@preview/typstage:0.3.0" as stage
#import "@preview/pinit:0.2.2": *

#let colors = (qiqss-blue: rgb("#0c287b"), udes-green: rgb("#00a759"))
#let neutral-light = rgb("#dadada")

/// This function helps annotate stuff.
///
/// -> context
#let annotate(
  /// The pin number.
  /// -> int
  pin,
  /// Positionning of the annotation.
  /// -> alignment
  pos: bottom + right,
  /// Positionning of the body with respect to the arrow.
  /// -> alignment
  body-pos: right,
  body,
) = context {
  let body-width = measure(body).width
  pinit-point-from(
    pin,
    pin-dx: 0em,
    pin-dy: if pos.y == bottom { 0.5em } else { -1.1em },
    body-dx: if body-pos.x == left { -body-width } else if body-pos.x == right { 0em } else { -body-width / 2 },
    body-dy: if pos.y == bottom { .4em } else { -1.1em },
    offset-dx: if pos.x == left { -2em } else if pos.x == right { 2em } else { 0em },
    offset-dy: if pos.y == bottom { 2.6em } else { -3em },
    body,
  )
}

/// Collect presentation metadata to pass as a positional argument to `qiqss-theme`.
/// -> dictionary
#let config-info(
  /// Named fields such as `title`, `author`, `authors`, `date`, `institution`,
  /// `conference`, and `logo`. An `authors` array supplies the cover's author grid.
  /// -> arguments
  ..fields,
) = fields.named()

/// Carry a slide or directive through markup until `slide-parts` reads it.
/// -> content
#let page-marker(
  /// Record with a `kind` field and the data needed for that kind.
  /// -> dictionary
  value,
) = [#metadata(value) <qiqss-page>]

/// Override the HTML entrance transition for one slide. Place the call after
/// the heading or slide command whose entrance should change.
/// -> content
#let transition(
  /// A Typstage effect name such as `"fade"`, or a transition dictionary.
  /// -> str | dictionary
  kind,
  /// Named effect settings, such as `from: "left"` for a wipe.
  /// -> arguments
  ..options,
) = {
  let spec = (if type(kind) == dictionary { kind } else { (kind: kind) }) + options.named()
  // Let Typstage validate the call now. Store the specification so it also
  // works on whole-slide layouts that have no editable content body.
  let _ = stage.transition(spec, ..options.pos())
  page-marker((kind: "transition", spec: spec))
}

/// Create an unnumbered page using Typstage's title-slide kind. The theme
/// selects the drawing function from the layout stored in this record.
/// -> content
#let special-page(
  /// QIQSS layout name, one of `"cover"`, `"outline"`, or `"end"`.
  /// -> str
  layout,
  /// Message to display when the layout is `"end"`.
  /// -> content | str
  body: [],
) = page-marker(stage.title-slide() + (layout: layout, content: body))

/// Insert a cover using the metadata supplied through `config-info`.
/// -> content
#let title-slide() = special-page("cover")

/// Insert a linked outline of all sections marked for inclusion.
/// -> content
#let outline-slide() = special-page("outline")

/// Insert the closing slide with the configured partner logos.
/// -> content
#let end-slide(
  /// Closing message centered in the blue panel.
  /// -> content | str
  body,
) = special-page("end", body: body)

/// Start a section. As with a level-one heading, `new-section-style`
/// determines whether the audience sees a divider.
/// -> content
#let section-slide(
  /// Section name for the divider, outline, and optional footer.
  /// -> content | str
  title,
) = heading(level: 1, title)

/// Start a content slide by emitting a level-two heading followed by its body.
/// -> content
#let slide(
  /// Heading for the slide's title band.
  /// -> content | str
  title: [],
  /// Slide contents, including any Typstage reveals or animations.
  /// -> content
  body,
) = [#heading(level: 2, title)#body]

/// Mark the start of the appendix. Used as `#show: appendix`, this freezes
/// the footer denominator while subsequent content slides continue counting.
/// -> content
#let appendix(
  /// Presentation markup following the appendix boundary.
  /// -> content
  body,
) = [#page-marker((kind: "appendix")) #body]

/// Split presentation markup into slide records and intervening content runs.
/// -> array
#let slide-parts(
  /// Markup to scan for headings and labeled page markers.
  /// -> content
  body,
) = {
  let parts = ()
  let run = []
  let children = if repr(body.func()) == "sequence" { body.children } else { (body,) }
  for child in children {
    let boundary = if child.func() == heading {
      // Explicit heading calls can supply a level. Markup headings carry their depth.
      let level = child.at("level", default: auto)
      if level == auto { level = child.at("depth", default: 1) }
      if level == 1 {
        (
          stage.section(child.body)
            + (
              outlined: child.at("outlined", default: true)
                and child.at("label", default: none) != <touying:unoutlined>,
            )
        )
      } else if level == 2 { stage.slide(title: child.body) }
    } else if child.func() == metadata and child.at("label", default: none) == <qiqss-page> {
      child.value
    }
    let pieces = if boundary != none { (boundary,) } else if repr(child.func()) == "sequence" {
      slide-parts(child)
    } else if repr(child.func()) == "styled" {
      // A set or show rule can span a slide boundary. Reapply its styles to
      // each surviving content run so adjacent list items still form one list.
      slide-parts(child.child).map(part => if type(part) == content {
        (child.func())(part, child.styles)
      } else { part })
    } else { (child,) }
    for part in pieces {
      if type(part) == dictionary {
        // Flush the preceding markup before emitting the next slide or directive.
        parts.push(run)
        parts.push(part)
        run = []
      } else { run += part }
    }
  }
  parts.push(run)
  parts
}

/// Test whether markup between slide boundaries consists entirely of whitespace.
/// Empty sequences and styled whitespace also pass this check.
/// -> bool
#let blank(
  /// Content run to inspect.
  /// -> content
  it,
) = if repr(it.func()) == "sequence" {
  it.children.all(blank)
} else if repr(it.func()) == "styled" {
  blank(it.child)
} else { it.func() in ([ ].func(), parbreak, linebreak) }

/// Assemble the ordered slide records, including appendix markers, for the theme.
/// -> array
#let collect-slides(
  /// Heading-based presentation markup passed to the show rule.
  /// -> content
  body,
) = {
  let slides = ()
  for part in slide-parts(body) {
    if type(part) == dictionary {
      if part.kind == "transition" {
        // A transition modifies the preceding record and consumes no slide number.
        assert(
          slides.len() > 0 and slides.last().kind != "appendix",
          message: "Place transition() after the heading or command for the slide it introduces.",
        )
        slides.last().transition = part.spec
      } else { slides.push(part) }
    } else if slides.len() > 0 and slides.last().kind == "slide" {
      slides.last().body += part
    } else {
      assert(blank(part), message: "Place slide content under a level-two heading (==).")
    }
  }
  slides
}

/// Place partner logos at the bottom right. An empty list produces no placement.
/// -> content | none
#let display-logos(
  /// Ordered logo images or other displayable content.
  /// -> array
  logos,
  /// Maximum logos per row, a positive integer.
  /// -> int
  per-row,
) = if logos.len() > 0 {
  // The first logo sits in the lower-right corner. Later rows stack above it.
  place(bottom + right, pad(right: 1em, rest: .5em, stack(
    dir: btt,
    spacing: 1em,
    ..logos.chunks(per-row).map(row => stack(dir: rtl, spacing: 1em, ..row)),
  )))
}

/// Draw the cover with the group logo, title, authors, conference, and date.
/// -> content
#let cover(
  /// Presentation metadata after the theme has supplied its field defaults.
  /// -> dictionary
  info,
  /// Partner-logo placement returned by `display-logos`.
  /// -> content | none
  logos,
) = {
  place(top + left, pad(1em, if info.logo == none {
    image("assets/QIQSS_logo_v3.svg", height: 2.5em)
  } else { scale(250%, reflow: true, info.logo) }))
  place(top + left, block(width: 100%, height: 100%, inset: (top: 5em, left: 2.5em))[
    #v(1fr)
    #text(size: 1.8em, info.title)
    #v(.75em)
    #text(size: 1.1em, weight: "medium", if info.authors == none {
      info.author
    } else if info.authors.len() > 0 {
      // Wrap the authors array after four columns, keeping their supplied order.
      grid(
        columns: (auto,) * calc.min(4, info.authors.len()),
        column-gutter: 2em, row-gutter: 1em, ..info.authors
      )
    })
    #v(.75em)
    #if info.conference != none {
      info.conference
      v(.75em)
    }
    #if type(info.date) == datetime { info.date.display() } else { info.date }
    #v(.75fr)
  ])
  logos
}

/// Draw the closing slide with its message in the upper half and partner logos below.
/// -> content
#let closing(
  /// Message to center in the gradient panel.
  /// -> content | str
  body,
  /// Partner-logo placement returned by `display-logos`.
  /// -> content | none
  logos,
) = {
  place(top, block(
    width: 100%,
    height: 90%,
    inset: 1em,
    fill: gradient.linear(
      (colors.qiqss-blue, 0%),
      (colors.qiqss-blue, 10%),
      (colors.qiqss-blue.lighten(50%), 100%),
      angle: -45deg,
    ),
    text(fill: white, size: 1.1em, body),
  ))
  logos
}

/// Format a section title consistently for the outline, divider, and footer.
/// -> content | str
#let numbered-title(
  /// Typst numbering pattern or function. Use `none` to omit the prefix.
  /// -> str | function | none
  pattern,
  /// One-based section number passed to the numbering pattern.
  /// -> int
  n,
  /// Section heading following the optional prefix.
  /// -> content | str
  title,
) = {
  if pattern != none {
    numbering(pattern, n)
    h(.3em)
  }
  title
}

/// Draw a section divider with a centered heading and presentation progress bar.
/// -> content
#let divider(
  /// Formatted section title, including any numbering.
  /// -> content | str
  title,
  /// Fraction of the main presentation completed, from zero to one.
  /// -> int | float
  progress,
) = {
  let bar = grid(
    columns: (progress * 100%, 1fr),
    rows: 3pt,
    grid.cell(fill: colors.qiqss-blue)[],
    grid.cell(fill: colors.qiqss-blue.lighten(50%))[],
  )
  place(top, rect(width: 100%, height: 100%, fill: neutral-light, stroke: none))
  place(top, block(width: 100%, height: 100%, inset: (x: 1.5em, top: 4em, bottom: 5em), align(center + horizon, pad(
    x: 20%,
    stack(spacing: 1em, text(size: 1.5em, title), bar),
  ))))
}

/// Draw the linked section outline. A divider highlights the current section,
/// while a standalone outline displays all included entries at full contrast.
/// -> content
#let agenda(
  /// Heading displayed above the outline.
  /// -> content | str
  title,
  /// Group logo for the light background.
  /// -> content
  logo,
  /// Section records with `number`, `title`, `outlined`, and optional link destination `target`.
  /// -> array
  sections,
  /// One-based section to highlight, or `none` for a standalone outline.
  /// -> int | none
  current,
  /// Numbering pattern forwarded to `numbered-title`.
  /// -> str | function | none
  pattern,
) = {
  let header = grid(
    columns: (1fr, auto),
    align: (left, right),
    title, logo,
  )
  let entries = sections
    .filter(s => s.outlined)
    .map(s => {
      let title = numbered-title(pattern, s.number, s.title)
      if s.target != none {
        // Step-by-step PDF output can repeat a slide's target. Link to its first page.
        title = context {
          // Each bundle output has its own copy of the section targets.
          let docs = query(selector(document).before(here()))
          let targets = if docs.len() == 0 { query(s.target) } else {
            query(selector(s.target).within(docs.last().location()))
          }
          if targets.len() > 0 { link(targets.first().location(), title) } else { title }
        }
      }
      let ink = if current == none or current == s.number { black } else { black.transparentize(70%) }
      [#v(.5em)#text(fill: ink, title)#parbreak()]
    })
    .join()

  place(top, rect(width: 100%, height: 100%, fill: neutral-light, stroke: none))
  place(top, block(width: 100%, height: 3.2em, align(horizon, text(size: 1.5em, pad(x: .7em, header)))))
  place(top, block(width: 100%, height: 100%, inset: (x: 2.5em, top: 4em, bottom: 2em), align(horizon, text(
    size: 1.2em,
    weight: "medium",
    if entries != none {
      layout(size => {
        // Measure the entries at the available width before choosing up to three columns.
        let count = calc.clamp(calc.ceil(measure(width: size.width, entries).height / size.height), 1, 3)
        if count == 1 { entries } else { columns(count, entries) }
      })
    },
  ))))
}

/// Emit the requested documents inside a Typst bundle using one prepared presentation.
/// At least one output filename is required.
/// -> content
#let export-bundle(
  /// Bound Typstage presentation function accepting a `handout` override.
  /// -> function
  render,
  /// Slide PDF pagination mode, either `"slide"` or `"step"`.
  /// -> str
  pages,
  /// HTML talk filename, or `none` to omit it.
  /// -> str | none
  html: "talk.html",
  /// Slide PDF filename, or `none` to omit it.
  /// -> str | none
  slides: "slides.pdf",
  /// Handout PDF filename, or `none` to omit it.
  /// -> str | none
  handout: none,
  /// Slides per handout page, from one to six.
  /// -> int
  per-sheet: 3,
) = {
  assert((html, slides, handout).any(name => name != none), message: "Select at least one bundle output.")
  // Use Typstage's output order so reveal measurements agree with standalone exports.
  let html-first = slides != none and pages == "step"
  if html != none and html-first { document(html, render()) }
  if slides != none { document(slides, render(handout: false)) }
  if handout != none { document(handout, render(handout: per-sheet)) }
  if html != none and not html-first { document(html, render()) }
}

/// Apply the QIQSS theme to a heading-based deck with `#show: qiqss-theme.with(...)`.
/// Pass `config-info(...)` as a positional argument to supply presentation metadata.
/// The compilation target selects the standalone presentation or the bundle.
/// -> content
#let qiqss-theme(
  /// Slide aspect ratio, either `"16-9"` or `"4-3"`.
  /// -> str
  aspect-ratio: "16-9",
  /// Typst language code used for the deck's text.
  /// -> str
  language: "fr",
  /// Body and heading font. Pass an ordered list of families for fallbacks.
  /// -> str | array | dictionary
  text-font: "IBM Plex Sans",
  /// Font for mathematical expressions. An ordered list can include fallback math fonts.
  /// -> str | array | dictionary
  math-font: "New Computer Modern Math",
  /// Left footer field. Choose `"conference"`, `"author"`, `"institution"`, `"email"`, or `none`.
  /// -> str | none
  footer-left: "conference",
  /// Center footer field. Choose `"section"`, `"email"`, or `none`.
  /// -> str | none
  footer-center: "section",
  /// Contact text displayed when either footer field selects `"email"`.
  /// -> str | content | none
  email: none,
  /// Heading for the standalone and section outlines.
  /// -> str | content
  outline-title: [Presentation outline],
  /// Insert a progressive outline with `"outline"` or a progress-bar divider
  /// with `"title"`. Use `none` to advance directly to the section's content.
  /// -> str | none
  new-section-style: none,
  /// Partner logo images placed on the cover and closing slide.
  /// -> array
  partner-logos: (),
  /// Maximum logos per row. Supply one positive integer or separate limits
  /// for the two layouts, for example `(title: 4, end: 8)`.
  /// -> int | dictionary
  num-logos-per-row: 4,
  /// Typst numbering pattern or function for section titles. Use `none` for plain titles.
  /// -> str | function | none
  section-numbering: "1.",
  /// Logo for the blue header band. With `none`, use the configured group logo
  /// if supplied, otherwise the bundled white QIQSS logo.
  /// -> content | none
  dark-bg-logo: none,
  /// Default HTML slide transition as an effect name or configuration dictionary.
  /// -> str | dictionary
  transition: "fade",
  /// Default duration of an HTML slide transition in milliseconds.
  /// -> int
  transition-duration: 420,
  /// Bundle output settings. Supported keys are `html`, `slides`, `handout`,
  /// and `per-sheet`. See `export-bundle` for defaults.
  /// -> dictionary
  bundle: (:),
  /// One optional positional metadata dictionary from `config-info`. Named
  /// options such as `pages` and `handout` pass through to Typstage.
  /// -> arguments
  ..options,
  /// Deck markup containing section headings, content slides, and whole-slide commands.
  /// -> content
  body,
) = {
  assert(aspect-ratio in ("16-9", "4-3"))
  assert(new-section-style in (none, "outline", "title"))
  assert(footer-left in (none, "conference", "author", "institution", "email"))
  assert(footer-center in (none, "section", "email"))
  assert(options.pos().len() <= 1, message: "Pass presentation metadata in config-info().")
  // Supply all metadata keys used by the layouts before applying the author's values.
  let info = (
    (title: [], author: [], authors: none, date: none, logo: none, institution: none, conference: none)
      + options.pos().at(0, default: (:))
  )
  // Normalize the shared row limit so each layout can read its own limit by name.
  let per-row = if type(num-logos-per-row) == int {
    (title: num-logos-per-row, end: num-logos-per-row)
  } else { num-logos-per-row }
  for key in ("title", "end") {
    assert(
      type(per-row.at(key)) == int and per-row.at(key) > 0,
      message: "Each logo row must have a positive number of columns.",
    )
  }
  let logo = if info.logo != none { info.logo } else { image("assets/QIQSS_logo_v3.svg", height: 1em) }
  let header-logo = if dark-bg-logo != none { dark-bg-logo } else if info.logo != none {
    info.logo
  } else { image("assets/QIQSS_logo_v3_white.svg", height: 1em) }

  let deck = ()
  let sections = ()
  let slide-sections = ()
  let main-total = none
  // When dividers are hidden, the first content slide becomes the outline
  // destination. Keep its section available for the running footer as well.
  for s in collect-slides(body) {
    if s.kind == "appendix" {
      // Capture the denominator here. Appendix content still advances the numerator.
      main-total = slide-sections.len()
    } else if s.kind == "section" {
      let n = sections.len() + 1
      let target = label("qiqss-section-" + str(n))
      sections.push((number: n, title: s.title, outlined: s.outlined, target: none))
      if new-section-style != none and s.outlined {
        sections.last().target = target
        deck.push(s + (target: target))
      }
    } else if s.kind == "slide" {
      // Entry n - 1 holds the section for content slide n. Zero means no section yet.
      slide-sections.push(sections.len())
      if sections.len() > 0 and sections.last().target == none {
        let target = label("qiqss-section-" + str(sections.len()))
        sections.last().target = target
        s.body = [#metadata(none)#target] + s.body
      }
      deck.push(s)
    } else if s.layout == "cover" {
      deck.push(s + (title: info.title, author: info.author, date: info.date))
    } else { deck.push(s) }
  }
  let total = if main-total == none { slide-sections.len() } else { main-total }
  let width = if aspect-ratio == "16-9" { 297mm } else { 280mm }
  let height = width * (if aspect-ratio == "16-9" { 9 / 16 } else { 3 / 4 })
  // Typstage scales theme lengths with canvas width. The source template uses
  // the same 16 pt type and physical margins on both presentation papers.
  let unit = 16pt * (stage.slide-width / width)
  let theme = stage.theme(
    font: text-font,
    size: unit,
    title-size: 1.5 * unit,
    weight: "medium",
    strong: colors.qiqss-blue,
    accent: colors.qiqss-blue,
    paper: white,
    ink: black,
    header: "band",
    band-height: 3.2 * unit,
    head-gap: .8 * unit,
    foot-gap: 2 * unit,
    footer: "center",
    progress: "none",
    // Typstage uses one unnumbered slide kind for all three whole-page layouts.
    title-slide: (t, s, geo) => {
      if s.layout == "cover" { cover(info, display-logos(partner-logos, per-row.title)) } else if (
        s.layout == "outline"
      ) { agenda(outline-title, logo, sections, none, section-numbering) } else {
        closing(s.content, display-logos(partner-logos, per-row.end))
      }
    },
    section: (t, s, geo) => {
      // Anchor outline links on the divider regardless of which layout is drawn.
      place(top, [#metadata(none)#s.target])
      if new-section-style == "outline" {
        agenda(outline-title, logo, sections, s.number, section-numbering)
      } else {
        context {
          let progress = if total == 0 { 1 } else { calc.min(stage.info().slide.number / total, 1) }
          divider(numbered-title(section-numbering, s.number, s.title), progress)
        }
      }
    },
  )
  set text(lang: language)
  // Copy compatible metadata into the exported document as well as the visible cover.
  set document(title: info.title)
  set document(date: info.date) if type(info.date) == datetime
  set document(author: info.author) if type(info.author) in (str, array)
  set document(author: info.author.text) if type(info.author) == content and info.author.func() == text
  show math.equation: set text(font: math-font)
  // The band uses an 18 pt inset while the slide body uses 24 pt.
  show <ts-slide-title>: it => move(dx: -6pt, block(width: 100% + 12pt, grid(
    columns: (1fr, auto),
    column-gutter: 2em,
    align: (left + horizon, right + horizon),
    it, header-logo,
  )))
  show <ts-slide-footer>: _ => context {
    let n = stage.info().slide.number
    let section = slide-sections.at(n - 1)
    let fields = (
      info
        + (
          email: email,
          section: if section > 0 {
            numbered-title(section-numbering, section, sections.at(section - 1).title)
          },
        )
    )
    /// Look up a footer value in this slide's metadata and section context.
    /// -> content | str | none
    let field(
      /// Selected field name, or `none` for an empty footer cell.
      /// -> str | none
      key,
    ) = if key != none { fields.at(key) }
    // Typstage places a centered footer 13 scaled points above the bottom edge.
    move(dy: 13pt * (width / stage.slide-width), block(
      width: width,
      height: 22.4pt,
      fill: neutral-light,
      inset: (x: 7.2pt),
      align(horizon, text(size: 14.4pt, fill: black, grid(
        columns: (1fr, 1fr, 1fr),
        align: (left, center, right),
        field(footer-left), field(footer-center), [#n / #total],
      ))),
    ))
  }
  // Bind the slide records and geometry once so each export uses the same deck.
  let render = stage.presentation.with(
    ..deck,
    theme: theme,
    width: width,
    height: height,
    margin: (x: 24pt, top: 51.2pt, bottom: 32pt),
    section-back: none,
    transition: transition,
    transition-duration: transition-duration,
    ..options.named(),
  )
  context if target() == "bundle" {
    export-bundle(render, options.named().at("pages", default: "slide"), ..bundle)
  } else { render() }
}
