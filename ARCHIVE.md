# Archived engine-side theme data (`data/themes/`)

This branch preserves the per-flavor theme records that lived in
metanorma-document's `data/themes/` until the asset-free-engine strip
(metanorma-document#219) removed them. It is a **read-only historical
archive**: nothing consumes it at render time, and it must not be
merged back to `main`.

## Why this branch exists

The theme-data migration moved flavor theme records to
[metanorma-taste](https://github.com/metanorma/metanorma-taste)
(`data/<flavor>/theme.yaml`), which today has homes for a first batch
of flavors only (cie, csa, dsa, elf, enosema, evs, iala, icc, jcgm,
mbxif, oiml, oiml-cs, pdfa, swf, wmo). When the strip deleted
`data/themes/*`, the flavors **without** a taste home lost their
records: their rendered themes now fall back to their base flavor's
palette. The gap, its inventory and the fix plan are tracked as
metanorma-taste#408 ("Theme data lost for ~20 flavors").

The records below are the source material for building those missing
taste homes. Palette keys are schema-compatible with the taste gem's
conventions (see `data/icc/theme.yaml` there) and can be ported as-is;
logo and template records need the audited record form established in
metanorma-taste#344 and #346 (logo records with the `lang` dimension,
derived asset filenames, honest gap documentation rather than
substitution).

## What is here

43 records, last state on the mn-1.19 integration branch
(`integration/mn-1.19`, commit `7d2384e5`, 2026-12-10):

| record | notes |
|---|---|
| `bipm.yaml` … `ogc.yaml`, `ribose.yaml` (single-file flavors) | flavor-named files |
| `<flavor>/theme.yaml` (directory flavors) | bsi, csa, csand, csd, document, dsa, elf, enosema, evs, generic, iec, iho, iso, itu, jcgm, jis, m3aawg, m3d, mbxif, mpfa, mpfd, nist, oiml, oiml-cs, pdfa, plateau, standoc, swf, un, vg, vsd, wmo |

Each record carries the flavor's palette keys (`primary`, `accent`,
`gradient`, `header_background`, `cover_background`, note/example
colors, …), plus logo declarations, cover/intro template names and
asset references where the flavor declared them.

## Using it

- To build a missing taste home for flavor `X`: start from
  `data/themes/X` (or `X.yaml`) here, take the palette block verbatim
  (provenance comments included), and re-express the logo/template
  records per the metanorma-taste conventions (#344/#346).
- The one already-completed port is WMO:
  metanorma-taste#407 shipped its palette verbatim from the record
  here.
- Work is tracked in metanorma-taste#408; metanorma-document#166
  carries the reconciliation of this data with `main` (the pending
  palette specs there reference #408).
