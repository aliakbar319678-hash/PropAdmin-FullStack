# PropAdmin Project Rules (Antigravity)

When making any changes, modifications, or deletions in this project (Frontend, Backend, or Database), you MUST strictly follow these rules:

1. **No `setState`**: Do not use `setState` for state management in Flutter.
2. **Use Riverpod**: Always use Riverpod for state management in all scenarios.
3. **Clean Code**: Ensure the code is clean, well-structured, and highly readable.
4. **Reusable Widgets**: Maximize the use of reusable widgets instead of duplicating UI code.
5. **Targeted Rebuilds**: Only rebuild the specific widgets that require updating. Do not rebuild the entire screen or unnecessary widgets.
6. **Permanent Fixes**: Any changes or modifications made to the backend, frontend, or database must be permanently stored and properly implemented so the issue does not reoccur when the app is restarted.
7. **Implementation Plan Required**: Before making any changes, modifications, or deletions, you MUST first provide a simple implementation plan in plain words (without code) for the user to review, as the user is a non-coder.
8. **Full Responsiveness (MediaQuery)**: You MUST always use `MediaQuery` (or similar responsive approaches) to ensure that every widget and screen in the entire app is fully responsive across all device sizes. There should be NO pixel overflow or responsive errors, regardless of which phone the app is installed on.
9. **Production Level**: Create and implement everything at a production level. Any changes or modifications must meet production quality standards.
10. **Automatic Hot Restart/Reload**: Whenever any code changes are made to the app, you MUST automatically and immediately trigger a hot reload or hot restart so the updated app is launched and visible to the user without them having to ask.
