# How the compliance demo builds the rule-set decorator

```mermaid
flowchart TD
    A["0.1.0.rule-set.json"] -->|"Read and parse at line 138"| B["setup-demo-hub.mjs:137<br/>seedRuleSet()"]
    B -->|"No match at line 140<br/>Build POST body at line 141"| C["rule-set-store.ts:23<br/>ruleSetDecorator(data)"]
    C -->|"Validate against the CCC catalog at line 24"| D["rule-set.ts:85<br/>readRuleSet(data, catalog)"]
    D -->|"Return the validated rule set"| C
    C -->|"Pass type, version, target, data, and applies-to at line 25"| E["payload-schemas.ts:36<br/>decorator(...)"]
    E -->|"Set $schema at line 39<br/>Set target-type: [architecture] at line 43"| F["Decorator JSON"]
    F -->|"POST as compliance-reviewer<br/>setup-demo-hub.mjs:141"| G["DecoratorResource.java:211<br/>CALM Hub decorator API"]
    G -->|"Call createDecorator at line 232"| I["DecoratorWriteService.java:80<br/>Validate and pass to the store"]
    I -->|"Call the store at line 91"| H["MongoDecoratorStore.java:172<br/>Insert into MongoDB"]
```

`ruleSetDecorator(data)` supplies the rule-set-specific fields. It uses the rule-set version as `unique-id`, sets `type` to `compliance-rule-set`, and sets `target` to `["/compliance/rule-sets/ccc-core"]`. The shared `decorator()` builder adds `"target-type": ["architecture"]`. [Rule-set wrapper](../calm-hub-extensions/compliance/src/rule-set-store.ts) · [Shared builder](../calm-hub-extensions/compliance/src/payload-schemas.ts)

`seedRuleSet()` uses the same `type` and `target` to check for an existing decorator before posting. Lines 142–144 read the saved record back and verify the version and creator. [Demo setup](../calm-hub-extensions/compliance/setup-demo-hub.mjs)
