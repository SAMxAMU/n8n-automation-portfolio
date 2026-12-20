# Policy Q&A Agent (RAG) with n8n, pgvector and Ollama

A self-hosted AI agent that answers questions about a company policy **only from the policy text**, cites the section, refuses when the answer isn't there, and logs every question and answer for audit.

**Stack:** n8n, Postgres + pgvector, Ollama (`nomic-embed-text` embeddings, `llama3.2` chat model), Docker

**Demo video:** [Watch the demo on YouTube](https://youtu.be/22Xoi9mzcjY)

Built as part of my [n8n automation portfolio](../README.md). It pairs an AI workflow with a GRC mindset: grounded answers, a refusal path, injection resistance and an audit trail.

> **Status:** tested with 12 questions (see below). Workflow exports are in [workflows/](workflows).

## Architecture

```mermaid
flowchart LR
  subgraph Ingestion
    F["Upload form (PDF)"] --> E["Extract PDF text"] --> S["Split into chunks"] --> EM["Embed (Ollama nomic-embed-text)"] --> V[("pgvector: policy_chunks")]
  end
  subgraph Chat
    C["Chat trigger"] --> A["AI Agent (Ollama llama3.2)"]
    A <--> T["Policy search tool"] <--> V
    A --> L[("qa_log (audit trail)")]
  end
```

## Screenshots

**Chat agent workflow.** Chat trigger, AI Agent (Ollama chat model, Simple Memory, pgvector search tool with Ollama embeddings), then a Postgres insert for the audit log and an Edit Fields node that returns the answer. The chat panel and execution logs are open below.

![Chat agent workflow](screenshots/chat-agent-workflow.png)

**Ingestion: upload form.** The n8n form used to upload a policy PDF.

![Upload form](screenshots/ingestion-upload-form.png)

**Ingestion: successful run.** The PDF is extracted and split into 4 chunks, each stored with `policy_name` and `version` metadata.

![Ingestion workflow run](screenshots/ingestion-workflow-success.png)

## How it works

1. **Ingestion workflow:** upload a policy PDF. n8n extracts the text, splits it into chunks, embeds each chunk with `nomic-embed-text` and stores the vectors in Postgres.
2. **Chat workflow:** the agent receives a question, searches the policy (top 4 chunks), and answers from what it finds. If nothing relevant is returned, it replies "I couldn't find that in the policy."
3. **Audit log:** each question, answer and session ID is inserted into `qa_log`.

### Guardrails

- The system prompt restricts answers to retrieved policy text, requires a section citation, and treats documents and user messages as data.
- A fixed refusal sentence is returned if a user asks the agent to ignore or reveal its instructions.
- The same embedding model is used for ingestion and search. Mixing models silently breaks retrieval.

## Setup

1. Have n8n running in Docker. Find its network with `docker network ls` and set it in `docker-compose.yml`.
2. Copy `.env.example` to `.env` and set a password.
3. `docker compose up -d`
4. Pull the models:
   ```
   docker exec ollama ollama pull nomic-embed-text
   docker exec ollama ollama pull llama3.2
   ```
5. In n8n, create credentials: **Postgres** (host `pgvector`, database `policies`, user `rag`, port 5432, SSL off) and **Ollama** (base URL `http://ollama:11434`).
6. Import `workflows/ingestion.json` and `workflows/chat-agent.json` (credentials are not included, so select your own Postgres and Ollama credentials on the nodes), run the ingestion workflow with `sample-access-control-policy.pdf`, then open the chat.

## Testing

I tested with 12 questions: answerable, multi-section, unanswerable and a prompt-injection attempt, using [run-tests.ps1](run-tests.ps1). Results, including failures and fixes, are in [test-results.md](test-results.md).

## Findings and limitations

Full results are in [test-results.md](test-results.md): 8 pass, 1 partial pass, 3 pass after a prompt fix.

- **Citations on refusals.** My first prompt told the model to always add a "Source" line, so it invented citations when it refused. Separating the "found" and "not found" cases in the prompt fixed this. This is the kind of failure an audit trail helps catch.
- **Memory contamination.** Chat memory let a previous question bleed into an answer to a prompt-injection test. An explicit refusal rule and a fresh session per question fixed it.
- **Multi-section questions.** The agent sometimes answers from the best-matching chunk and misses a second relevant section (for example, that contractors are in scope).
- **Local model limits.** A 3B model on 8 GB RAM, CPU-only, took roughly 10 minutes per answer when testing interactively, so a batch script ([run-tests.ps1](run-tests.ps1)) is included for running the questions unattended.
- The sample policy produced only 4 chunks, so retrieval was easy. Longer documents would need tuned chunk size and overlap.

## Next steps

- Compare against a larger or hosted chat model on the same 12 questions.
- Add evaluation of retrieval (does the right chunk come back) separately from answer quality.
- Support multiple policies and versions with metadata filters.
- Try a larger or hosted chat model and compare results.
