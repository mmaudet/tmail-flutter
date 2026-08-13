/// Categorises the provenance of a [Label] object as understood by the
/// tmail-flutter client.
///
/// | Value    | Meaning |
/// |----------|---------|
/// | [system] | Derived from a JMAP RFC 8621 system keyword (`$flagged`, `$seen`, `$draft`, `$junk`, …) that is handled internally by the client UI (star, read badge, draft badge, …). These labels are read-only from the user's perspective and are NOT exposed via `Label/set`. |
/// | [user]   | A server-side Label object registered via the `com:linagora:params:jmap:labels` capability, with an `id`, `displayName`, and `color` assigned by the user. Full CRUD available. |
/// | [orphan] | A JMAP keyword present on an email (set via `Email/set keywords` by an external tool, IMAP client, or mail filter) that has no matching server-side `Label` object and is not a UI-mapped system keyword. Rendered as a read-only chip with a deterministic hash-based color. |
enum LabelOrigin { system, user, orphan }
