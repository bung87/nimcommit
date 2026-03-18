# nimcommit

[![CI](https://github.com/bung87/nimcommit/actions/workflows/ci.yml/badge.svg)](https://github.com/bung87/nimcommit/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Nim](https://img.shields.io/badge/Nim-2.2+-yellow.svg)](https://nim-lang.org)

A lightweight CLI tool that generates git commit messages using a local LLM through Ollama.

## Features

- 🤖 AI-powered commit message generation using local LLMs
- 📝 Follows [Conventional Commits](https://www.conventionalcommits.org/) format
- 🎯 Supports multiple models (default: qwen2.5-coder:3b)
- 🔄 Dry-run mode to preview before committing
- 📦 No external API keys required - runs entirely locally

## Prerequisites

- [Nim](https://nim-lang.org/) >= 2.2.0
- [Ollama](https://ollama.com/) with a code model installed (e.g., qwen2.5-coder:3b)

## Installation

```bash
# Clone the repository
git clone https://github.com/bung87/nimcommit.git
cd nimcommit
```
# Build the project
nimble build

# Optional: Install to your PATH
nimble install
```

## Setup

1. Install Ollama from https://ollama.com

2. Pull a code model:
```bash
ollama pull qwen2.5-coder:3b
```

3. Ensure Ollama is running:
```bash
ollama serve
```

## Usage

### Basic Usage

Generate and automatically commit with AI-generated message:
```bash
nimcommit
```

### Dry Run Mode

Preview the commit message without actually committing:
```bash
nimcommit --dry-run
```

### Use Staged Changes

By default, nimcommit stages all changes automatically. To use only already-staged changes:
```bash
nimcommit --staged
```

### Specify a Different Model

```bash
nimcommit --model=deepseek-coder:6.7b
nimcommit --model=llama3.1 --dry-run
```

### Combined Options

```bash
# Preview with specific model
nimcommit --model=qwen2.5-coder:3b --dry-run

# Commit staged changes with specific model
nimcommit --staged --model=deepseek-coder:6.7b
```

## CLI Options

| Option | Description | Default |
|--------|-------------|---------|
| `--dry-run` | Preview commit message without committing | false |
| `--staged` | Use only staged changes (don't auto-stage) | false |
| `--model` | Model name to use for generation | qwen2.5-coder:3b |

## How It Works

1. **Get Diff**: Retrieves git diff (staged or unstaged based on flags)
2. **Build Prompt**: Constructs a prompt with the diff and recent commit history
3. **Generate Message**: Sends to local Ollama LLM for commit message generation
4. **Commit**: Automatically runs `git commit` with the generated message (unless `--dry-run`)

## Example Output

```bash
$ nimcommit --dry-run
feat(cli): add dry-run and staged flags

$ git add -A && nimcommit
Committed successfully.
```

## Project Structure

```
src/
├── nimcommit.nim          # Main entry point
└── nimcommit/
    ├── ai_client.nim      # Ollama API client
    ├── git_utils.nim      # Git command utilities
    ├── llama_leap_simple.nim  # Simplified Ollama API wrapper
    └── prompt_builder.nim # Prompt construction
```

## License

MIT

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
