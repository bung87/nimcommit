## llama_leap_simple.nim
## 
## 简化版的 Ollama API 客户端，不依赖 Option 类型
## 基于 https://github.com/monofuel/llama_leap

import std/[strutils, json, strformat, httpclient]

## ollama API Interface for nim.
## https://github.com/jmorganca/ollama/blob/main/docs/api.md

type
  OllamaAPI* = ref object
    httpClient: HttpClient
    baseUrl: string
    timeout: int

  ModelParameters* = object
    mirostat*: int
    mirostat_eta*: float32
    mirostat_tau*: float32
    num_ctx*: int
    num_gqa*: int
    num_gpu*: int
    num_thread*: int
    repeat_last_n*: int
    repeat_penalty*: float32
    temperature*: float32
    seed*: int
    stop*: string
    tfs_z*: float32
    num_predict*: int
    top_k*: int
    top_p*: float32

  GenerateReq* = object
    model*: string
    prompt*: string
    images*: seq[string]
    format*: string
    options*: ModelParameters
    system*: string
    `template`*: string
    context*: seq[int]
    stream*: bool
    raw*: bool

  GenerateResp* = ref object
    model*: string
    created_at*: string
    response*: string
    done*: bool
    context*: seq[int]
    total_duration*: int
    load_duration*: int
    prompt_eval_count*: int
    prompt_eval_duration*: int
    eval_count*: int
    eval_duration*: int

  ChatMessage* = object
    role*: string
    content*: string
    images*: seq[string]

  ChatReq* = object
    model*: string
    messages*: seq[ChatMessage]
    format*: string
    options*: ModelParameters
    `template`*: string
    stream*: bool

  ChatResp* = ref object
    model*: string
    created_at*: string
    message*: ChatMessage
    done*: bool
    total_duration*: int
    load_duration*: int
    prompt_eval_count*: int
    prompt_eval_duration*: int
    eval_count*: int
    eval_duration*: int

  EmbeddingReq* = object
    model*: string
    prompt*: string
    options*: ModelParameters

  EmbeddingResp* = ref object
    embedding*: seq[float64]

  OllamaModel* = ref object
    name*: string
    modified_at*: string
    size*: int
    digest*: string

  ListResp* = ref object
    models*: seq[OllamaModel]

  OllamaError* = object of CatchableError

proc newOllamaAPI*(
    baseUrl: string = "http://localhost:11434/api",
    timeout: int = 60000
): OllamaAPI =
  ## Initialize a new Ollama API client
  result = OllamaAPI()
  result.httpClient = newHttpClient(timeout = timeout)
  result.baseUrl = baseUrl
  result.timeout = timeout

proc close*(api: OllamaAPI) =
  api.httpClient.close()

proc toJson(params: ModelParameters): JsonNode =
  ## Convert ModelParameters to JsonNode, skipping default values
  result = newJObject()
  if params.mirostat != 0: result["mirostat"] = %params.mirostat
  if params.mirostat_eta != 0: result["mirostat_eta"] = %params.mirostat_eta
  if params.mirostat_tau != 0: result["mirostat_tau"] = %params.mirostat_tau
  if params.num_ctx != 0: result["num_ctx"] = %params.num_ctx
  if params.num_gqa != 0: result["num_gqa"] = %params.num_gqa
  if params.num_gpu != 0: result["num_gpu"] = %params.num_gpu
  if params.num_thread != 0: result["num_thread"] = %params.num_thread
  if params.repeat_last_n != 0: result["repeat_last_n"] = %params.repeat_last_n
  if params.repeat_penalty != 0: result["repeat_penalty"] = %params.repeat_penalty
  if params.temperature != 0: result["temperature"] = %params.temperature
  if params.seed != 0: result["seed"] = %params.seed
  if params.stop != "": result["stop"] = %params.stop
  if params.tfs_z != 0: result["tfs_z"] = %params.tfs_z
  if params.num_predict != 0: result["num_predict"] = %params.num_predict
  if params.top_k != 0: result["top_k"] = %params.top_k
  if params.top_p != 0: result["top_p"] = %params.top_p

proc toJson(req: GenerateReq): JsonNode =
  ## Convert GenerateReq to JsonNode
  result = newJObject()
  result["model"] = %req.model
  result["prompt"] = %req.prompt
  result["stream"] = %req.stream
  if req.images.len > 0: result["images"] = %req.images
  if req.format != "": result["format"] = %req.format
  if req.options != default(ModelParameters): result["options"] = toJson(req.options)
  if req.system != "": result["system"] = %req.system
  if req.template != "": result["template"] = %req.template
  if req.context.len > 0: result["context"] = %req.context
  if req.raw: result["raw"] = %req.raw

proc toJson(msg: ChatMessage): JsonNode =
  result = newJObject()
  result["role"] = %msg.role
  result["content"] = %msg.content
  if msg.images.len > 0: result["images"] = %msg.images

proc toJson(req: ChatReq): JsonNode =
  result = newJObject()
  result["model"] = %req.model
  result["messages"] = newJArray()
  for msg in req.messages:
    result["messages"].add(toJson(msg))
  result["stream"] = %req.stream
  if req.format != "": result["format"] = %req.format
  if req.options != default(ModelParameters): result["options"] = toJson(req.options)
  if req.template != "": result["template"] = %req.template

proc toJson(req: EmbeddingReq): JsonNode =
  result = newJObject()
  result["model"] = %req.model
  result["prompt"] = %req.prompt
  if req.options != default(ModelParameters): result["options"] = toJson(req.options)

proc parseGenerateResp(json: JsonNode): GenerateResp =
  result = GenerateResp()
  result.model = json["model"].getStr
  result.created_at = json["created_at"].getStr
  result.response = json["response"].getStr
  result.done = json["done"].getBool
  if json.hasKey("context"):
    for item in json["context"]:
      result.context.add(item.getInt)
  if json.hasKey("total_duration"):
    result.total_duration = json["total_duration"].getInt
  if json.hasKey("load_duration"):
    result.load_duration = json["load_duration"].getInt
  if json.hasKey("prompt_eval_count"):
    result.prompt_eval_count = json["prompt_eval_count"].getInt
  if json.hasKey("prompt_eval_duration"):
    result.prompt_eval_duration = json["prompt_eval_duration"].getInt
  if json.hasKey("eval_count"):
    result.eval_count = json["eval_count"].getInt
  if json.hasKey("eval_duration"):
    result.eval_duration = json["eval_duration"].getInt

proc parseChatMessage(json: JsonNode): ChatMessage =
  result.role = json["role"].getStr
  result.content = json["content"].getStr
  if json.hasKey("images"):
    for img in json["images"]:
      result.images.add(img.getStr)

proc parseChatResp(json: JsonNode): ChatResp =
  result = ChatResp()
  result.model = json["model"].getStr
  result.created_at = json["created_at"].getStr
  result.message = parseChatMessage(json["message"])
  result.done = json["done"].getBool
  if json.hasKey("total_duration"):
    result.total_duration = json["total_duration"].getInt
  if json.hasKey("load_duration"):
    result.load_duration = json["load_duration"].getInt
  if json.hasKey("prompt_eval_count"):
    result.prompt_eval_count = json["prompt_eval_count"].getInt
  if json.hasKey("prompt_eval_duration"):
    result.prompt_eval_duration = json["prompt_eval_duration"].getInt
  if json.hasKey("eval_count"):
    result.eval_count = json["eval_count"].getInt
  if json.hasKey("eval_duration"):
    result.eval_duration = json["eval_duration"].getInt

proc parseEmbeddingResp(json: JsonNode): EmbeddingResp =
  result = EmbeddingResp()
  for item in json["embedding"]:
    result.embedding.add(item.getFloat)

proc parseOllamaModel(json: JsonNode): OllamaModel =
  result = OllamaModel()
  result.name = json["name"].getStr
  result.modified_at = json["modified_at"].getStr
  result.size = json["size"].getInt
  result.digest = json["digest"].getStr

proc parseListResp(json: JsonNode): ListResp =
  result = ListResp()
  for model in json["models"]:
    result.models.add(parseOllamaModel(model))

proc generate*(api: OllamaAPI, req: GenerateReq): GenerateResp =
  ## typed interface for /api/generate
  let url = api.baseUrl & "/generate"
  var request = req
  request.stream = false
  
  let body = toJson(request)
  let resp = api.httpClient.request(url, httpMethod = HttpPost, body = $body)
  
  if resp.code != Http200:
    raise newException(OllamaError, &"ollama generate failed: {resp.code} {resp.body}")
  
  let json = parseJson(resp.body)
  result = parseGenerateResp(json)

proc generate*(api: OllamaAPI, model: string, prompt: string): string =
  ## simple interface for /api/generate
  let req = GenerateReq(model: model, prompt: prompt)
  let resp = api.generate(req)
  result = resp.response

proc chat*(api: OllamaAPI, req: ChatReq): ChatResp =
  ## typed interface for /api/chat
  let url = api.baseUrl & "/chat"
  var request = req
  request.stream = false
  
  let body = toJson(request)
  let resp = api.httpClient.request(url, httpMethod = HttpPost, body = $body)
  
  if resp.code != Http200:
    raise newException(OllamaError, &"ollama chat failed: {resp.code} {resp.body}")
  
  let json = parseJson(resp.body)
  result = parseChatResp(json)

proc chat*(api: OllamaAPI, model: string, messages: seq[ChatMessage]): string =
  ## simple interface for /api/chat
  let req = ChatReq(model: model, messages: messages)
  let resp = api.chat(req)
  result = resp.message.content

proc generateEmbeddings*(
  api: OllamaAPI,
  model: string,
  prompt: string,
  options: ModelParameters = default(ModelParameters)
): EmbeddingResp =
  ## Get the embeddings for a prompt
  let url = api.baseUrl & "/embeddings"
  let req = EmbeddingReq(
    model: model,
    prompt: prompt,
    options: options
  )
  
  let body = toJson(req)
  let resp = api.httpClient.request(url, httpMethod = HttpPost, body = $body)
  
  if resp.code != Http200:
    raise newException(OllamaError, &"ollama embedding failed: {resp.code} {resp.body}")
  
  let json = parseJson(resp.body)
  result = parseEmbeddingResp(json)

proc listModels*(api: OllamaAPI): ListResp =
  ## List all the models available
  let url = api.baseUrl & "/tags"
  let resp = api.httpClient.request(url, httpMethod = HttpGet)
  
  if resp.code != Http200:
    raise newException(OllamaError, &"ollama list tags failed: {resp.code} {resp.body}")
  
  let json = parseJson(resp.body)
  result = parseListResp(json)

proc pullModel*(api: OllamaAPI, name: string) =
  ## Ask the ollama server to pull a model
  let url = api.baseUrl & "/pull"
  let body = %*{"name": name, "stream": false}
  
  let resp = api.httpClient.request(url, httpMethod = HttpPost, body = $body)
  
  if resp.code != Http200:
    raise newException(OllamaError, &"ollama pull failed: {resp.code} {resp.body}")
  
  let json = parseJson(resp.body)
  let status = json["status"].getStr
  if status != "success":
    raise newException(OllamaError, &"ollama pull bad status: {resp.body}")
