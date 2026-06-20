# Mobile stream experience

Issue: #1

## Product promise

Fluxo detects playable live-stream sources from a shared or pasted page URL
without forcing the user through an advertising-heavy browser. Detected sources
return to the main interface, where the user can choose one and send it to an
active Google Cast session.

The visible browser is a fallback reserved for pages that require an explicit
gesture, consent, authentication, or another interaction before media requests
are emitted.

## Interaction contract

- Every interactive control must execute a real application capability.
- Decorative elements must not look tappable.
- Multiple detected streams are deduplicated and shown together.
- Cast controls are visible only when their remote state can be observed.
- Volume and seek controls are included only with verified native Cast support.
- Protected DRM media, expiring credentials, and non-transferable `blob:` URLs
  are reported as unsupported instead of pretending playback will work.

## Visual contract

- Deep graphite surfaces with white primary controls and text.
- Cool neutral grays for secondary hierarchy.
- Muted turquoise is limited to connection, selection, and confirmation states.
- No dependency on the temporary application logo.
- Minimum 48 dp touch targets and layouts validated from 360 dp width.

## Delivery chain

1. Multi-source headless detection engine.
2. Home orchestration for shared and pasted links.
3. Functional mobile interface and source selection.
4. Interactive browser fallback.
5. Observable Cast controls and playback state.
6. End-to-end verification and accessibility polish.

Each phase is delivered as a focused pull request with its tests and
verification evidence.
