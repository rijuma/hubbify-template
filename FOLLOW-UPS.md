# Follow-ups from Make the typecheck guard Node's type stripping

Issues noticed while implementing and reviewing the plan; none were in
scope. Review, delete what does not matter, then `/plan-steps FOLLOW-UPS.md`.

## Other repositories

- Hand-off to the hubbify repo (done by hand, not a step): the "Deploy flow" diagram in `docs/project-contract.md` still shows `compose up -d --build` and has no `.env` check; after step 1 it should show the missing-`.env` abort and `up -d --build --wait`.
