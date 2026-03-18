## ai_client.nim
## 
## AI client using llama_leap_simple to communicate with Ollama.
## Handles LLM generation via local Ollama API.

import ./llama_leap_simple, strutils

type
  AIError* = object of CatchableError

proc generateCommitMessage*(prompt: string, model: string): string =
  ## Send the prompt to Ollama and return the generated commit message.
  ## Raises AIError if the API call fails.
  let api = newOllamaAPI()
  let resp = api.generate(model, prompt)
  result = resp.strip()
  if result.len == 0:
    raise newException(AIError, "Generated commit message is empty")
