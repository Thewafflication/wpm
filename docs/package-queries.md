# Retained installed-package listing (1.2.29)

`wpm list [package] [--arch <arch>] [--version <semver>] [--offline]` reads
metadata from retained archives beneath the active data root's packages store.
It reports name, architecture, version, archive filename, and any nonempty
description, tags, repo, homepage, license, maintainer, and build_date fields.
These optional fields also appear in catalog queries and JSON records.
Package and
architecture selectors are exact and case-insensitive; version selectors are
exact. No matches is a successful empty query.

Rows sort by name and architecture, then descending semantic version. Build
metadata ties sort by the full version string and archive filename. Multiple
retained versions and architectures remain visible; no record is silently
selected as proof of the deployed version. No extraction or package scripts
run, and no initialization, data/cache/trust/log writes, or web retrieval occur.
Filesystem/UNC reads use the caller's Windows access.

This is a metadata inventory. It does not verify full archive integrity,
signature trust, or the current externally deployed software. Do not infer that
a listed record can safely be installed or replayed. Use the existing archive
verification and package-maintainer recovery workflow where appropriate.

An absent store or no archives returns 0. A complete readable query also returns
0. Unreadable/invalid metadata, unsupported layout, or a limited query returns 1
with readable records and an explicit summary. Metadata must have a supported
architecture and semantic version. The query examines at most 256 matching
entries; a limited result is a bounded subset, not a complete history. Reparse
directories/files are rejected. Read handles deny writes/deletion while each
record is inspected, and terminal/credential filtering applies to output.

The integration fixture creates a signed install and additional retained
versions/architectures, checks semantic ordering and exact selectors, and uses
full filesystem snapshots to verify absent data/log roots and zero mutations.
Corrupt/locked records, credential-bearing invalid metadata, count bounds, and
an actual NTFS package-store junction are covered. Script markers remain absent.

This is a partial I-08/CP-05B delivery. Available catalogs, detailed show/selection
queries, full integrity/trust assessment, conflicts, upgrade/recovery context,
and general machine output remain open. Existing operation defaults and package
formats remain compatible; breaking changes stay reserved for 2.x.

## Available catalog inventory (1.2.31)

`wpm list --available [package] [--arch <arch>] [--version <semver>]` reads
configured filesystem catalogs and existing web caches, following bounded linked
roots without preparing caches or fetching archives. The same exact selectors
apply. All matching versions remain visible, including duplicates across roots.
Rows show repository ordinal, priority, linked parent where relevant, and stable
or prerelease-allowed/excluded policy. Policy labels do not certify archive trust
or successful installation; no candidate is silently selected by this inventory.

Rows sort by name, architecture, descending semantic version, full version
string, priority, root ordinal, and locator tie-break. The existing global and
package prerelease settings are read without changes. Source locators are
omitted; `repo diagnose --links` explains source availability and graph issues.
Verbose query internals also avoid printing repository locators.

Catalog reads share the bounded grammar/schema/document reader with author
verification/publication. Required entry fields, semantic versions, supported
architectures, and existing transport/relative-path rules are checked. Invalid
entries are skipped and counted while other usable entries remain visible.
Catalogs with malformed or duplicate required root fields are rejected. This
strict query does not change the legacy install resolver's parsing/defaults.

Missing, unreadable, invalid, or stale catalogs, invalid configuration/links,
invalid entries, and exhausted bounds yield an explicit partial result and exit
1. Stale cache entries remain visible and labeled. No matches in a complete
healthy query returns 0. Bounds remain 32 roots, the configured catalog entry
limit (default 288, range 1..4096), and 4 MiB per index. No data/cache/trust/log
writes, scripts, web retrieval, extraction, or archive integrity checks occur.
Filesystem/UNC reads use the caller's OS access.
The result describes present local/cache metadata, not the latest remote state.

The loopback fixture records zero requests and checks full filesystem snapshots.
It covers linked roots/cycles, duplicate versions, semantic order, exact filters,
prerelease policy, absent data/log roots, stale/missing/locked catalogs, invalid
entries/root fields/links/configuration, credentials, root/entry bounds, and
stable complete/partial status. Detailed show/selection, trust/deployment health,
and general machine output remain open in the broader I-08 work.

## Combined package metadata (1.2.31)

`wpm show <package> [--arch <arch>] [--version <semver>] [--offline]` combines
the shared retained-record and local/cached linked-catalog queries. It shows all
matching versions, architectures, and source choices, along with catalog
priority/prerelease labels. Multiple matches prompt selector refinement instead
of silently choosing a candidate. The same metadata-only interpretation and
read-only/no-web-retrieval guarantees apply.

Exit status is 0 only when both queries are complete and at least one record
matches. A complete healthy query with no matches reports no matching metadata
and returns 1. An incomplete query reports that absence cannot be concluded from
the inspected sources; readable matches remain visible with `complete: no`.
Malformed/missing selectors and inappropriate flags fail before initialization.

The catalog fixture covers combined retained/catalog metadata, exact selectors,
duplicate choices, unknown packages under healthy and incomplete sources,
verbose/offline placement, zero loopback requests, full snapshots, and scripts
that never run. Detailed archive trust/integrity, deployed state, selected
candidate plans, and general machine output remain open in the broader I-08 work.

## Catalog source selector (1.2.33)

`wpm list --available [package] --repo <ordinal>` and
`wpm show <package> --repo <ordinal>` narrow catalog rows to one displayed
repository ordinal. Values are decimal 1..32; leading zeros are accepted.
Use `list --available` or `repo diagnose --links` to identify configured and
linked roots. Ordinals describe the current graph and may change when
configuration or links change; they are not persistent repository identities.

The entire graph is still inspected under the same bounds. Missing, stale,
invalid, or limited sources remain partial even when filtered rows are readable.
An ordinal absent from the inspected graph returns 1 and never broadens the
result. A present empty source is a complete empty catalog query. `show` keeps
retained metadata visible because retained archives have no catalog ordinal.
The option is rejected for installed-only `list`; no source is selected for
installation, and existing resolver defaults remain unchanged.

Snapshot and loopback fixtures cover configured/linked/empty source selection,
combined retained views, absent ordinals, malformed and duplicate selectors,
and health errors outside the selected source without writes or web retrieval.

## JSON package metadata (1.2.36)

Add `--json` to `list`, `list --available`, or `show` for the shared query's
`wpm.package-query.v1` document. Existing selectors, sorting, graph-wide health,
bounds, no-match semantics, and read-only behavior remain the same. A validly
formed query emits one UTF-8 JSON document and terminating newline, with no
color, prose, prompts, scripts, operational logs, or stderr diagnostics.
`--verbose` cannot combine with `--json`; invalid CLI shapes retain human usage
errors. This optional query contract is separate from the broader planned
`wpm.output.v1` envelope, candidate selection, and deployment/trust assessment.

| Member | Meaning |
| --- | --- |
| `schema` | Always `wpm.package-query.v1` |
| `command` | `list` or `show` |
| `mode` | `retained`, `catalog`, or `both` |
| `selectors` | Safe `name`, `arch`, `version`, and `repository`; null for omitted selectors |
| `retained` / `catalog` | Query object, or null when that view was not requested |
| `serialization_issues` | Unavailable selector text fields |
| `complete` | All requested queries and selector serialization are complete |
| `status` | `complete`, `partial`, or `not_found` |
| `exit_code` | Actual query status: 0 for success; otherwise 1 |
| `metadata_only` | Always true |
| `archive_integrity_verified` | Always false |
| `signature_trust_verified` | Always false |
| `deployed_state_known` | Always false |

Each query object has `records`, `summary`, `readable`, and `complete`.
`readable` means the store/configuration could be inspected, not that every
archive or catalog was valid. `summary` has `matches`, `issues`, `limited`, and
`serialization_issues`; catalog summary additionally has `configured_roots`
and `inspected_roots`. Limits and issue counts retain the human query meanings.
A source filter does not remove issues elsewhere in the inspected graph.

Retained rows have safe `name`, `arch`, `version`, and `archive` leaf strings.
Catalog rows have safe `name`, `arch`, and `version`, numeric `repository` and
`priority`, `policy` (`stable`, `prerelease_allowed`, or `prerelease_excluded`),
boolean `stale`, and numeric linked `parent` or null for configured roots.
Repository locators and archive URLs are omitted. Policy is descriptive metadata,
not a certified eligible installation candidate. Rows preserve the existing
human ordering; no records are silently selected or merged.

Strings share event credential/terminal filtering and JSON escaping with the
recovery query. Valid UTF-8 is preserved. A field that cannot be serialized
(invalid UTF-8 or allocation failure) becomes null and contributes a serialization
issue and partial status. Existing archive metadata validation remains unchanged;
invalid retained names can be rejected before serialization. No locale conversion
rewrites legacy bytes. Human mode remains available for native-encoded text.
Selectors are matched using their original values before safe display filtering.

A complete list with no matches returns 0. A complete show with no matches has
`complete: true`, `status: not_found`, and exit 1. Incomplete sources produce
`partial` instead of concluding absence; readable matches remain in the arrays.
Unsupported/unreadable layouts yield a query object with `readable: false`.
A broken output destination returns nonzero but cannot be promised a complete
JSON document. Consumers must tolerate new optional members; incompatible field
types or meanings require a new schema.

Native integration fixtures compare human/JSON match counts and source choices,
empty and not-found views, complete/partial/unavailable and bounded results,
Unicode/escaping/invalid text, credential redaction, forced color, source filters,
zero loopback requests, filesystem snapshots, and scripts that never run. This
is partial REQ-0018.008/.009/I-08 delivery; the broader machine envelope and
trust/deployment/eligibility behavior remain open.
