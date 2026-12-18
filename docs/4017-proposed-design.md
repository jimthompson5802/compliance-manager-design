# CALM Hub compliance extension design

Build `calm-hub-extensions/compliance` as a stateful sidecar for one CALM Hub. The designer, CLI, and MCP use the same deterministic mapper and saved report. For the MVP, ship a reviewed subset of one pinned FINOS Common Cloud Controls (CCC) catalog release. The report shows coverage by requirement. The built-in diagram badges show the outcome of checks on declared CALM configuration.

[Issue #4017](https://github.com/finos/architecture-as-code/issues/4017) · [Architect stories](4017-compliance-user-stories.md) · [Stories for other personas](4017-compliance-user-stories-other-personas.md) · [FINOS CCC catalog releases](https://ccc.finos.org/ecosystems/github-releases/)

## Integration with CALM Hub

```mermaid
flowchart TB
    CLI["CALM CLI"]
    Assistant["User's assistant with the calm-ai prompt"]

    subgraph Hub["Existing CALM Hub"]
        Registry["Extension registry"]
        Designer["Designer inspector"]
        MCP["Extension commands via MCP"]
        Proxy["Extension proxy"]
        Architectures["Architecture version API"]
        Decorators["Decorator API and store"]
        Overlay["Built-in control-evaluation overlay"]
    end

    subgraph Compliance["Proposed compliance extension"]
        Manifest["extension.json"]
        Sidecar["HTTP sidecar"]
        Mapper["Deterministic mapper"]
        Rules["Versioned CCC rule sets"]
        Reports["Saved reports and publication progress"]
    end

    Manifest -->|Hub loads at startup| Registry
    Registry -->|UI contributions| Designer
    Registry -->|Command definitions| MCP
    Registry -->|Command discovery| CLI
    Assistant -->|Read a gap for drafting| MCP
    CLI -->|Run or read a mapping| Proxy
    MCP -->|Run or read a mapping| Proxy
    Designer -->|Run action or request a report view| Proxy
    Proxy -->|Authorized request with signed caller identity| Sidecar
    Sidecar -->|Report JSON or UI blocks via Hub| Proxy
    Sidecar -->|Fetch exact version with service credentials| Architectures
    Sidecar -->|Run mapping| Mapper
    Rules --> Mapper
    Mapper -->|Return coverage and evaluation results| Sidecar
    Sidecar <-->|Save or read report| Reports
    Sidecar -->|Publish evaluations as reserved writer| Decorators
    Decorators -->|Supply saved evaluations| Overlay
```

## Compliance extension components

| Component | Functionality |
|---|---|
| **`extension.json`** | Declares the extension ID, Hub API version, routes, and permission scopes. It registers the run action, report views, and CLI/MCP commands so Hub can validate and expose them at startup. |
| **HTTP sidecar** | Runs alongside Hub as a separate HTTP service. It verifies Hub’s signed requests, validates the requested architecture and framework versions, and fetches the exact CALM document using its service credentials. It calls the mapper, saves the run, and publishes evaluations through Hub’s decorator API. It returns the report as structured JSON for CLI and MCP and as blocks for Hub to render in the inspector. |
| **Deterministic mapper** | Takes a CALM document and a selected rule set. It checks applicability at architecture, node, and relationship scope, matches controls by their requirement URLs, and checks the declared configuration of matched controls. It returns requirement coverage, element-level evidence and gaps, and control evaluation outcomes. The same inputs give the same result. |
| **Versioned CCC rule sets** | Supply the reviewed requirement IDs and names, applicability predicates, accepted CALM requirement URLs, and configuration checks. Each immutable file identifies its CCC catalog release and rule-set version so a reviewer can trace a result to the exact rules used. |
| **Saved reports and publication progress** | Keeps the results, input evidence, and architecture and rule-set digests in durable sidecar storage. It supplies reports by architecture version and records which evaluations Hub has accepted so a retry can resume an incomplete publication. |

## Design for the seven stories

| Story | Proposed design |
|---|---|
| [Architect US-01 · Run the mapping](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) | Add a **Run compliance mapping** action in the designer inspector. Label it with the supported catalog version. Use a resource-targeted Hub form when users can choose a version. Submit the exact architecture version on screen. Hub applies its write scope, audit, and request limits. The sidecar verifies the signed call and checks the caller’s read permission before fetching the version. The designer shows a failed run separately from a completed report with zero gaps. |
| [Other personas US-10 · Reproduce and explain](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result) | Ship immutable rule-set files with the catalog release, rule-set version, requirement and rule IDs, applicability predicates, accepted `requirement-url` values, and configuration checks. Evaluate applicability per architecture, node, or relationship. Record the architecture and rule-set digests and the matched signals. Use stable ordering so identical inputs give identical mapping results. |
| [Architect US-02 · Review coverage](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) | Use a `designer-tab` with Hub-rendered stats and a filterable table. Show the catalog release and rule-set version, then each requirement’s ID, name, status, and matching controls. Use **Mapped**, **Gap**, and **Not applicable**. Show the report for the version on screen and prompt the user to run a mapping if it has none. If that version’s content has changed, mark the earlier report as stale. |
| [Architect US-03 · Inspect an element](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) | For the demo, use the `designer-tab`’s existing node and relationship selection context to show requirements for the selected element. For release, add opt-in relationship support to `detail-panel` and preserve node-only behavior for current extensions. Both views query the same saved report by element ID. Distinguish an unevaluated version from an evaluated element with no applicable requirements. |
| [Other personas US-20 · Publish control results](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools) | Write a standard `control-evaluation` decorator for each control checked. Target the exact architecture version, include the control key and requirement URL, and set `applies-to` from the checked elements. Include findings for failed checks. Reserve the type for the sidecar’s Hub writer principal. Use the built-in diagram overlay and decorator endpoints for display and retrieval. Missing controls appear as gaps in the mapping views. |
| [Other personas US-30 · Run through CLI and MCP](4017-compliance-user-stories-other-personas.md#us-30-run-the-same-mapping-through-cli-and-mcp) | Publish `run-mapping` and `get-mapping` manifest commands. The run command accepts an explicit architecture, version, and framework release. The read command retrieves the same structured report shown in the designer, with paging if needed. Use `calm hub ext compliance` and the corresponding `ext_compliance_*` MCP tools. Return distinct errors for unsupported releases, inaccessible targets, and failed runs. |
| [Architect US-04 · Draft a missing control](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Add a `calm-ai` prompt that reads a selected gap and gives the assistant the rule-set version, target scope, and accepted requirement URL. Reuse the control-creation prompt to draft and validate a change. The user reviews and applies it. The mapping sidecar runs without an LLM. |

[Hub extension points](../docs/docs/calm-hub/extension-points.md) · [Control creation prompt](../calm-ai/tools/control-creation.md)

## Mapping and evidence

Carry over deterministic triggers and the control matrix from CALMGuard. Evaluate each predicate against the element it concerns. A control matches when its `requirement-url` is accepted by the rule and its attachment is in the scope the rule allows. An architecture-level control can cover a node or relationship when the rule explicitly allows that scope. Review the rule content and accepted CALM requirement URLs against the pinned CCC release before shipping.

[CALMGuard pre-check](../calm-guard/src/lib/learning/pre-check.ts) · [CALMGuard control matrix](../calm-guard/src/components/dashboard/control-matrix.tsx) · [CCC Core catalog](https://ccc.finos.org/catalogs/core/core/) · [Control evaluation Standard](../calm-hub/mongo/standards/finos.calm/control-evaluation/control-evaluation.decorator.standard.json)

### Example: encryption at rest

Suppose a rule requires an encryption-at-rest control on each database that stores restricted data. It checks whether each database is in scope, looks for a matching control, and checks the declared encryption configuration when it finds one.

| Database | What the mapper finds | Coverage | Control evaluation |
|---|---|---|---|
| `customer-db` | Stores restricted data. A matching control passes the configuration check. | **Mapped** | **Met** |
| `payments-db` | Stores restricted data. A matching control fails the configuration check. | **Mapped** | **Not met**, with a finding |
| `audit-db` | Stores restricted data. It has no control with an accepted requirement URL. | **Gap** | — |
| `demo-db` | Stores no restricted data. | **Not applicable** | — |

The requirement row shows **Gap** because `audit-db` still needs a control. The saved report keeps all four results, including the rule ID, matched signals, and any matching control references. The architect can see where to add a control and where to fix a configuration.

### Option for consideration: Ergo for configuration checks

Ergo can evaluate JSON against a policy and report the input each check read, whether it passed, and why. It can run locally as a Rust CLI or as a Rego library on Open Policy Agent. It is a candidate for checking declared CALM configuration after the mapper determines applicability and matches a control by its `requirement-url` and scope. [Ergo documentation](https://ergo.kosli.com/) · [Ergo report reference](https://ergo.kosli.com/docs/reference/)

In the example above, the sidecar could pass the matched configurations for `customer-db` and `payments-db` to Ergo. It could retain the report as evidence and use the failed check and its reason in the `payments-db` decorator. The mapper would still record the gap for `audit-db` and mark `demo-db` as out of scope.

Before choosing an evaluator, try the local Ergo CLI against the example with pinned engine and policy versions. Check that repeated runs produce the same report, validate the resulting CALM decorators, and check how missing configuration and engine errors appear in Hub. Weigh the reusable policies and per-check evidence against the added runtime dependency.

## Storage and publication

Keep the report, the inputs needed to reproduce it, and publication progress in a durable sidecar store. The report retains gaps and applicability reasons that a control decorator cannot represent. Hub writes decorators individually. Serialize publication for the same architecture version, track each write, and reconcile retries against Hub before creating another decorator. Mark the run complete only after all planned writes succeed. Some badges can appear during an incomplete publication. Show that state in the inspector and have a retry resume the same run.

Use a writable Hub deployment for the demo. The GitHub decorator store currently does not support writes.

[Decorator write rules](../docs/docs/calm-hub/mcp-and-api.md#decorator-write-rules) · [GitHub decorator store](../calm-hub/src/main/java/org/finos/calm/store/github/GitHubDecoratorStore.java)

## Permissions and entry points

`hubData` is limited to read-only routes, and a manifest command cannot use a route with `hubData`. After checking the caller’s signed permissions, the sidecar fetches the exact architecture version with a namespace-scoped service account. It uses its reserved writer identity to publish evaluations. The action and command can share a route for the initial pinned release. A framework-picker form needs its own route and can call the same mapping and publication code.

[Extension access](../docs/docs/calm-hub/extension-access.md) · [Manifest validation](../calm-hub/src/main/java/org/finos/calm/extensions/ExtensionManifestLoader.java)

## Demo and release checks

For the demo, show a mapped control, a gap on a second element, a failed configuration check, and the same report retrieved through CLI and MCP.

Before release, test both sides of each shipped applicability predicate, denied access, recovery from partial publication, decorator schema validity, and performance within Hub’s limits. Check that Hub loads the manifest and that CI builds the extension. Document the supported frameworks and rule-set versions, the deployment settings, and the `calm-ai` prompt.

The project still needs to select the CCC catalog release and subset, and name who will review and maintain the rules. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

## Enable a CALM Hub chat provider

| | CALM AI Assistant | CALM Hub chat provider |
|---|---|---|
| Setup | A developer runs `calm init-ai` to install CALM prompts and skills for a coding assistant. | A Hub operator selects an extension service with `calm.extensions.chat-provider`. |
| Where it runs | In a coding assistant such as Copilot, Claude Code, or Codex. | In the Hub chat page, resource inspector, or search. The extension service generates and streams the reply. |
| Context | Repository files the coding assistant can access. | Chat history, plus the architecture version or namespace the user shares and the data Hub permits for that context. |
| [Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Draft and validate a missing control in a local CALM file for the architect to review. | Draft a control beside the open architecture and return a proposal the user can review and save. |

The Hub drafting workflow is optional and can use GPT-6.2 Sol through the adapter described below. Keep control mapping deterministic in either workflow. An external coding assistant can also query CALM documents through Hub’s experimental MCP server.

[CALM AI Tools](https://calm.finos.org/working-with-calm/calm-ai-tools/) · [Hub MCP server](../docs/docs/calm-hub/mcp-and-api.md#mcp-server)

### Select and register the provider

1. Put the manifest in `<calm.extensions.dir>/<extension-id>/extension.json`. Use the same ID in the folder and the manifest. Declare a `contributes.chat` entry that points to a read-only `POST` route with no path parameters, such as `/chat`.
2. Set `calm.extensions."<extension-id>".backend-url` to the running extension service. Extensions are enabled by default. Set `calm.extensions.chat-provider` to the extension ID if it has one chat entry or to `<extension-id>/<entry-id>` to select a specific entry.
3. Configure Hub’s signing keys and have the backend verify Hub’s signed identity assertion. The extension service holds its model credentials. Hub reads the manifest and settings at startup. An absent provider setting leaves chat hidden, and an invalid selection prevents startup.

Hub exposes one selected provider through `/chat` and the architecture or pattern inspector. Submitted searches can also ask that provider in parallel with ordinary search. A fresh search sends only the query. A chat entry can include an opening, suggested questions, attachments, or an inspector companion view from the same extension. The companion can refresh after a successful reply. The manifest can also control menu visibility and chat availability per caller.

[Hub settings](../docs/docs/calm-hub/index.md#extensions) · [Chat manifest and behavior](../docs/docs/calm-hub/extension-points.md#chat) · [Build and install an extension](../docs/docs/tutorials/advanced/hub-extension.md)

### Run the local demo

From `calm-hub/`, create the demo signing keys and start Hub:

```bash
mkdir -p ../sandbox/keys
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 \
  -out ../sandbox/keys/hub-private.pem
openssl pkey -in ../sandbox/keys/hub-private.pem \
  -pubout -out ../sandbox/keys/hub-public.pem

../mvnw quarkus:dev -Pstandalone,server-only \
  -Dcalm.extensions.dir=local-dev/extensions \
  -Dcalm.extensions.example-services.backend-url=http://localhost:8091 \
  -Dcalm.extensions.identity.private-key-location=../sandbox/keys/hub-private.pem \
  -Dcalm.extensions.identity.public-key-locations=../sandbox/keys/hub-public.pem \
  -Dcalm.extensions.allow-without-auth=true \
  -Dcalm.extensions.chat-provider=example-services/assistant
```

In a second terminal, from `calm-hub/`, run `node local-dev/extensions/example-services/server.mjs`. With the Hub UI running, open `/chat` and send a message. **Service assistant** returns a scripted reply. The standalone demo allows extensions with Hub authentication disabled for local development.

[Example setup](../calm-hub/local-dev/extensions/example-services/README.md) · [Example manifest](../calm-hub/local-dev/extensions/example-services/extension.json) · [Example backend](../calm-hub/local-dev/extensions/example-services/server.mjs)

### Connect GPT-6.2 Sol

Use an existing service if it implements the Hub chat protocol. The repository provides the scripted demo as a starting point for an OpenAI adapter. Keep the demo’s route and identity verification, and replace the scripted reply in `streamChat()` with a call to the OpenAI Responses API.

1. Supply `OPENAI_API_KEY` to the backend process. Call `POST /v1/responses` with `model: "gpt-6.2-sol"` and `stream: true`.
2. Map the roles and text in `request.messages` to the OpenAI input. Include relevant context the user shared. Hub checks access and can supply the exact document version in `context.document`, the selected node in `context.selectedElement`, or a namespace alone. A route that declares `hubData` can also receive permitted patterns, standards, or other configured data for that context. The demo enables `opensConversation`, so it may receive an empty message list when starting a conversation with shared context. Generate an opening in that case or remove the manifest option for the initial adapter.
3. Return `200` with `Content-Type: text/event-stream`. Translate OpenAI’s `response.output_text.delta` to Hub’s `delta` with `{"text":"..."}`. Emit `done` on success or `error` on failure and close the reply. Abort the upstream call when Hub closes the connection on **Stop**. Hub reuses the message ID on **Retry** and enforces stream and size limits.
4. Test a question from `/chat`, then open an architecture’s inspector with **Share** enabled and ask the provider to name a node. These checks exercise text streaming and shared document context.

The tab keeps the conversation in memory and sends the history with each turn. Hub audits the operation and shared resource identifiers without recording the chat text in the audit entry. Hub also supports citations, status updates, suggested replies, and proposals. A proposal presents a **Review** button and the user saves it with their own permissions.

[Hub chat request](../docs/docs/calm-hub/extension-points.md#chat-request) · [Hub reply events](../docs/docs/calm-hub/extension-points.md#chat-reply) · [GPT-6.2 Sol](https://developers.openai.com/api/docs/models/gpt-6.2-sol) · [OpenAI streaming guide](https://developers.openai.com/api/docs/guides/streaming-responses)

### VS Code release context

The local tags `vscode-v0.9.7` through `vscode-v0.9.9` span 144 commits and 1,072 changed files in the monorepo. The extension changes in 0.9.8 were support for Hub string resource IDs, fixes for same-stem standards and pinned versions, and guards for diagram-changing shortcuts in read-only mode or text inputs. Version 0.9.9 serialized canvas edits to prevent invalid JSON and constrained container resizing to fit child nodes. The narrower 0.9.8 to 0.9.9 range spans 55 commits and 488 changed files. That range also includes Hub chat, wizard, archive, and diagram work, CLI support for TypeScript transformers through Node type stripping, and documentation, dependency, and CI changes.

[VS Code changelog](../calm-plugins/vscode/CHANGELOG.md) · [Full tag comparison](https://github.com/finos/architecture-as-code/compare/vscode-v0.9.7...vscode-v0.9.9)

## CALM AI Assistant and CALM Hub chat provider

The CALM AI Assistant gives a coding assistant CALM modeling guidance. A CALM Hub chat provider connects the Hub UI to a service that answers questions.

| Aspect | CALM AI Assistant | CALM Hub chat provider |
|---|---|---|
| Setup | A developer runs `calm init-ai` to install CALM prompts and skills in a repository. | A Hub operator deploys an extension service and selects it with `calm.extensions.chat-provider`. |
| User interface | A coding assistant such as Copilot, Claude Code, or Codex. | Hub’s chat page, resource inspector, and search answers. |
| Context | Files and tools available to the coding assistant in the development environment. | Conversation history and any architecture, pattern, or namespace the user shares. Hub checks access before passing shared data. |
| Model | The coding assistant supplies the model and runs the prompts or skills. | The extension service determines how to answer and holds credentials for any model it uses. |
| Typical use | Discover an architecture from source code, edit a CALM file, or explain a validation error. | Explain a published architecture, answer questions about a selected node, or propose a document for the user to review and save. |

An external coding assistant can also use Hub as a data source through its experimental MCP server. In that setup, the assistant calls Hub’s tools.

[CALM AI Tools](https://calm.finos.org/working-with-calm/calm-ai-tools/) · [Hub chat extension](../docs/docs/calm-hub/extension-points.md#chat) · [Hub MCP server](../docs/docs/calm-hub/mcp-and-api.md#mcp-server)

## Revised compliance extension design with Hub chat

Build `calm-hub-extensions/compliance` as a stateful sidecar for one CALM Hub. The designer, CLI, and MCP use the same deterministic mapper and saved report. For the MVP, use a reviewed subset of one pinned FINOS Common Cloud Controls (CCC) catalog release. The report shows requirement coverage, and Hub’s built-in overlay shows control evaluation outcomes. Add a read-only chat handler inside the sidecar so architects can ask about saved findings and request draft fixes while viewing the report.

### Integration with CALM Hub

```mermaid
flowchart TB
    CLI["CALM CLI"]
    Assistant["User's assistant with the calm-ai prompt"]
    Model["Model API, such as GPT-6.2 Sol"]

    subgraph Hub["Existing CALM Hub"]
        Registry["Extension registry"]
        Designer["Designer inspector"]
        Chat["Hub chat and chat endpoint"]
        MCP["Extension commands via MCP"]
        Proxy["Extension proxy"]
        Architectures["Architecture version API"]
        Decorators["Decorator API and store"]
        Overlay["Built-in control-evaluation overlay"]
    end

    subgraph Compliance["Proposed compliance extension"]
        Manifest["extension.json"]
        subgraph Sidecar["HTTP sidecar"]
            Routes["Mapping and report handlers"]
            ChatHandler["Read-only chat handler"]
        end
        Mapper["Deterministic mapper"]
        Rules["Versioned CCC rule sets"]
        Reports["Saved reports and publication progress"]
    end

    Manifest -->|Hub loads at startup| Registry
    Registry -->|UI contributions| Designer
    Registry -->|Operator selects the chat entry| Chat
    Registry -->|Command definitions| MCP
    Registry -->|Command discovery| CLI
    Assistant -->|Read a gap for drafting| MCP
    CLI -->|Run or read a mapping| Proxy
    MCP -->|Run or read a mapping| Proxy
    Designer -->|Run action or request a report view| Proxy
    Proxy <-->|Signed requests and report responses| Routes
    Routes -->|Fetch exact version with service credentials| Architectures
    Routes -->|Run mapping| Mapper
    Rules --> Mapper
    Mapper -->|Return coverage and evaluation results| Routes
    Routes <-->|Save or read report| Reports
    Routes -->|Publish evaluations as reserved writer| Decorators
    Decorators -->|Supply saved evaluations| Overlay

    Designer -->|Show report as chat companion| Chat
    Chat -->|Signed request with shared context| ChatHandler
    ChatHandler -->|Read through the shared report lookup| Reports
    ChatHandler <-->|Relevant findings and drafted reply| Model
    ChatHandler -->|Stream explanation or proposal| Chat
    Chat -->|User reviews and saves with Hub permissions| Architectures
```

### Component responsibilities

| Component | Responsibility |
|---|---|
| **`extension.json`** | Registers the mapping action, report views, and CLI/MCP commands. Declares a `chat` entry with a dedicated read-only `POST` route and names the report’s `designer-tab` route as its companion. |
| **HTTP sidecar and mapping handlers** | Verify Hub’s signed requests, validate the architecture and framework selection, and fetch the exact architecture version. Run the mapper, persist the report, and publish evaluations through Hub’s decorator API. Return report data as inspector blocks or structured JSON for CLI and MCP. |
| **Deterministic mapper** | Check applicability at architecture, node, and relationship scope. Match controls by accepted requirement URLs, check declared configurations, and return requirement coverage, element-level evidence, gaps, and control outcomes. |
| **Versioned CCC rule sets** | Supply reviewed requirement IDs and names, applicability predicates, accepted CALM requirement URLs, and configuration checks. Identify the catalog release and the immutable rule-set version used for each result. |
| **Saved reports and publication progress** | Keep findings, evidence, architecture and rule-set digests, and publication progress in durable sidecar storage. Serve the same report to the inspector, CLI, MCP, and chat. Track accepted decorator writes so a retry can resume publication. |
| **Chat handler inside the sidecar** | Verify Hub’s signed identity assertion and reuse the report view’s permission checks and lookup. Retrieve the report for the shared architecture version and framework release, narrow the evidence to the question or selected node, and stream an explanation with references. Validate draft changes before returning a proposal. |
| **Hub chat and designer inspector** | Display the report beside the conversation, pass shared architecture context, and render streamed replies, citations, and proposals. Hub applies the user’s permissions when they review and save a proposal. |
| **Model API** | Turn supplied evidence into an explanation or draft a control using the relevant finding, target scope, and accepted requirement URL. The sidecar supplies the model credentials and translates the reply into Hub chat events. |

The chat handler is the only new component inside the extension. It uses the same process, report store, and permissions as the mapping and report handlers. The operator selects it with `calm.extensions.chat-provider=compliance` when the extension has one chat entry. Mapping and report entry points work independently of the operator’s chat selection. [Hub chat and companion documentation](../docs/docs/calm-hub/extension-points.md#chat)

### Design for the seven stories

| Story | Revised design |
|---|---|
| [Architect US-01 · Run the mapping](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) | Use the explicit **Run compliance mapping** action or command for the exact architecture version and selected framework release. If chat finds a missing or stale report, it directs the architect to that action. |
| [Other personas US-10 · Reproduce and explain](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result) | Record the catalog release, rule-set version, rule IDs, architecture digest, and matched evidence. The mapper evaluates these inputs deterministically. Chat explains saved findings using those references. |
| [Architect US-02 · Review coverage](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) | Show **Mapped**, **Gap**, and **Not applicable** in the designer tab, with rule-set version and matching controls. Mark stale reports. Show the same tab as the inspector chat companion. |
| [Architect US-03 · Inspect an element](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) | Use the designer tab’s node and relationship context for the demo. For release, add opt-in relationship support to the detail panel as in the original design. In chat, use the selected node when Hub supplies it. Use an explicit element ID for a relationship question and resolve it against the saved report. |
| [Other personas US-20 · Publish control results](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools) | Publish standard `control-evaluation` decorators from the mapping path. Target the exact version, record the control key and requirement URL, and set `applies-to` to the assessed elements. Publish as the reserved writer and display outcomes through the built-in overlay. |
| [Other personas US-30 · Run through CLI and MCP](4017-compliance-user-stories-other-personas.md#us-30-run-the-same-mapping-through-cli-and-mcp) | Keep `run-mapping` and `get-mapping` as manifest commands. These use the same mapper and report lookup and distinguish unsupported releases, denied access, and failed runs. |
| [Architect US-04 · Draft a missing control](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Keep the `calm-ai` prompt for work in a coding assistant. In Hub, the user can ask chat for a draft based on the selected finding. The handler supplies the rule-set version, target scope, and accepted requirement URL, then validates the draft and returns a proposal. The architect reviews and saves it, then runs the mapper again to check the result. |

### Evidence, storage, and permissions

Use the same applicability predicates, control matches, and configuration checks as the original design. For example, a question about `audit-db` uses the saved encryption-at-rest finding to explain why the rule applies and which matching control is missing. The report can also distinguish a mapped control whose configuration failed, such as the one on `payments-db`. If the mapper uses Ergo for configuration checks, store its evidence in the report for chat and the designer to read.

Keep reports and publication progress in durable sidecar storage. Serialize decorator publication for a given architecture version and reconcile retries before creating another decorator. Chat reads the saved report for the shared version and checks its architecture digest before presenting findings. A question without a shared architecture can ask the user to share one before retrieving a specific report. Use a writable Hub deployment for decorator publication and proposal saves.

Reuse the sidecar’s caller checks and version lookup before reading any report. Send the model the relevant findings and evidence from the authorized report. The chat route has read-only scope. Mapping and decorator publication use the explicit action or command path, and proposal saves use the architect’s Hub permissions.

### Configure the AI provider and model

Configure Hub to select the compliance extension and direct requests to its backend. Configure the AI provider, model, and credentials in the sidecar deployment.

```properties
# CALM Hub application.properties
calm.extensions.chat-provider=compliance
calm.extensions.compliance.backend-url=https://compliance.example.org
```

```bash
# Compliance sidecar environment
COMPLIANCE_AI_PROVIDER=openai
COMPLIANCE_AI_MODEL=gpt-6.2-sol
# Inject OPENAI_API_KEY from the deployment's secret store.
```

The sidecar reads and validates these settings at startup. It uses the provider to select the API client and passes the configured model ID with each request. Start with an OpenAI implementation. Changing the OpenAI model requires a sidecar configuration change and restart. Adding a provider with a different API requires a client for that API. Only the deployment operator sets the provider, model, and any API endpoint.

AI settings are optional for the sidecar. The mapper, report views, and CLI/MCP commands can run without them. If chat is selected but its settings are missing or invalid, log the configuration problem and return an unavailable response from the chat route. Leave the compliance provider unselected in Hub for deployments without AI.

### Demo and release checks

Show the same mapped control, gap, failed configuration check, and report retrieved through CLI and MCP as in the original demo. Then open chat beside the report, ask why `audit-db` has a gap, and request a draft. Review and save the proposal as an authorized user, then run the mapper again to check the result.

Before release, verify the same rule, permission, retry, decorator validation, and performance cases as the original design. Add checks for denied report access through chat, stale or missing reports, a failed or interrupted model stream, and proposal review and save permissions. Verify the mapping action and report entry points with chat disabled.

[Issue #4017](https://github.com/finos/architecture-as-code/issues/4017) · [Hub chat requests](../docs/docs/calm-hub/extension-points.md#chat-request) · [Hub proposals](../docs/docs/calm-hub/extension-points.md#proposals)

## Discussion notes on deterministic CCC checks

Much of the guidance in CALMGuard’s FINOS CCC skill can become TypeScript rules over parsed CALM data. Start with explicit signals such as declared protocols. CALMGuard’s control-key mappings can inform rule design. For the Hub mapper, use the accepted requirement URLs and scope from the reviewed rule set. Validate the skill’s mappings against the pinned CCC catalog release before using them in findings.

Each rule defines when it applies and what evidence it needs. Apply the same rule across architectures without hard-coding node IDs, tiers, or cloud providers. For example, a backup rule can apply to any node declared stateful. A resilience rule can count the distinct failure domains for a workload when the policy specifies how many it needs. Record insufficient evidence when required facts are missing, including facts needed to decide whether the rule applies.

### Example of a transport check

Apply a TypeScript function to each CALM `connects` relationship. Read its ID and declared protocol and return the outcome with that evidence.

```typescript
import type { CalmRelationship } from '@/lib/calm/types';

type TransportFinding = {
  relationshipId: string;
  status: 'pass' | 'fail' | 'insufficient-evidence';
  evidence: string;
};

export function checkDeclaredTransport(
  relationship: CalmRelationship,
): TransportFinding | undefined {
  if (!('connects' in relationship['relationship-type'])) {
    return undefined;
  }

  const relationshipId = relationship['unique-id'];
  const protocol = relationship.protocol;

  switch (protocol) {
    case 'HTTPS':
    case 'TLS':
    case 'mTLS':
      return {
        relationshipId,
        status: 'pass',
        evidence: `Connection declares ${protocol}.`,
      };
    case 'HTTP':
      return {
        relationshipId,
        status: 'fail',
        evidence: 'Connection declares plaintext HTTP.',
      };
    default:
      return {
        relationshipId,
        status: 'insufficient-evidence',
        evidence: protocol
          ? `${protocol} alone does not establish transport encryption.`
          : 'Connection has no declared protocol.',
      };
  }
}
```

| Declared protocol | Outcome for the declared-transport check |
|---|---|
| `HTTPS`, `TLS`, or `mTLS` | Pass. The relationship declares encrypted transport. |
| `HTTP` | Fail. The relationship declares plaintext HTTP. |
| `JDBC` or no protocol | Insufficient evidence. An explicit TLS setting can resolve the JDBC case. |

This check works for any `connects` relationship and gives the same result for the same input. A TLS version requirement needs explicit version evidence. Verification of runtime enforcement needs evidence from the deployed system. Preserve insufficient evidence in the report independently of coverage and pass or fail.

If a future report includes a score, define the weights, applicability, and treatment of missing evidence. The skill gives score bands and leaves the calculation open. The mapper owns the findings. Chat can explain them or draft remediation from the saved evidence.

[CALMGuard FINOS CCC skill](../calm-guard/skills/FINOS-CCC.md) · [Compliance mapper](../calm-guard/src/lib/agents/compliance-mapper.ts) · [Deterministic pre-check](../calm-guard/src/lib/learning/pre-check.ts)
