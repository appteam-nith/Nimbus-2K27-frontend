# Standing instructions for coding agents

Read `docs/BUILD_GUIDE.md` first, then work through `docs/06_TASKS.md` in order.

1. **Flutter app only.** The backend has its own repository. Screens read data through `lib/data/repositories/`, and must
   work both with the API and with the demo data.
2. **Match Figma exactly** (file key `KsmQBVrtsRocn7JnLFsaLg`). Colours, Courier Prime type, spacing, animations,
   loading, empty and offline states. Figma beats these docs for any visual detail.
3. **Small commits.** One logical change per commit. Conventional-commit messages. See `docs/07_GIT_RULES.md`.
4. **Author identity (strict).** Every commit is authored AND committed by
   `Ankur Gupta <ankurgupta.official17@gmail.com>`.
   Never add `Co-authored-by`, `Signed-off-by`, "Generated with ...", tool names, or AI mentions to commits,
   code comments, README or PR text. You are not an author or committer of anything.
5. Never change the Nimbus logo artwork. Use it as provided, scale it proportionally, and recolour only its fill.
6. No emoji, no placeholder lorem ipsum, no invented statistics, no onboarding carousel, no Inter/Poppins/DM Sans/
   Space Grotesk/Space Mono/Onest. Typeface is Courier Prime only.
7. Tick the checkbox in `docs/06_TASKS.md` in the same commit that completes the task.
8. `flutter analyze` must be clean and `flutter test` green before every push.
