# Proposed implementation plan for #4017

Implement US-01 through US-06 in `calm-hub-extensions/compliance` using the existing CALM Hub extension points. Store reports and threat findings through Hub's decorator API. Use one STRIDE assessment per architecture version and one pinned CCC release. Store the reviewed rule set in Hub as a reserved decorator. Use a writable Hub with the decorator storage layout from ADR 0020.

See the [design](4017-proposed-design.md) and [architect stories](4017-compliance-user-stories.md). The [other persona stories](4017-compliance-user-stories-other-personas.md) cover CLI and MCP commands. [Potential UI updates](potential-update-calm-hub-ui.md) covers follow-up Hub UI work. Unresolved decisions are in the [open questions](4017-open-questions.md).

## Local build and test

Build and test locally. Do not publish an image.

- **Unit tests:** `npm test --workspace calm-hub-extensions/compliance -- --coverage`.
- **Image:** From the repository root, run `docker build -f calm-hub-extensions/compliance/Dockerfile -t finos/calm-hub-compliance .`. It is available after the phase 2 scaffold. Do not add the extension to `docker-publish-calm-hub-extensions.yml`.
- **Hub:** Run Hub from source with MongoDB (`calm-hub/local-dev/docker-compose.yml`) and `-Dquarkus.profile=proxy-auth`. Hub trusts the `Remote-User` header, so no identity provider is needed. The `no-auth` and `standalone` profiles cannot test the access and writer checks.
- **Test actors:** A bootstrap `GLOBAL` admin (create it in `no-auth`, then restart in `proxy-auth`), a writer, a read-only user, a denied user, and the service account `compliance-service`.
- **Terminal 1:** From the architecture-as-code repository root, run `npm run setup-demo-hub --workspace calm-hub-extensions/compliance`. The script creates the test actors and their grants and loads the fixtures. Wait for `Demo Hub ready`.
- **Terminal 2:** From the same root, run `npm run demo-browser-proxy --workspace calm-hub-extensions/compliance` and open the printed URL (default `http://127.0.0.1:8081`). The module supplies `Remote-User: compliance-writer` to the local Hub. If you change `COMPLIANCE_HUB_PORT`, use the same value in both terminals. Set `COMPLIANCE_BROWSER_PORT` in Terminal 2 to change the browser port.

## Phase 0 — Agree on the MVP and fixtures

### Phase 0 progress

- Validated the three existing demo control requirement schemas against the CALM control requirement meta-schema. Each fixture has a `name` that matches its `title`.
- Renamed the workspace to `@finos/calm-hub-compliance`, updated the lockfile, and added ESLint and 80% coverage thresholds. Listed the workspace in the schema compatibility exclusions until the sidecar joins the extension build matrix in Phase 2.
- The workspace build, lint, 29 compliance tests and 74 schema compatibility tests passed. Line coverage was 83.39%. Verification used Node 26.3.1. The lockfile-only update used a one-command engine override because the repository pins Node 26.15.1.

- Added `npm run setup-demo-hub --workspace calm-hub-extensions/compliance`. It starts MongoDB and Hub, creates the local actors and grants, and loads three control requirements and three assessments across two architectures.
- Verified on MongoDB that Hub preserves `framework-mappings` in two requirement versions and records `compliance-service` in decorator metadata and audit entries. Verified writer, reader and denied access and confirmed that rerunning the setup leaves one assessment per version.

- Consolidated the requirement schemas in `fixtures/controls-req-framework/`. The local Hub setup published `CCC.Core.CN01.AR01`, `CCC.Core.CN02.AR01`, and `CCC.Core.CN04.AR01` to `demo-common-cloud-controls`. Rate limiting (`CCC.Core.CN15.AR01`) remains uncovered. Verified that all three versioned requirement URLs resolve from both saved demo architectures on MongoDB-backed Hub. The workspace build and lint passed, with 30 compliance tests and 83.46% line coverage on Node 26.3.1.

- Jim Thompson confirmed that he is the implementation owner and MVP rule-set reviewer. Use CCC release `core/core/v2026.11` at commit `56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac`, `fixtures/threat-model/stride-to-ccc.yaml` as the starting STRIDE-to-CCC mapping, and `0.1.0` as the initial rule-set version.

- Kept one candidate CCC threat-to-objective mapping and documented its `v2026.11` catalog sources. Kept the three declaration-only rules as the MVP starting point and moved the configuration checks to `fixtures/legacy/` for the existing demos. Both demos kept their expected results. The workspace build, lint and 30 tests passed on Node 26.3.1 with 83.52% line coverage.

- Added the outcome fixtures to Record Audit Event 1.1.0 and documented their expected results. Prepared a rate-limiting requirement schema and control for the Submit Payment follow-up. Verified the fixtures in MongoDB-backed Hub, including all three caller grants and the unpublished rate-limiting requirement. The build, lint and 31 tests passed with 83.52% line coverage on Node 26.3.1. Phase 1 checks the mapper outcomes. Phase 5 publishes the follow-up and checks the rerun.

- Confirmed on MongoDB-backed Hub in `proxy-auth` that the read-only demo user can find exactly one STRIDE assessment for Submit Payment 1.0.0 and that the version has zero `compliance-report` decorators.

1. (complete) Get maintainer agreement. Name an implementation owner. For the MVP, Jim Thompson is also the rule-set reviewer. An independent review is a release-readiness check in phase 6. Confirm the pinned CCC release, the initial STRIDE-to-CCC mappings, and the first rule-set version.
2. (completed) Prepare a writable Hub demo namespace with two versions of a sample architecture, a second architecture, and a STRIDE assessment for each version. Include Submit Payment with no declared controls.
3. (complete) Prepare control requirement schemas in Hub that declare CCC requirement IDs in `framework-mappings`. Cover some requirements and leave at least one uncovered. Merge the two current requirement fixture sets into one, and keep it in `fixtures/`. Add a setup script that publishes the schemas to the `demo-common-cloud-controls` domain in Hub. The maintainer runs it. The fixture architectures reference the resulting Hub URLs.
4. (completed) Give each requirement fixture a `name` field with the same text as its `title`, because the CALM control requirement meta schema requires `name`. Hub does not check this. Validate each fixture against `control-requirement.json` from `@finos/calm-schema` (for example with Ajv) to confirm that it passes. `calm validate` does not do this check: it validates against the document's own `$schema`.
5. (complete) Keep one CCC threat-to-objective mapping and record its source and release. Keep the declaration-only rules as the starting subset and move the configuration-check rules to `fixtures/legacy/`. Review and package the MVP rule set in Phase 1.
6. (complete) Prepare fixtures and expected results for these cases:
   - **Declared:** a control whose schema declares the ID, at a permitted scope.
   - **Reuse existing:** a Hub schema declares the ID but the element does not use it.
   - **Define new:** no Hub schema declares the ID. Prepare a schema that declares it and a control that uses it. Phase 5 publishes the schema, adds the control and verifies a rerun with the same rule set.
   - **Unmapped:** a threat with no mapping.
   - **Undetermined:** a missing field for each shipped applicability condition that can be undetermined.
   - **Not applicable:** an explicit mismatch.
   - A relationship target.
   - An unrecognized requirement URL and a disallowed scope.
   - Authorized, read-only and denied callers.
7. (complete) Keep one version with no saved report. Use Submit Payment 1.0.0.
8. (completed) Set up the package and tooling:
   - Rename the package to `@finos/calm-hub-compliance`. Regenerate the lockfile as `AGENTS.md` requires.
   - Add `eslint.config.mjs` and a `lint` script. Fix lint errors only in code that stays.
   - Add `vitest.config.ts` with an 80% coverage threshold.
   - Check that the workspace is registered for `scripts/calm-schema-compat.mjs`.

   Do these later, in phase 2, because they need a running service: tsup, `Dockerfile`, `extension.json`, the build workflow matrix, the Java manifest test case, and the extensions README table row.
9. (completed) Add a local test environment script. It starts MongoDB and Hub in `proxy-auth` with `-Dquarkus.devservices.enabled=false` (otherwise Quarkus pulls an observability image), creates the test actors and grants (see [Local build and test](#local-build-and-test)), publishes the demo schemas, and loads the fixture architectures and assessments. After it publishes the schemas, it also publishes a second version of one and asserts that Hub returns `framework-mappings` unchanged in both. The service account `compliance-service` needs `write` on the demo namespace and `read` on the `demo-common-cloud-controls` domain.
10. (completed) Make the script check how Hub names a writer. Hub stamps `createdBy` and `updatedBy`, and the audit actor, with the principal name. Under `no-auth` this is `no-auth` for every caller, so `no-auth` cannot test reserved writers. Under `proxy-auth` it is the `Remote-User` value. After setup, make one write as `compliance-service` and assert that `createdBy` is `compliance-service` and that the audit entry names it. Reserved writers are named by that principal.

**Verify before implementation** — Review the scope, owners, pinned identifiers, and the expected outcome for each fixture element.

**Modules in phase 0** (paths are in `calm-hub-extensions/compliance/`; "proposed" means that the name is not agreed)

| Module | Action | Change |
|---|---|---|
| `src/publish-demo-controls*.ts`, spec, fixtures, README | Done | Demo schemas, four versions across two architectures, expected outcomes, and publish script |
| `fixtures/controls-req-framework/`, `fixtures/mappings/`, `fixtures/ccc-rules/`, `fixtures/legacy/` | Done | One requirement fixture set, one CCC mapping, and declaration-only rules. Legacy configuration checks moved aside. |
| Submit Payment 1.0.0 | Done | Verified the no-report case |
| `package.json`, `eslint.config.mjs`, `vitest.config.ts` | Update, create | Rename, lint, coverage threshold |
| Local test environment script (proposed) | Create | Stack, actors, grants, fixtures |

## Phase 1 — Mapper and rule set

[US-02](4017-compliance-user-stories.md#us-02-review-recommended-controls-by-threat)

1. (complete) Define and validate an immutable rule-set format. Include the rule-set version, the CCC threats selected by existing assessment classifications, CCC objectives, requirement IDs and names, recommended scope, applicability conditions, an optional preferred schema URL, and guidance. For each objective, the rule-set reviewer picks the requirements. The rule set lists each requirement that the reviewer skipped, with a reason. Name TLP as the reason when it is the cause. The MVP does not evaluate TLP applicability, so a report can list a requirement that does not apply at an element's level. A production roll-out must account for TLP. The validator warns when a requirement for a selected objective is absent from both its included and skipped lists. Package the reviewed initial rules.
2. (complete) Build the mapper as a pure function. Its inputs are the CALM document, a validated assessment, the rule set, and the Hub control requirement schemas with the CCC IDs they declare. Evaluate each threat only against the elements it names. **Declared** means a matching control exists. The mapper does not check configuration values.
3. (complete) Return **Declared**, **Reuse existing**, **Define new**, **Unmapped**, **Undetermined** or **Not applicable** per element. For **Undetermined**, name the missing field. Define a JSON Schema for the [versioned JSON report format](4017-proposed-design.md#compliance-report-format). Start the report format at version `1`. Change the mapper version when behaviour changes.
4. (complete) Replace the old model. Delete `rule-mapper.ts` and its spec, `framework-mappings.ts`, `demo.ts`, `demo2.ts`, `demo-report.ts`, `demo.spec.ts` and `fixtures/threat-model/record-audit-event.mappings.yaml`. Keep `readAssessment` in `threat-model.ts`, and remove the demo report code. Keep `fixtures/legacy/4017-ccc-mapping-rules.yaml` as a parked file, and say in the README that nothing uses it.
5. (complete) Add an offline runner that applies the mapper to the fixtures and prints the report as indented JSON. It replaces the old demos and needs no Hub.
6. (complete) Add a script that drafts the rule set for the rule-set reviewer. For each assessed threat in the demo assessments, it lists the candidate CCC threats, their objectives, and each objective's requirements from the pinned catalog: `catalogs/core/core/controls.yaml` in `finos/common-cloud-controls` at tag `core/core/v2026.11` (commit `56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac`). Record the same source and commit in the fixtures. The reviewer edits the draft and records the skipped requirements. The reviewer's pass over the demo threats must finish before this phase ends.

### Phase 1 progress

- Jim Thompson approved rule set `0.1.0`. The matcher uses existing STRIDE and CWE classification pairs. The original assessments still supply the threat IDs, flow, and affected elements.
- Verified the upstream `core/core/v2026.11` tag and corrected the commit pin to `56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac`. Compared the reviewed CCC threat and objective descriptions, requirement IDs, requirement text, and TLP applicability with the pinned source. The approved selections stayed the same.
- The offline runner produced byte-identical, schema-valid output on two runs of each of the four assessments. Tests cover all six outcomes and exact schema version evidence. Token replay covers **Unmapped**. The approved information-disclosure mapping selects both encryption objectives, so scratch-data retention now gives **Undetermined** for storage encryption.
- The compliance build and lint passed on Node 26.3.1. All 45 compliance tests passed, with 94.03% line and 85.95% branch coverage. All 74 schema compatibility tests passed. The draft command produced candidates for all four assessments from the pinned Core source.

**Mapping chain.** The rule set builds on three fixture files. The reviewer uses them to build the rule set:

| Step | Maps | Source |
|---|---|---|
| 1 | A threat's STRIDE category to candidate CCC threats | `fixtures/threat-model/stride-to-ccc.yaml` |
| 2 | A CCC threat to its control objectives | `fixtures/mappings/finos-ccc-threat-control-objectives-v2026.11.json` |
| 3 | A control objective to CCC requirement IDs, with scope, applicability conditions and guidance | `fixtures/ccc-rules/4017-ccc-alternative-mapping-rules.yaml` |

Two gaps need work in this phase:

- **Objectives and requirements use different IDs.** Step 2 gives objective IDs such as `CCC.Core.CN02`. Step 3 uses requirement IDs such as `CCC.Core.CN02.AR01`. The mapping file has no requirement IDs. The rule set must say which requirements belong to each objective.
- **Steps 1 and 2 give many candidates.** For example, one CCC threat links to more than 10 objectives. The rule-set reviewer (named in phase 0) chooses the CCC threats selected by existing assessment classifications, and chooses the objectives to keep. This is a person who approves the rule set before any run. It is not the architect, and no tool does it at run time. The rule set records these choices. The mapper matches existing classification scheme and value pairs against this reviewed subset.

  The fixtures show why. `CCC.Core.CN02` (encryption at rest) is listed only under `CCC.Core.TH01`, which `stride-to-ccc.yaml` maps to spoofing and elevation of privilege. An information disclosure threat such as "Audit records exposed in storage" never reaches it, and a spoofing threat reaches it without good reason. The rule-set reviewer must add and remove such links.

**Verify the mapper** — Run the same fixtures twice with AI disabled and verify that both reports pass schema validation and that the JSON output is identical. Check the outcomes, evidence and ordering against the fixtures. Cover node and relationship targets and every outcome in phase 0. Verify that an **Undetermined** element stays visible when another element matches.

**Modules in phase 1**

| Module | Action | Change |
|---|---|---|
| `src/rule-set.ts` and spec | Create | Rule-set types and validator |
| `fixtures/ccc-rules/` reviewed rule set | Create | Reviewed initial rules, with the objective-to-requirement link |
| `src/mapper.ts` and spec | Create | Pure mapper, six outcomes |
| Report JSON Schema | Create | Version 1 report contract and offline fixture validation |
| `src/offline-report.ts` (proposed) | Create | Offline runner |
| `src/draft-rule-set.ts` (proposed) | Create | Draft for the rule-set reviewer, from the demo assessments and the pinned catalog |
| `src/inputs.ts`, `src/threat-model.ts` | Update | Drop `ruleSetInput` and the demo report. Keep `readAssessment` |
| `src/rule-mapper.ts`, `src/framework-mappings.ts`, `src/demo*.ts`, `src/demo-report.ts`, `src/demo.spec.ts`, `record-audit-event.mappings.yaml` | Delete | Old model |
| `fixtures/legacy/4017-ccc-mapping-rules.yaml` | Keep | Parked |

## Phase 2 — Thin end-to-end slice

[US-01](4017-compliance-user-stories.md#us-01-run-the-analysis-for-an-architecture-version) · [US-06](4017-compliance-user-stories.md#us-06-see-threat-findings-on-the-diagram)

Goal: one happy-path run on Submit Payment, from the designer to badges on the diagram.

1. (complete) Hub stores and returns `framework-mappings` unchanged, including in a new version. A manual test passed on NitriteDB and on MongoDB. Confirm that the Phase 0 environment script's check still passes.
2. (complete) Scaffold the sidecar on the `c4` extension. Add `extension.json` with `hubApi: 0`, `main.ts`, `server.ts`, `problem.ts`, `identity.ts` (copied from `c4`), a tsup config, a `Dockerfile` and the extension README. At start-up the sidecar copies its manifest into an export folder that Hub reads, as `c4` does. Install it at Hub startup and prove a namespaced route through the proxy. Settings: the Hub URL and issuer, the export folder, the domain list, and the credentials for Hub writes (the `Remote-User` header locally, a bearer token in production). Test this phase under `proxy-auth`, because step 5 reserves the decorator types.
3. (complete) Verify the signed Hub assertion on every route. This is the security boundary, so it ships in the slice.
4. (complete) Add a **Run compliance analysis** form on the exact version on screen. The run route does these steps:
   - Check that the caller can read the version and its assessment.
   - Resolve the one linked assessment and validate it.
   - Read control requirement schemas and the CCC IDs they declare from the configured domain list. **Declared** reads the exact version the architecture references. **Reuse existing** reads the latest version of each control.
   - Read the current `compliance-rule-set` decorator (fixed target `/compliance/rule-sets/ccc-core`, newest saved record, writer is the reviewer's principal). Validate it with the phase 1 validator. Fail the run with no writes if it is missing, invalid or from another writer.
   - Call the phase 1 mapper.
5. (complete) Store the report and the findings as Hub decorators. Reserve `compliance-report` and `compliance-threat-finding` for the service principal, and check the Hub start-up log line that lists each reserved type. Build each decorator with the fields in the table below. Validate the envelope against the CALM base decorator definition and `data` against the extension-owned schema. In `payload-schemas.ts`, reuse the Phase 1 report schema and require a run ID and the SHA-256 hash of the rule-set content that the run read. The Phase 1 report and offline runner stay unchanged. Reserve `compliance-rule-set` for the reviewer's principal and check its start-up log line. Reject any target outside `A-Za-z0-9_/.-`, with a test. Check that a reserved type works with this target and check what Hub UI shows for it. If the reserved-type check fails, stop and ask for a Hub change. Save the report. Upsert findings by threat. Hub does not enforce `unique-id`, so once per run list the current IDs with `GET …/decorators?target=<version>&type=<type>`, read each one, keep those whose `target` equals the exact version (a version query also returns architecture-level decorators), and map the threat ID in `data` to the numeric ID. Hub gives an update of a reserved type a new numeric decorator ID and supersedes the old one, so look up the current ID before each upsert. Register **Threat findings**: `identified` is amber and `retired` is hidden.

   | Envelope field | `compliance-report` | `compliance-threat-finding` | `compliance-rule-set` |
   |---|---|---|---|
   | `$schema` | Base decorator definition (`…/meta/decorators.json#/defs/decorator`), so Hub checks the envelope | Same | Same |
   | `unique-id` | The run ID | `<assessmentId>:<threatId>` | The rule-set version, such as `0.1.0` |
   | `type` | `compliance-report` | `compliance-threat-finding` | `compliance-rule-set` |
   | `target` | The exact version, as `/api/calm/namespaces/{ns}/architectures/{id}/versions/{x-y-z}` | Same | The fixed path `/compliance/rule-sets/ccc-core`, which is not an architecture |
   | `target-type` | `["architecture"]` | `["architecture"]` | `["architecture"]`, because Hub accepts no other value |
   | `applies-to` | Not set, so it applies to the whole version | The CALM IDs that the threat names, replaced on every upsert | `["rule-set"]`, a placeholder that the base definition requires |
   | `data` | The Phase 1 report, the run ID and the rule-set content hash | Assessment ID and revision, threat ID, label, status | The Phase 1 rule-set content |

   Build `target` from the route context: replace the dots in `version` with dashes, and resolve a `resourceId` that is not numeric to its numeric ID through Hub's mapping API (as `resolveArchitectureTargets` does in Hub UI). A read matches `target` exactly, so a different form does not show in Hub UI. Test with a named architecture.

   Hub gives each decorator a numeric record ID that is separate from `unique-id`. Do not send `creationDateTime`, `createdBy`, `updateDateTime`, `updatedBy`, `supersededDateTime`, `supersedes` or `supersededBy`. Hub sets them and answers `400` if it receives them.
6. (complete) Add a basic **Compliance** tab. It shows the summary and an unpaged list of threats, elements and outcomes. It prompts for a run when no report exists. Show the stored outcome **Declared** as "Control declared", with a note that configuration values are not checked. The stored value does not change.
7. (complete) Finish the extension files that the extensions README requires: add the extension to the matrix of `build-calm-hub-extensions.yml` before the pull request, add a case to `TestExtensionManifestLoaderShould`, and add a row to the README table. Do not change the publish workflow. Confirm that `docker build` works locally.

### Phase 2 progress

- Reran the Phase 0 demo setup on MongoDB-backed Hub in `proxy-auth`. Both encryption-at-rest requirement versions returned `framework-mappings` unchanged. The fixture setup and access checks passed. Used Node 26.3.1 with a command-local engine override for dependency installation.

- Started the compliance sidecar and writable MongoDB-backed Hub in `proxy-auth`. The sidecar exported its manifest, Hub loaded it at startup, and the signed namespaced Compliance tab route returned its blocks. Direct requests without a Hub assertion returned `401`. The Hub proxy refused a caller without namespace access.
- Ran Submit Payment 1.0.0 from the exact version in Safari. The form saved the report, the tab showed outcomes for six threats, and the diagram showed six warning findings after refresh. Checked threat labels and statuses in the inspector. Record Audit Event 1.1.0 showed **Control declared** and the configuration-values note. The fixed rule-set target did not appear in the architecture's decorator results.
- Hub logged all three writer reservations. The reviewer saved and read back rule set `0.1.0` at the fixed target. A namespace writer could not publish that type. Live checks confirmed the saved SHA-256 hash, the current numeric finding IDs after a rerun, one finding per threat, and publication for a named architecture. Tests cover a missing, invalid, or untrusted rule set with zero writes and validate the decorator and report payloads.
- The STRIDE standard URL in the fixtures returned HTTP 404. The sidecar validates the CALM base decorator and uses an extension-owned schema for the fields it consumes, then checks the flow and element IDs against the architecture. All four fixture assessments passed local validation.
- Built the Docker image, the docs site, and the Hub UI bundle. The compliance workspace passed 77 tests with 91.25% line coverage and 83.01% branch coverage. Two offline runs produced identical JSON. The workflow checks passed 139 tests. Repository lint reported zero errors. Full Hub Maven verification passed 6,694 tests, including the manifest loader, after rerunning with an isolated test home to avoid inheriting local Git signing settings.

- Added `demo-browser-proxy.mjs` and the local demo walkthrough to the compliance README. Verified both fixture outcomes in Safari on a fresh database. Submit Payment still showed six warnings after a rerun. The compliance workspace passed 79 tests, including HTTP forwarding and proxy error checks.

The demo setup script publishes the reviewed `0.1.0` rule set as the reviewer's principal.

Left out of the slice: paging, element filtering, drafts, the size check, the writer-metadata check, the lock, and detailed errors for invalid input.

**Verify the slice** — On a clean writable Hub, run Submit Payment with no declared controls. Confirm the badges appear on the diagram, the tab lists each threat's outcomes, and a declared control shows as "Control declared" with the note. Rerun and confirm that no findings are duplicated. Add tests for these checks: a run with no rule set fails and writes nothing, the stored report holds the correct rule-set hash, a fixture wrapped in the report envelope passes the base decorator definition, its `data` passes the report schema, and a rerun finds the current finding by `type`, `target` and threat ID and creates no second one.

> Do not deploy the slice to a shared Hub. It writes before the size and writer checks exist. Finish phase 3 first.

**Modules in phase 2**

| Module | Action | Change |
|---|---|---|
| `extension.json`, `src/main.ts`, `server.ts`, `problem.ts`, `identity.ts`, tsup config, `Dockerfile`, README | Create | Sidecar scaffold, from `c4` |
| `src/hub-client.ts`, `run.ts`, `report.ts`, `findings.ts`, `payload-schemas.ts`, `blocks.ts` (proposed) | Create | Run route, report and findings, basic tab. `payload-schemas.ts` validates the decorator envelope and each `data` object |
| `src/rule-set-store.ts` (proposed), setup script | Create, update | Read, validate and hash the Hub rule set. Publish it in the demo |
| `demo-browser-proxy.mjs` | Create | Forward local browser requests to Hub with the demo writer identity |
| Build workflow matrix, Java manifest test, extensions README | Update | Required by the extensions README. No publish workflow |

## Phase 3 — Harden the run and publication

1. **Input checks.** Name the invalid field or unknown ID in each error. Reject a missing, wrong-version or ambiguous assessment, a schema violation, and an unknown flow, node or relationship ID. Write nothing on a rejection.
2. **Access.** Bind the assertion to the Hub, extension, route, scope, namespace, method, path, query and body. Enforce its lifetime and single use of the request ID. Use `callerPermissions` where the run route also needs read access. Start from the `jti`, `htm`, `htp` and `bdh` checks of the `c4` verifier.
3. **Writers.** Check `createdBy` and `updatedBy` on every report and on the rule-set decorator (a rule set from another writer is ignored), including reports created before the reservation. Return the latest matching report by save order, with the decorator ID as a tie-breaker.
4. **Size and failures.** Check that the serialized report is at most 1 MiB before any write. Add a lock per exact version. Return a consistent error for validation, access, mapping, size and write failures.
5. **Retirement.** Set findings for removed threats to `retired`. Replace `applies-to` for a retained threat, so elements a threat no longer names are cleared.

**Verify the integration boundary** — Restart Hub and confirm it finds `compliance`. Run on a fixture version through the proxy. Confirm that read-only and denied callers cannot run. Test each invalid input separately: a missing, wrong-version and ambiguous assessment, a schema violation, and an unknown flow, node and relationship ID. Verify that each error identifies the field or ID and that no report or finding is written. Check rejection of invalid assertions, the audit entry, and request limits.

Use the local test actors for these checks. Call the routes through the Hub extension proxy with each `Remote-User`:

| Check | Actor |
|---|---|
| A run completes | Writer |
| A run is refused | Read-only user, denied user |
| Direct report and finding writes are refused (`403`) | A user with namespace `write` who is not a reserved writer |
| Invalid, replayed or altered assertions are refused | Calls made directly to the sidecar |

**Verify publication** — For Submit Payment with no declared controls, check these findings:
- Replay, tampering and flooding on Mobile App → API Gateway.
- Replay and flooding on API Gateway.
- Card data exposure on Payments DB.

Then remove API Gateway from replay's affected IDs and rerun. After a refresh, replay stays on the relationship and flooding stays on API Gateway. Remove replay from the assessment and rerun. Replay clears from the relationship.

**Verify writers and failures:**
- Confirm that Hub refuses direct report and finding writes from another namespace writer.
- Confirm that reports with wrong or missing writer metadata are ignored. Create a report as an ordinary user before the reservation, restart Hub with the reservation, and confirm that the report is ignored. A reservation does not vouch for earlier decorators of the type.
- The failure, lock and size checks below use a mocked Hub client. They need no real Hub.
- Confirm that a missing, invalid or other-writer rule set fails the run with one consistent error and no writes.
- Inject a write failure before the report save and verify that nothing is written.
- Inject a failure after some findings and verify that the error shows, a rerun leaves one finding per threat, and no duplicates remain.
- Verify the size error and that nothing is saved.
- Start two runs on one version together and verify that they run one at a time.

**Modules in phase 3**

| Module | Action | Change |
|---|---|---|
| `src/identity.ts`, `run.ts`, `report.ts`, `findings.ts`, `problem.ts` | Update | Access, writers, size, retirement, errors |
| `src/lock.ts` (proposed) | Create | Lock for each version |

## Phase 4 — Complete the Compliance tab

[US-02](4017-compliance-user-stories.md#us-02-review-recommended-controls-by-threat) · [US-03](4017-compliance-user-stories.md#us-03-inspect-an-element)

1. Replace the unpaged list with a Hub paged table, with a stable order and a fixed page size. Bound each cell. Split long details into rows so all guidance stays available.
2. Filter by the exact selected CALM ID before paging, using the same lookup and access checks as the tab. A relationship threat shows on an endpoint only if it names that node.
3. Show the full detail for each outcome: the Hub requirement, scope and guidance for **Reuse existing**, the objective for **Define new**, the missing field for **Undetermined**, and the missing mapping for **Unmapped**. Show **No requirements apply** only for a confirmed outcome.
4. Keep the summary visible when a page fails, and allow a retry. Refresh the summary and table after a successful run. Check the UTF-8 size of each reply against the proxy limit.

**Verify in the browser** — Run the analysis for two architectures with their own assessments. With read access, open each report from its version and verify that selecting nodes and relationships filters the same report. Check that **Threat findings** toggles independently of **Control evaluations**. Confirm that a missing report differs from a completed report with no applicable requirements. Select an element named by an unmapped threat and one named by no mapped threat. Verify that the filtered findings show the threat and its missing mapping, even with zero requirement rows. If a shipped mapping can return **Undetermined**, confirm that selecting the affected element shows the missing field. Fail a page request and verify that the summary stays visible and the page can be retried.

**Modules in phase 4**

| Module | Action | Change |
|---|---|---|
| `src/page.ts` (proposed) | Create | Paged read route |
| `src/blocks.ts`, `report.ts` | Update | Paged table, filter, outcome detail, retry |

## Phase 5 — Draft a control from the tab

[US-04](4017-compliance-user-stories.md#us-04-draft-a-reused-control) · [US-05](4017-compliance-user-stories.md#us-05-draft-a-new-control)

**Prerequisite:** the architect has set up the CALM AI Assistant with `calm init-ai`. The extension does not call it. It only provides the request text.

1. For **Reuse existing**, provide a request that includes the threat, element, requirement, rule-set version, scope, `requirement-url`, and guidance. Point the CALM AI Assistant to the existing control creation tool.
2. For **Define new**, provide a request that includes the threat, element, objective, intended mitigation, and why no Hub schema fits. Ask for a requirement schema that declares the CCC requirement ID in `framework-mappings`, and a configuration, labelled as a proposal. The architect publishes with the CALM AI Assistant and the existing Hub tools.

**Verify the drafts:**
- Automate checks on both generated requests for their required content.
- Run both cases with the CALM AI Assistant configured by `calm init-ai`.
- For **Reuse existing**, apply the draft to the test version and rerun with AI disabled. Verify that the same threat, requirement and element move to **Declared** and that the report references the new control.
- For **Define new**, verify that the draft is labelled a proposal. After the new requirement is published to the `demo-common-cloud-controls` domain and the control is added, verify that a rerun shows **Declared** with no rule-set change, and that the report names the new schema URL.

**Modules in phase 5**

| Module | Action | Change |
|---|---|---|
| `src/drafts.ts` (proposed) | Create | Draft requests |
| `src/blocks.ts` | Update | Draft requests in the tab |

## Phase 6 — Packaging and release readiness

1. Document installation and operator settings in the extension. Document that a rerun can differ when a **Reuse existing** schema changes, because the report does not record the candidates. Include the supported catalog and rule-set versions, writer permissions, Hub-backed storage, the single active sidecar, the configured domain list, the demo schema setup script, how to publish control requirement schemas, and the CALM AI Assistant workflow, including `calm init-ai` setup.
2. Install in a fresh writable Hub with the type reservations, and run the setup script. Repeat the designer, access and writer checks. Measure representative reports against the 1 MiB decorator limit and check that Hub's decorator read permissions suit the report contents. Estimate namespace growth from saved reports and changed or retired findings. Document how a `global_admin` removes old histories. Explain that deletion removes the current record and all its revisions.
3. Document how the reviewer publishes and updates the rule set, who may do it, that its `target-type` of `architecture` is a Hub limit, and that its target uses only `A-Za-z0-9_/.-`.
4. Record Hub-side schema validation and run recovery as post-MVP options.
5. Document the service account for a production Hub in the `secure` profile (an OIDC client). Give it `write` on the namespace and `read` on the control domains, and name it as the writer of both reserved types. Read the Hub OIDC documentation first. Local tests do not cover this path.

**Verify large report display** — Save a report just under the 1 MiB limit whose inline table would exceed the proxy's default 1 MiB response limit. Open it as a read-only caller through the proxy. Check the first and last pages and verify that selecting an element filters the findings across pages. Fail a page request and verify that the summary stays visible and the page can be retried.

**Verify release readiness** — Review the clean-install demo, the storage measurements, and the results from the earlier checkpoints. Have someone other than the rule-set reviewer check the rule set. Confirm that TLP applicability has been addressed before any production use.

**Modules in phase 6**

| Module | Action | Change |
|---|---|---|
| README, `docs/docs/` | Update | Operator and install docs |

## CALM Hub references

- [Build and install a Hub extension](../../wt/4017-compliance-manager/docs/docs/tutorials/advanced/hub-extension.md)
- [Hub extension installation and limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions)
- [Extension scopes and signed identity](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md)
- [Extension points and commands](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md) and [Hub-rendered blocks](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md)
- [Decorator targets, writer rules, and MCP tools](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md) and [built-in decorator views](../../wt/4017-compliance-manager/docs/docs/calm-hub/decorator-views.md#built-in-views)
