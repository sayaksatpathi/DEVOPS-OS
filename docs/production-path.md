# Production Path — alpha6 → public 1.0

The ordered path from the current signed, engineering-ready build (`v0.1.0-alpha6`,
Beta-engineering-ready) to a public production `v1.0.0`. Each step is marked **[you]**
(owner: hardware, legal, people, money, human judgement) or **[me]** (automatable:
code, CI, docs).

The honest summary up front: **the code is ready; the release is not.** What remains is
~80% non-code — real hardware, a lawyer, co-maintainers, and funded hosting. "PC control"
or more automation cannot close these; they are the irreducible human gate.
See [release-readiness.md](release-readiness.md) and [PRODUCTION-TODO.md](PRODUCTION-TODO.md).

## Phase 0 — Name & trademark (blocks everything public)
1. **[you]** Trademark search for the product name in your jurisdiction ("DevOS"/"DevOps"
   are likely conflicted — pick a distinctive mark if unclear).
2. **[me]** Rename every reference in the repo once the name is chosen.

## Phase 1 — Real-hardware validation (the real gate)
3. **[you]** Flash the alpha6 installer ISO to USB.
4. **[you]** Install on **≥2 physical machines** (spare disks — it wipes the disk).
5. **[you]** On each, run `bash tests/hardware/collect.sh` and manually verify Wi-Fi,
   suspend/resume, GPU, battery, audio, USB, external display. Record pass/fail.
6. **[me]** Fix reported driver/config issues; commit the matrix to
   `docs/hardware-compatibility.md`.

## Phase 2 — Legal clearance (runs parallel to Phase 1)
7. **[you + lawyer]** Finalize license sign-off using
   [license-review-template.md](license-review-template.md) + the SBOM; confirm
   Ubuntu-remix / Canonical IP-policy compliance.
8. **[you + lawyer]** File the trademark (or confirm the name is free).

## Phase 3 — People & governance
9. **[you]** Recruit **≥2 co-maintainers** (bus factor must be >1 before promising support).
10. **[me/you]** Apply branch protection (command in [branch-protection.md](branch-protection.md));
    needs your repo-admin authorization.

## Phase 4 — Distribution infrastructure (costs money)
11. **[you]** Generate the archive GPG key per [key-custody-runbook.md](key-custody-runbook.md);
    store the private key in an HSM or CI secret `DEVOS_REPO_GPG_KEY`.
12. **[you]** Stand up hosting: a mirror/CDN for images and the apt repo
    (`packaging/apt-repo/build-apt-repo.sh` builds the signed tree; you host `dists/` + `pool/`).
13. **[me]** Wire `publish-apt-repo.yml` to the secret + host; **[you]** publish the public key
    and the `deb [signed-by=…]` install line.

## Phase 5 — Human QA sign-off
14. **[you + tester]** Run the [accessibility.md](accessibility.md) checklist on real hardware
    (screen reader, keyboard-only, audio, printing).
15. **[you]** Confirm installer UX (guided partitioning + first-boot credential flow).

## Phase 6 — Cut the production release
16. **[me]** Final `/engineering:deploy-checklist` + `/audit-suite:audit-as-prod-readiness`.
17. **[you]** Record the **Stable sign-off** in [release-readiness.md](release-readiness.md)
    (date + evidence links) — the human accountability step.
18. **[me]** Tag `v1.0.0` → pipeline builds the signed release; **[you]** announce + publish.

## Critical path
Phases 1 and 2 are the blockers and run in parallel — hardware testing (weeks) and legal
(lawyer lead time). Start both now; everything else is fast once they clear.

## Minimum for an honest "production" claim
≥2 machines tested · license signed · trademark cleared · ≥2 maintainers · signed hosted
repo · Stable sign-off recorded. Skip any one and it is still Beta — calling it production
would misrepresent it to users.
