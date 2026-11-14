---
name: init-custom
description: Initialize project context by analyzing the repository and generating AGENTS.md (and CLAUDE.md)
---
# /init-custom Skill

When the user invokes `/init-custom`, your goal is to bootstrap the project context and generate persistent instructions for the workspace.

## Execution Steps

1. **Codebase Analysis**:
   - Briefly review key configuration files in the root (e.g., `package.json`, `requirements.txt`, `docker-compose.yml`, etc.) to identify the tech stack, dependencies, and build/run scripts.
   - Review the directory structure to understand the project architecture.

2. **Interactive Interview**:
   - Ask the user a few targeted questions about their preferred workflow, architectural patterns, and any specific coding conventions they want enforced that cannot be inferred from the code alone.
   - Wait for their answers before proceeding.

3. **Generate Instructions**:
   - Synthesize the findings and the user's answers.
   - Create or update the `AGENTS.md` and `CLAUDE.md` files in the repository root.
   - Ensure the content is concise and focused strictly on durable, high-value rules (e.g., "always use pnpm", "place routes in /src/routes") to prevent context bloat.
   - Do NOT include generic advice or rules that are obvious from the code.
