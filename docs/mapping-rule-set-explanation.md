# Mapping Rule Set: `0.1.0.rule-set.json`

File: `calm-hub-extensions/compliance/fixtures/ccc-rules/0.1.0.rule-set.json`

A fixture rule set. It maps threat classifications to FINOS Common Cloud Controls (CCC) objectives. It also defines the concrete requirements that the compliance mapper checks against a CALM architecture. It has four top-level keys.

## 1. Header

| Key | Meaning |
|---|---|
| `framework` | `"FINOS CCC"` |
| `version` | Rule-set version, `0.1.0` |
| `catalog` | The CCC catalog the rules come from. It gives the release (`core/core/v2026.11`), the exact commit SHA and a permalink to `controls.yaml`. This pins the rules to a known catalog state. |

## 2. `mappings[]`: classification → threats → objectives

This is the entry point. Each entry says: "when an architecture shows this classification, these CCC threats apply, and these objectives counter them."

- `classification` has a `scheme` and a `value`. The schemes are STRIDE (`information-disclosure`, `tampering`, `repudiation`, `denial-of-service`) and CWE (`CWE-639`).
- `cccThreats[]` lists threats such as `CCC.Core.TH01`, each with an `id` and a `description`. Each threat points to `objectives[]`. An entry in that list has an `objective` ID (for example `CCC.Core.CN02`) and a short `description`.

Threat descriptions repeat. `TH02` appears under both `information-disclosure` and `tampering`, and both times it points to `CN01`. The same threat can therefore come from more than one classification.

| Classification | Threat | Objective |
|---|---|---|
| STRIDE information-disclosure | TH01 | CN02 (encrypt at rest) |
| STRIDE information-disclosure | TH02 | CN01 (encrypt in transit) |
| STRIDE tampering | TH02 | CN01 |
| CWE-639 | TH01 | CN05 (least privilege) |
| STRIDE repudiation | TH07 | CN04 (logging) |
| STRIDE denial-of-service | TH12 | CN15 (rate limits) |

## 3. `objectives[]`: the checkable detail

There is one entry for each objective that the mappings reference: CN01, CN02, CN04, CN05 and CN15. Each entry has:

- **`id` and `name`**: for example `CCC.Core.CN01` and "Encrypt Data for Transmission".
- **`requirements[]`**: the requirements that the demo can evaluate. Each requirement has:
  - `id`: a local slug, such as `exposed-connection-encryption-in-transit`.
  - `requirementId`: the upstream CCC ID, such as `CCC.Core.CN01.AR01`.
  - `name`: the requirement title.
  - `scope`: `node` or `relationship`. It says which kind of CALM element the requirement attaches to.
  - `appliesWhen`: a filter on CALM elements. `type` matches the node type or relationship type (`connects`, `database`, `service`). The optional `metadata` must match exactly. For example, CN01 only matches `connects` relationships with `port-exposed: true` and `traffic-type: non-ssh`.
  - `guidance`: three short texts, for `configuration`, `evidence` and `drafting`. Each says what to set, what to record, and how to describe it in a control response.
  - `preferredSchemaUrl` (optional): a requirement schema URL. Only CN01 and CN02 have one.
- **`skipped[]`**: upstream requirements that this fixture does not use. Each has a `requirementId` and a `reason`, such as "outside this fixture's scope" or "applies only to TLP Red". This records why the subset is deliberately partial. CN02 has none.

## How the parts fit together

```
classification (STRIDE/CWE)
   └─► cccThreats (TH..)
         └─► objectives (CN..)  ──lookup by id──►  objectives[].requirements[]
                                                      └─ appliesWhen picks matching nodes/relationships
```

The mapper sees a classification on an architecture. It follows it to threats and then to objective IDs. It then looks up each objective in the `objectives` section and uses `appliesWhen` and `scope` to find the elements that need controls. `guidance` and `preferredSchemaUrl` then describe what the control should say.

Note: this describes the file only. It does not confirm how the mapper code in `calm-hub-extensions/compliance` uses these keys.
