## git_utils.nim
## 
## Git utility functions for executing shell commands and retrieving git information.
## Provides fail-fast error handling for all git operations.

import osproc, strutils

type
  GitError* = object of CatchableError

proc runCmd*(cmd: string): string =
  ## Execute a shell command and return its output.
  ## Raises GitError if the command fails.
  let (output, exitCode) = execCmdEx(cmd)
  if exitCode != 0:
    raise newException(GitError, "Command failed: " & cmd & "\nExit code: " & $exitCode)
  return output.strip()

proc getStagedDiff*(): string =
  ## Run `git diff --staged` and return the diff output.
  ## Raises GitError if not in a git repository or command fails.
  result = runCmd("git diff --staged")

proc getUnstagedDiff*(): string =
  ## Run `git diff` and return the diff output.
  ## Raises GitError if not in a git repository or command fails.
  result = runCmd("git diff")

proc getRecentCommits*(): string =
  ## Run `git log -5 --oneline` and return recent commit history.
  ## Raises GitError if not in a git repository or command fails.
  result = runCmd("git log -5 --oneline")
