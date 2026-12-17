# Plan: Make the typecheck guard Node's type stripping

Source: `FOLLOW-UPS.md` (sections referenced per step). Rests on: none.

Workflow: `/next-step` does the first unchecked step and stops;
`/implement-steps` loops it and commits each step.

Verify after every step: `npm --prefix web test && npm --prefix web run typecheck && bash scripts/deploy.test.sh`
On close, delete: `PLAN.md`, `FOLLOW-UPS.md`

## Decisions (do not reopen)

- The `## Other repositories` hand-off in `FOLLOW-UPS.md` (the "Deploy flow" diagram in the hubbify repo's `docs/project-contract.md`) is done by hand in that repo; it is not a step here.
- The flag goes in `web/tsconfig.json` only. `web/tsconfig.build.json` extends it, so the production build (`npm run build`) gets the same restriction; that is intended, since the same sources run unbuilt under `node --test` and `node --watch`.
- No test file with an enum is added to prove the flag: the compiler's own resolved config is the check, and a deliberately failing fixture would have to be excluded from `npm run typecheck` again.

## Steps

- [ ] **2. Close the plan** — delete the files listed under "On close" and nothing else. Depends on: all. Commit message: `docs: finished plan`.

## Done

<!-- /next-step moves finished steps here with a one-line result note. -->
- [x] **1. Enable `erasableSyntaxOnly` in the web tsconfig** — add `"erasableSyntaxOnly": true` to `compilerOptions` in `web/tsconfig.json`, so `npm run typecheck` (and CI's `test` job, which runs it) rejects syntax that Node 26's type stripping cannot execute (enums, namespaces with runtime code, constructor parameter properties). Why: `npm test` (`node --test "src/**/*.ts"`), `npm run dev` (`node --watch src/server.ts`) and the dev image run `.ts` files directly through type stripping, while `tsc` today accepts that syntax, so the typecheck stays green on code that crashes at runtime. The installed TypeScript (`^7.1.2`) supports the option, and the current sources (`web/src/app.ts`, `web/src/server.ts`, `web/src/app.test.ts`) already compile with it, so no source change is expected; if one turns out to be needed, rewrite the offending construct to erasable syntax rather than dropping the flag. No doc, test or fixture pins the current `compilerOptions` (`git grep -iE 'erasable|tsconfig'` matches only `web/package.json` and `web/tsconfig.build.json`, neither of which changes). Read: `FOLLOW-UPS.md` — the single bullet under the title (about `web/tsconfig.json` compilerOptions). Depends on: none. Touches: `web/tsconfig.json`. Done when: `(cd web && npx tsc --showConfig | grep -q '"erasableSyntaxOnly": true' && npx tsc -p tsconfig.build.json --showConfig | grep -q '"erasableSyntaxOnly": true' && npm run typecheck && npm test)`.
  Result: added `"erasableSyntaxOnly": true` to `web/tsconfig.json` compilerOptions (inherited by `tsconfig.build.json`); no source change needed; checked that `tsc` with this config rejects an `enum` (TS1294).
