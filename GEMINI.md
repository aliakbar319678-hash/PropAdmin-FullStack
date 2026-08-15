# PropAdmin Project Rules (Antigravity)

When making any changes, modifications, or deletions in this project (Frontend, Backend, or Database), you MUST strictly follow these rules:

1. **No `setState`**: Do not use `setState` for state management in Flutter.
2. **Use Riverpod**: Always use Riverpod for state management in all scenarios.
3. **Clean Code**: Ensure the code is clean, well-structured, and highly readable.
4. **Reusable Widgets**: Maximize the use of reusable widgets instead of duplicating UI code.
5. **Targeted Rebuilds**: Only rebuild the specific widgets that require updating. Do not rebuild the entire screen or unnecessary widgets.
6. **Permanent Fixes**: Any changes or modifications made to the backend, frontend, or database must be permanently stored and properly implemented so the issue does not reoccur when the app is restarted.
7. **Implementation Plan Required**: Before making any changes, modifications, or deletions, you MUST first provide a simple implementation plan in plain words (without code) for the user to review, as the user is a non-coder.
