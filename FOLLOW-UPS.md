# Follow-ups from Audit fixes (deploy guards, native TypeScript, hardened prod image, contract alignment)

Issues noticed while implementing and reviewing the plan; none were in
scope. Review, delete what does not matter, then `/plan-steps FOLLOW-UPS.md`.

- `web/tsconfig.json` compilerOptions — no `erasableSyntaxOnly: true`, while `npm test`, `npm run dev` and the dev image now run `.ts` through Node 26's type stripping, which cannot execute enums, namespaces or parameter properties — `npm run typecheck` stays green on such code while `node --test`/`node --watch` crash on it, so the typecheck added in the same step does not guard the runtime it was meant for (step 2)

## Other repositories

- Hand-off to the hubbify repo (done by hand, not a step): the "Deploy flow" diagram in `docs/project-contract.md` still shows `compose up -d --build` and has no `.env` check; after step 1 it should show the missing-`.env` abort and `up -d --build --wait`.
