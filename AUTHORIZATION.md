# Authorization / Rules of Engagement

This toolkit is for **authorized security testing only**. Before using it against
any application or device, ensure you have explicit written permission to test
the target, and that your activity stays within the agreed scope.

Keep a signed copy of your Rules of Engagement with the engagement records. At a
minimum it should capture:

- **Authorizing party** and signatory (someone with authority over the target).
- **Targets in scope:** app package name(s), versions, devices, accounts.
- **Out of scope:** anything explicitly excluded (production data, backends,
  third parties, DoS, etc.).
- **Testing window** and any time-of-day constraints.
- **Data handling:** use test/seeded accounts only; do not capture real customer
  PII; store evidence securely; delete on engagement close.
- **Points of contact** for the client and the testing team.

This tool intentionally only writes screenshots to a local, tester-controlled
output directory and never transmits captured data anywhere. Do not modify it to
do otherwise outside an authorized engagement.
