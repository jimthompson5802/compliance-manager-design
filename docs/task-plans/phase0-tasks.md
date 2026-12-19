# Phase 0 task plan for #4017

Phase 0 ends with maintainer agreement on the MVP, reviewed STRIDE-to-CCC mappings, and a writable Hub demo with expected results for each fixture.

## 0.1 Confirm scope and ownership — Complete

Review US-01 through US-05 with maintainers. Confirm the compliance extension boundary, one STRIDE assessment per architecture version, one pinned CCC release, and use of the existing designer tab and decorator view. Name the implementation owner, rule-set reviewer, and rule-set maintainer.

**Done when** maintainers record their agreement and the named owners in #4017.

## 0.2 Pin the catalog and review the initial mappings

Confirm the exact CCC release and first rule-set version. Review CALMGuard’s guidance against that release. For each accepted mapping, record the STRIDE threat, CCC requirement ID and name, applicability condition, accepted requirement URLs, permitted control scope, and remediation guidance. Identify conditions that can return **Undetermined** when a required field is missing.

**Done when** the reviewer approves the catalog and mapping table, and each applicability check traces to an accepted mapping. Include **Undetermined** cases only where an approved rule can produce them.

## 0.3 Define the fixture versions

Include the Submit Payment STRIDE assessment in a fixture set with two versions of one architecture and a second architecture. Give each fixture version its own valid assessment. Include a version with no declared controls and designate a version to keep without a saved report for designer checks.

**Done when** the fixture inventory records each architecture, exact version, assessment, and flow. Each assessment references node and relationship IDs present in its assigned version.

## 0.4 Define expected applicability

Include applicable and explicitly inapplicable elements, a relationship target, an unmapped threat, and a missing-field case for each reviewed condition that can return **Undetermined**. Record the elements that should show each Submit Payment threat badge.

**Done when** the expected-results table records the applicability result for each threat, requirement, and affected element, plus an entry for each unmapped threat. Record the missing field where relevant. Record an endpoint finding only when the threat names that node.

## 0.5 Define expected control coverage

Add a matching control at a permitted scope, an applicable element with no matching control, a control with an unrecognized requirement URL, and a control at a disallowed scope. Use the same reviewed mappings as in task 0.4.

**Done when** the expected-results table identifies which control produces **Mapped** and which cases remain **Gap**. Where applicable, record an **Undetermined** element alongside another element with a matching control.

## 0.6 Prepare the writable Hub demo

Use a writable Hub build with the ADR 0020 decorator storage layout. Seed the architectures and assessments in a demo namespace. Prepare authorized, read-only, and denied callers for Phase 2 access checks.

**Done when** the team can reseed the namespace, open each exact version, resolve its assessment, and verify the three callers’ access. Record which version to keep without a report for designer checks.

## 0.7 Hold the Phase 0 exit review

Review the scope, owners, pinned versions, fixture inventory, expected results, and demo setup. Resolve any discrepancies between the approved mappings and the fixture expectations.

**Done when** the implementation owner can start Phase 1 from the approved mappings and compare mapper output against the fixture expectations.

## Task order

Start tasks 0.1 and 0.2 together. Draft the fixture inventory and prepare Hub while mapping review is underway. Finalize the expected results and seed the demo after the reviewer approves the mappings. Use one expected-results table for applicability and control coverage.

[Implementation plan](../4017-compliance-plan.md) · [Proposed design](../4017-proposed-design.md) · [Architect stories](../4017-compliance-user-stories.md)
