---
name: accessibility
description: >
  Build and review accessible user interfaces to WCAG 2.2 level AA, the level referenced
  by EN 301 549 v4.1.1 (the European accessibility standard for ICT). Covers semantic
  structure, keyboard and focus, forms and errors, colour and contrast, zoom and reflow,
  motion, authentication, and testing with automated tools plus manual checks. Use this
  skill whenever the user builds or changes a web or app interface, component, form,
  chart, or document export, or asks about accessibility, WCAG, EN 301 549, screen
  readers, keyboard support, contrast, or an accessibility statement — even if they
  just say "build the login page" or "add a dashboard".
---

# Accessibility (WCAG 2.2 AA)

Target WCAG 2.2 level AA unless the project's requirements say otherwise. Build it in
from the first component: retrofitting accessibility is far more expensive than doing it
right once. Automated tools catch only part of the issues; manual checks are required.

## Checklist

Copy this into your response for any UI change and tick items off:

```
- [ ] 1. Semantics and structure
- [ ] 2. Keyboard and focus
- [ ] 3. Forms, errors, and authentication
- [ ] 4. Colour, contrast, and non-text content
- [ ] 5. Zoom, reflow, motion, and user preferences
- [ ] 6. Testing: automated + manual
```

Load `references/en-301-549.md` when the deliverable includes non-web software
(desktop or mobile apps), documents (PDF, Office exports), or when a customer asks for
EN 301 549 conformance, an audit report, or an accessibility statement.

## 1. Semantics and structure

- Use native elements first (`button`, `a`, `input`, `select`, `table`, `dialog`); add
  ARIA only when no native element fits, and follow the ARIA Authoring Practices
  pattern for that widget.
- One `h1` per page, headings in order, landmarks (`header`, `nav`, `main`, `footer`).
- Page `title` and `lang` set; language changes inside content marked.
- Data tables with `th`, `scope`, and a caption; never tables for layout.
- Status messages (saved, loading, results updated) announced via a live region without
  moving focus.

## 2. Keyboard and focus

- Everything usable by mouse is usable by keyboard, in a logical order, without traps.
- Visible focus indicator on every interactive element; never `outline: none` without
  a replacement.
- **Focus not obscured (2.4.11, new in 2.2)**: a focused element must not be fully
  hidden by sticky headers, footers, cookie banners, or chat widgets.
- Dialogs: move focus in on open, keep it inside, return it to the trigger on close;
  `Escape` closes.
- Provide a skip link to main content when there is repeated navigation.

## 3. Forms, errors, and authentication

- Every input has a visible label tied to it; instructions before the field, not only
  in placeholders.
- Errors identified in text, next to the field and summarised, with a suggestion how to
  fix; don't rely on colour alone.
- Use `autocomplete` attributes for personal data fields.
- **Redundant entry (3.3.7, new)**: don't ask for information the user already gave in
  the same process; prefill or let them select it.
- **Accessible authentication (3.3.8, new)**: no cognitive tests (memorising,
  transcribing, puzzles) to log in unless an alternative exists. Allow paste and
  password managers; support passkeys or email links where possible.
- **Consistent help (3.2.6, new)**: help mechanisms (contact, chat, FAQ link) appear in
  the same relative place on every page that has them.

## 4. Colour, contrast, and non-text content

- Text contrast at least 4.5:1 (3:1 for large text); UI components, focus indicators,
  and meaningful graphics at least 3:1. Check both light and dark themes.
- Never use colour as the only way to convey meaning (status, chart series, errors).
- Images have meaningful `alt`; decorative images `alt=""`. Charts get a text summary
  or an accessible data table.
- Video has captions; audio has a transcript.

## 5. Zoom, reflow, motion, user preferences

- Usable at 200% text zoom and reflows at 320 CSS px width without horizontal scrolling
  (except data tables, maps, and similar).
- Text spacing can be increased without content being cut off.
- **Target size (2.5.8, new)**: interactive targets at least 24×24 CSS px, or enough
  spacing around smaller ones.
- **Dragging movements (2.5.7, new)**: anything done by dragging (reorder, sliders,
  maps) also works with single clicks or taps.
- Respect `prefers-reduced-motion`; no content flashing more than 3 times per second;
  moving or auto-updating content can be paused.
- Respect user settings such as text size and high contrast (`forced-colors`) instead
  of overriding them.

## 6. Testing

Automated — run on every changed page or component:

```bash
npx @axe-core/cli <url>                  # quick page scan
npm install -D @axe-core/playwright      # axe checks inside end-to-end tests
```

Manual — required, because tools can't judge meaning or usability:

- Keyboard only: complete the main tasks with `Tab`, `Shift+Tab`, `Enter`, `Space`,
  arrows, `Escape`; check focus is always visible and never obscured.
- Screen reader: main tasks with VoiceOver (macOS/iOS) or NVDA (Windows); check names,
  roles, states, and announcements.
- Zoom to 200% and 400%, and narrow to 320 px width.
- High contrast / forced colours mode and reduced motion enabled.

Before calling a UI change done: automated scan clean (or remaining issues justified),
manual checks done for the changed flows, and any known gaps listed. If a check fails,
fix it in the step that owns it before moving on.
