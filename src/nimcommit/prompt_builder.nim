## prompt_builder.nim
##
## Prompt construction for LLM commit message generation.
## Builds a structured prompt from git diff and recent commits.

proc buildPrompt*(diff: string, commits: string): string =
  ## Build a prompt for the LLM to generate a commit message.
  ## The prompt includes recent commits for context and the staged diff.
  result = """You are an expert software engineer writing a git commit message.

Analyze the git diff and write a concise, professional commit message.

Rules:
- Use conventional commits format: type(scope): description
- Types: feat, fix, docs, style, refactor, test, chore
- Keep the summary line under 72 characters
- Be specific but concise
- Focus on WHAT changed and WHY, not HOW
- Use imperative mood ("Add" not "Added")
- Optional: add bullet points for multiple significant changes
- Do NOT include markdown code blocks
- Do NOT include implementation details or code snippets

Examples:
feat(cli): add dry-run and staged flags

fix(parser): handle empty input gracefully

docs(readme): update installation instructions

Bad examples (don't do this):
- ```type: feat```
- Added some code to handle things
- function foo() { ... }

Recent commits (for style reference):
""" & commits & """

Git diff to analyze:
""" & diff & """

Write only the commit message, nothing else:"""
