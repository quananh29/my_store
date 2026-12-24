# Agent Working Agreement — MyStore

## Trigger

When the user sends **`tiếp tục plan`**, continue the daily delivery workflow automatically.

## Daily workflow

1. Inspect GitHub Issues / milestones and pick the next open issue in day order
   (`[Day N] ...` in `quananh29/my_store`).
2. Switch to `main`, pull the latest changes from `origin/main`.
3. Create a new branch using `snake_case` (e.g. `shopping_cart`).
4. Implement the issue scope with tests and Vietnamese user-facing copy.
5. Split the work into **4–6 logical commits** with English Conventional Commit messages.
6. Verify:
   - `mix format --check-formatted`
   - `mix compile --warnings-as-errors`
   - `mix test`
   - `mix assets.build` when CSS/JS changed
7. Push the branch, open a PR, merge it into `main` (merge commit), then pull `main` and
   delete the merged branch.
8. Report the feature summary, PR number, commits and test results to the user.

## Notes

- GitHub CLI (`gh`) in this repo is scoped to account `quananh29` via a shell wrapper.
- Git MCP is configured project-locally in `opencode.json` (`mcp-server-git`).
- Product docs and roadmap live in `README.md` and `ROADMAP.md`.
