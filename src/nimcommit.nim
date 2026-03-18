## nimcommit.nim
##
## Main entry point for nimcommit CLI tool.
## Generates git commit messages using a local LLM through Ollama.
##
## Flow:
## 1. Parse CLI arguments
## 2. Get diff (staged or unstaged)
## 3. Validate diff is not empty
## 4. Get recent commits
## 5. Build prompt
## 6. Call AI client
## 7. If --dry-run, print commit message; otherwise stage and commit

import osproc, parseopt, nimcommit/git_utils, nimcommit/prompt_builder, nimcommit/ai_client

type
  Config = object
    dryRun: bool  ## If true, only print commit message without committing
    staged: bool  ## If true, use staged changes; otherwise stage all and commit
    model: string ## Model name to use for generation

proc parseCLI(): Config =
  ## Parse command line arguments.
  ## Supported flags:
  ##   --dry-run   Only print commit message without executing git commit
  ##   --staged    Use only staged changes (don't stage new files)
  ##   --model     Model name to use (default: qwen2.5-coder:3b)
  var opt = initOptParser()
  result = Config(dryRun: false, staged: false, model: "qwen2.5-coder:3b")

  while true:
    opt.next()
    case opt.kind
    of cmdEnd: break
    of cmdShortOption, cmdLongOption:
      if opt.key == "dry-run":
        result.dryRun = true
      elif opt.key == "staged":
        result.staged = true
      elif opt.key == "model":
        result.model = opt.val
    of cmdArgument:
      # Ignore positional arguments
      discard

proc main() =
  # 1. Parse CLI arguments
  let config = parseCLI()

  # 2. Get diff based on mode
  #    --staged: use already staged changes
  #    default: stage all changes first, then use staged diff
  let diff = try:
    if config.staged:
      getStagedDiff()
    else:
      # Stage all changes first, then get the staged diff
      # This ensures the diff matches what will be committed
      let (addOutput, addExitCode) = execCmdEx("git add -A")
      if addExitCode != 0:
        stderr.writeLine("Error: git add failed:\n" & addOutput)
        quit(1)
      getStagedDiff()
  except GitError as e:
    stderr.writeLine("Error: " & e.msg)
    quit(1)

  # 3. Validate diff is not empty
  if diff.len == 0:
    let changeType = if config.staged: "staged" else: "staged (after git add -A)"
    stderr.writeLine("Error: No " & changeType & " changes.")
    quit(1)

  # 4. Get recent commits
  let commits = try:
    getRecentCommits()
  except GitError as e:
    stderr.writeLine("Warning: Could not get recent commits: " & e.msg)
    ""

  # 5. Build prompt
  let prompt = buildPrompt(diff, commits)

  # 6. Call AI client
  let message = try:
    generateCommitMessage(prompt, config.model)
  except AIError as e:
    stderr.writeLine("Error: " & e.msg)
    quit(1)

  # 7. If --dry-run, only print commit message
  if config.dryRun:
    echo message
  else:
    # 8. Commit (changes already staged in step 2)
    let (output, exitCode) = execCmdEx("git commit -m " & quoteShell(message))
    if exitCode != 0:
      stderr.writeLine("Error: git commit failed:\n" & output)
      quit(1)
    echo "Committed successfully."

when isMainModule:
  main()
