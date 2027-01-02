# Phase 37C · Private release review

**Decision on 2027-01-02 • HOLD.** Review the [draft notes](release-notes-37C.md), [tester instructions](preview-37C.md) and [machine-readable manifest](preview-37C.json) together. No upload, GitHub draft, tag, public download or Discord URL exists for this candidate.

| Item | Proposed value for owner review |
|---|---|
| Repository | [Syntax555/PolestarCompanion](https://github.com/Syntax555/PolestarCompanion), repository 1512750570 |
| Title | Polestar Companion · Developer Preview 0.22.0-preview.1 |
| Tag | `v0.22.0-preview.1`, proposed only. The development line remains `0.22.0-dev`. A future playable alpha needs a distinct version and test record. |
| Source | [Verified addon source](https://github.com/Syntax555/PolestarCompanion/commit/43003b08a8643cb7f5c266c3cb2e2657ac8fd6d7) and the [pinned local recipe](../tools/preview.py). The parent commit alone does not include this recipe. No tag target has been authorized. |
| Single intended install asset | `PolestarCompanion-0.22.0-preview.1.zip`, 48,409 bytes. SHA-256 `7ac0e275757238ab3c7583247b5ce8c71afa129da3ddde4104e2671f0d84afab` |
| Proposed GitHub settings | Prerelease enabled. Latest disabled. No automatic publishing, stable update, CurseForge upload or cross-posting. Keep GitHub-generated source archives out of the installation instructions. |
| Audience now | Owner review only, offline. No external recipients. No approved live build. |

## Approval matrix

| Check | Result | Evidence needed to change the decision |
|---|---|---|
| Source identity and reproducibility | **PASS offline** | Preserve the exact recipe, notes and [hashes](preview-37C.json). Any edit or required notice reopens review. |
| Diagnostic scope | **PASS offline** | Only `/pcdiag` and `/pcdiag export`. The [archive tests](../tests/test_preview.py) cover both TOCs. Confirm actual loading, export privacy, refusal and removal in an authorized environment before any field claim. |
| Security and privacy | **PASS for reviewed bytes** | [Inventory and text checks](LICENSING.md#package-and-privacy-checks) are limited to the exact candidate. Recheck the final source and asset, including attribution files. Never distribute a save, probe snapshot or upstream pack. |
| Rights and attribution | **BLOCKED** | GPL-3.0-only selected for original code. Resolve packaging obligations, applicable terms, contributions, integration permissions, required notices and name usage. Record the decision in [licensing](LICENSING.md). |
| Developer Preview distribution | **PENDING** | Requires independent package clearance and explicit approval naming scope, recipient set, source, tag if applicable, asset, hash and notes. There is no general tester authorization. |
| Playable Completionist alpha | **BLOCKED** | [37B](phases/37B.md) has no live GO. Resolve the issues below and test a different, fully reviewed gameplay ZIP from scratch. Never promote this diagnostic ZIP by renaming it. |
| GitHub download | **PENDING** | Only after release approval and actual publication. No download link has been inferred. |
| Speed and final product | **OUT OF SCOPE** | Preserve the [separate roadmap](roadmap-34-60.md) and final acceptance in Phases 55–59. |

## Feedback and open issues

These are internal tracking IDs. No external issues were filed. Record new feedback using the [private template](preview-37C.md#private-feedback--private-rückmeldung). Include the affected build, observed impact, test method and resolution evidence. Treat a safety incident as a stop condition and preserve evidence privately.

| ID | Severity | Observation | Next verification |
|---|---|---|---|
| C01 | Critical | [Public 71619 differs from 70790](build-matrix-37B.md). Neither client has live approval. | Reconcile actual loader, interface, event semantics, restrictions and exact packs without bypassing a refusal. |
| C02 | Critical | No verified persistence or rollback using actual disposable old-save copies | Pass [M1–M2](field-checks-37B.md) on copies. Verify originals, conflict refusal, two independent characters and a single writer. The preview performs no migration. |
| C03 | High | [Mixed-session overhead and spikes](phases/37C.md#performance) remain open in the full development control | Isolate guard, allocation, delivery and dashboard costs. Repeat both TOCs and check real frame impact on approved hardware. |
| C04 | Critical | Actual guide ownership, opt-in and safe return unverified | Complete entry, progression, manual pin, interruption, taint, disable and return cases from the exact future ZIP. |
| C05 | High | Live coverage gaps | Test a fresh and scattered character, Alliance Skyborne after actual arrival in Elwynn and dungeon preparation. Preserve unknown, exclusive and deferred outcomes. No worldwide guarantee. |
| C06 | Critical | Binary notices and distribution review pending | Confirm authorship and terms, notices and independent branding before any distribution. |
| C07 | High, fixed offline | An absent variant marker could otherwise expose the full adapter's host observer or unrelated commands | The preview blocks startup without a valid marker. Both missing and late marker simulations passed. Retain the regression and verify loader behavior before field use. |

## Before any release

1. Keep the candidate and checksums private. Address all applicable blockers. Decide whether the audience is the owner, a named private group or the public. Private sharing needs a documented scope and authorization too.
2. Keep the reviewed diagnostic source separate from work on the shared engine. Preserve this local snapshot and the verified baseline. Source integration is authorized. Use a verified Syntax555 commit on the reviewed release line. Check that the exact source reproduces this archive and record the commit before requesting tag approval. Do not tag the 37B parent as though it contained the 37C recipe.
3. For a future playable alpha, branch from its separately approved snapshot. Backport only scoped fixes, retest and version each replacement. Keep the previous asset and immutable tag intact. Never move an approved tag onto Speed development or enable experimental behavior through the default update channel.
4. Obtain explicit owner sign-off on the exact commit, intended tag, ZIP name and SHA-256, notes, rights, audience and individual GitHub operations. Until then leave the draft local. If changed, review again. Resolve relative documentation links against the approved commit and review the resulting notes before posting.
5. Only when specifically authorized, use the approved tag and draft in the verified repository, attach only the tested ZIP, confirm prerelease and non-latest settings and publish only to the approved audience. A private handoff alone grants no permission to create a tag or GitHub Release.

## After publication

**PENDING.** In the authorized repository inspect the actual Release and resolved tag commit. Check that it is public, out of draft, marked prerelease and excluded from Latest. Verify the notes, asset name, size and digest against the reviewed record. Download the actual attached asset to a fresh directory, verify its bytes with `python3 -B -m tools.preview verify <downloaded-file>` from the approved preview snapshot and repeat the two-manifest archive smoke test before sharing any link. A gameplay release needs its own verifier. Record the observed release URL, asset URL, tag commit, download SHA-256, verification date and result. Withhold links and flag any mismatch immediately. No Discord message is authorized by this checklist.
