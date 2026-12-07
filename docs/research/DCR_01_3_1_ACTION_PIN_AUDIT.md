# DCR.01.3.1 — Action pin investigation

Frozen candidate base 66bd304d36f03e8e02fc0656632273b5490a7acb; 2 mutable reference occurrences confirmed in 1 files. On 2026-12-07 each upstream major tag was resolved through the official GitHub commits API; GitHub reported commit verification=true. Action manifests at resolved SHAs were retrieved. This verifies the tag resolution at observation time, not a complete review or proof of safety. No workflow edited, no runtime upgrade, no activation, no merge. Candidate replacements below preserve the observed major-tag target, not necessarily earlier historical executions.

| File and blob | Line | Mutable ref | Candidate SHA |
|---|---:|---|---|
| .github/workflows/apex-seguranca-python.yml (6b9a6862a74a8b507bdc1f8122e5bdc8aeeee5f5) | 103 | github/codeql-action/init@v4 | 915412ff23e8b7659517e607487dbeae018f2934 |
| .github/workflows/apex-seguranca-python.yml (6b9a6862a74a8b507bdc1f8122e5bdc8aeeee5f5) | 109 | github/codeql-action/analyze@v4 | 915412ff23e8b7659517e607487dbeae018f2934 |

Provenance: https://api.github.com/repos/actions/setup-python/commits/v5 ; https://api.github.com/repos/actions/upload-artifact/commits/v4 ; https://api.github.com/repos/actions/download-artifact/commits/v4 ; https://api.github.com/repos/actions/checkout/commits/v4 ; https://api.github.com/repos/github/codeql-action/commits/v4 . Only applicable entries above. Review release notes, runner compatibility (Node20 or Node24 as applicable), permissions, artifact protocol, CodeQL availability, and exact SHA CI before applying pins. Do not invoke self-hosted runners or unrelated/full QA; no changes to #213. Rollback: discard proposal branch. Status: investigated; integration and exact candidate workflow regressions NOT_RUN.
