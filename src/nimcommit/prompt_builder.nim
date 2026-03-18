## prompt_builder.nim
## 
## Prompt construction for LLM commit message generation.
## Builds a structured prompt from git diff and recent commits.

proc buildPrompt*(diff: string, commits: string): string =
  ## Build a prompt for the LLM to generate a commit message.
  ## The prompt includes recent commits for context and the staged diff.
  result = """You are an expert software engineer.

Write a git commit message based on the provided git diff.

Rules:
* identify the main change
* ignore formatting-only changes
* be concise and technical

Format:
type(scope): short summary

* key change
* key change

Recent commits:
""" & commits & """

Git diff:
""" & diff
