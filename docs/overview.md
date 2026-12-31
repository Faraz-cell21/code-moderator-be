# Code Moderator

Code Moderator is a local app for developers working on older or unfamiliar projects. Its goal is to help you understand how the code works, spot problems and review changes before you apply them.

Imagine you need to change a login rule. You could ask “Where does this project check passwords?” The app would point to the relevant files and lines, show which parts of the app use that code and help you review a proposed change.

## What works today

The browser shows the basic workspace. The backend can check that the API, database, queue and background worker are running. The two parts are still separate. Import, analysis and change review are planned.

## How we’ll build it

1. **Set up projects.** Connect the browser to the API so you can sign in and create a project.
2. **Import code.** Upload a ZIP file. Save a fixed copy so every result refers to the same version.
3. **Map the code.** Find functions, classes and imports. Show how files depend on each other.
4. **Answer questions and flag problems.** Search by exact words and meaning. Link answers and findings to specific lines so you can check them.
5. **Review changes.** Ask you to approve a plan, make changes in an isolated copy and run checks. Show the changed lines and test results before you decide whether to download the patch.

## What matters most

Your code stays local by default. External AI services require your permission. The app should say when it lacks evidence, and you stay in control of what goes into your project.

## Tech stack

| Tools | What they do |
| --- | --- |
| React, TypeScript, Vite and Bun | Build and run the browser workspace |
| Python and FastAPI | Handle requests from the browser |
| Celery and Redis | Run longer tasks in the background |
| PostgreSQL and pgvector | Store project data and support search by meaning |
| Docker Compose | Run the backend services together locally |
| Tree-sitter and local embedding models (planned) | Read code structure and find code related to a question |

See the [backend roadmap](README.md) and [frontend roadmap](https://github.com/Faraz-cell21/code-moderator-fe/blob/main/docs/README.md) for the full plan.
