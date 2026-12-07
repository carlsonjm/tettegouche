# Third-party icon assets

The action glyphs in `lucide/` are a pinned subset of Lucide
`lucide-static` version 1.46.0. Lucide is licensed under ISC; inherited Feather
icons retain their MIT notice. The complete upstream notice is in
`lucide/LICENSE`. No provider, application, file, or MIME identity icons are
replaced by this subset.

Vendored SVG roots set `color="#F8F8FF"` (Ghost White) so Qt resolves the upstream `currentColor` strokes consistently; path geometry is unchanged.

The panel widget's magnifier look draws Lucide's `search` geometry in
`applet/main.qml` rather than from a file, under the same notice.

`suite/` holds the suite's own marks, not Lucide: the Notes mark and the
window set's `shuffle-expand`, `shuffle-make-smaller`, `shuffle-pop-out`,
`shuffle-close`, `shuffle-add` and `shuffle-more`. The window set draws a direction as one chevron in a rounded
2.25 line and an action on a thing as one lit piece over a faint one, Ghost
White at half; the same names mean the same action in every component.
