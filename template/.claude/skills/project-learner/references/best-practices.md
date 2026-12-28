# Checking best practices

## How to judge
1. **Look for the project's answer first.** A choice that differs from the usual one may be deliberate. Check `Docs/decisions/`, comments and `git log` before calling it a gap.
2. **A gap needs evidence and a consequence.** "No tests" is weak. "`src/payments/` has no tests and changed 14 times this quarter" can be acted on. If you cannot name what could go wrong, leave it out.
3. **Match advice to the installed version.** Framework guidance changes between major versions. Check the official docs for that version before you recommend a pattern; if you cannot, mark it (inferred).
4. **Match advice to the size of the project.** Do not recommend layers, services or tools for a problem it does not have.
5. **Rank by risk.** High: security, data loss, money. Medium: likely bugs, slow delivery. Low: tidiness. Report about ten at most.

## What to check
| Area | Questions |
|---|---|
| Structure | Is there one clear place for each kind of code? Do modules import each other's internals or form cycles? |
| Boundaries | Is business logic kept out of UI and route handlers? Is external data access in one layer? |
| Types and validation | Is strict typing on? Is input validated where it enters the system? Are API types shared or generated, or copied by hand? |
| Errors | Is there one error shape? Are errors swallowed? Do users see useful states for loading, empty and failed? |
| Security | Is authorization checked on the server for each resource? Are secrets out of git? Are queries parameterized? |
| Data | Are schema changes made by migrations? Are related writes in a transaction? Are there queries inside loops? Do common filters have indexes? |
| Tests | Are the riskiest paths tested? Do tests run in CI? |
| Delivery | Is a lockfile committed? Does CI run lint, types and tests before merge? Can a release be rolled back? |
| Operations | Are there structured logs, error tracking and a health check? Is personal data kept out of logs? |
| Dependencies | Is anything unsupported, duplicated or unused? |
| Onboarding | Can a new developer run it from the README? Is there an `.env.example`? |
| Accessibility (UI) | Are there labels, focus states and keyboard support? |

For secrets, check only whether a file is tracked (`git ls-files | grep -i env`). Do not open it.
