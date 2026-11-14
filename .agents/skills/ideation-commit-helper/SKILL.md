---
name: ideation-commit-helper
description: Converts raw AI brainstorming sessions into a structured, copyable git commit message.
---

## Instructions
Upon receiving an ideation conversation or context, parse the entire chat and generate a complete commit message payload formatted according to the Strict Directives and Structure below.

## Strict Directives
1. **EXECUTION LIMITS:** You have full independence to use Git commands to gather context (e.g., `git status`, `git log`, `git diff`), but you MUST NEVER execute `git add`, `git commit`, or `git push`. 
2. **OUTPUT FORMAT:** Output ONLY a single copyable Markdown code block containing the full message. The very first line (the title) MUST be plain text starting with `ideation: ` followed by a descriptive summary with no word limit. The entire commit body below the title MUST be formatted as valid Markdown.
3. **COMPREHENSIVE CHRONOLOGY:** Do not miss any point from the conversation, whether from the user or the AI agent. Cover absolutely everything serially, starting from the top to the end, keeping the sections open-ended based on the natural flow of the chat.

## Structure 
Generate the output using this exact template:

```text
ideation: <descriptive-summary-without-word-limit>

<Generate the complete Markdown body here, detailing all context, conversations, technical decisions, and suggestions sequentially from top to bottom without omitting a single point.>
```