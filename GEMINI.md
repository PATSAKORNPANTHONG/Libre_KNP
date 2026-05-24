# LibreChat Project Overview

This file serves as a foundational guide for the project's architecture, configuration, and workflows.

## Technical Stack
- **Backend:** Node.js (Express)
- **Frontend:** React (Vite/TypeScript)
- **Database:** MongoDB
- **Search Engine:** Meilisearch
- **RAG:** rag_api (Python/FastAPI) + vectordb (pgvector)
- **Infrastructure:** Docker Compose

## Instant Setup Workflow
The project features an automated "Instant Setup" process via the `start.bat` script, designed to make the environment ready for use with minimal manual configuration.

### Automated Provisioning
When `start.bat` is executed, it automatically performs the following checks:
- **.env:** If missing, it copies `.env.example` to `.env`.
- **librechat.yaml:** If missing, it copies `librechat.yaml.template` to `librechat.yaml`.
- **docker-compose.override.yml:** If missing, it copies `docker-compose.override.yml.template` to `docker-compose.override.yml`.

### First-Time Initialization
On the first run (or whenever default placeholders are detected), the script performs critical initialization tasks:
1. **API Key Setup:** Prompts the user to enter their KNP, OpenAI, and Anthropic API keys and injects them directly into the `.env` file.
2. **Robust Secure Key Generation:** Automatically generates a 32-character secure random string and synchronizes it across three variables: `CODEAPI_KEY`, `CODE_API_KEY`, and `API_KEY`. This ensures the `codeapi` container satisfies its 16-character minimum requirement and is secured immediately.
3. **Environment Enforcement:** Automatically verifies and enforces the `env_file: [.env]` directive in `docker-compose.override.yml`. This ensures that all services (especially `codeapi`) correctly load variables from the `.env` file, preventing "blank key" validation crashes.

### Post-Launch Status
Upon successful container startup, `start.bat` provides a professional status dashboard confirming that `codeapi` (Port 8000), `api` (Port 3080), and `mongodb` are all operational.

## Code Interpreter (Execute Code)
The project has been configured with a custom Code Interpreter setup to allow running programs in chat.

### Configuration
- **Base URL:** `CODE_API_URL=http://codeapi:8000` (primary endpoint URL)
- **Local Routing:** `LIBRECHAT_CODE_BASEURL=http://codeapi:8000` (required for local sandbox detection by the `@librechat/agents` library).
- **Authentication:** `CODEAPI_KEY` must be identical between the `api` and `codeapi` services. 
  - **Critical Mapping:** The `codeapi` service (Python) specifically requires the environment variable `API_KEY` to be set. In `docker-compose.override.yml`, we map `API_KEY=${CODEAPI_KEY}` to ensure compatibility.
  - **Supported Headers:** The system supports both `x-api-key` (preferred) and `Authorization: Bearer` / `Authorization: Basic` formats.
  - **Compatibility:** An alias for `language` has been added to the `codeapi` models to ensure compatibility with various client libraries that might not use the shorthand `lang`.
  - **Generating a Key:** You can generate a random secure key using: `openssl rand -base64 32`.
  - Failure to sync these keys results in `401 Unauthorized` errors.
- **Service:** `codeapi` (defined in `docker-compose.override.yml`)
- **Routing Enforcement:** The backend explicitly passes `baseURL` to execution tools in `handleTools.js`, `ToolService.js`, and `process.js`. This prevents the system from defaulting to the hosted `api.librechat.ai` service.
- **Credential Fallback:** A local fallback is implemented in the backend services to ensure the `CODEAPI_KEY` is injected as a Bearer token even if the shared `@librechat/api` package is outdated or not rebuilt.
### Sandbox Security & Isolation
The `codeapi` service employs a multi-layered security model using `nsjail` and `unshare`. 
- **Mount Hiding:** To prevent lateral movement and info disclosure, the system "hides" sensitive directories (e.g., `/app/src`, `/app/ssl`, `/var/log`) by bind-mounting empty tmpfs volumes over them before execution.
- **Requirement:** All directories targeted for hiding MUST exist in the `codeapi` image. Failure to provide these directories results in `mount: ... mount point does not exist` errors during code execution.

### Troubleshooting CodeAPI Errors
- **401 Unauthorized:**
  1. **Sync Keys:** Check that `CODEAPI_KEY` in `.env` matches the value in both `api` and `codeapi` services in `docker-compose.yml`.
  2. **Verify URL:** Ensure `LIBRECHAT_CODE_BASEURL` is set to the local service address in `.env`.
- **404 File Not Found / Error downloading file:**
  1. **Persistence:** Ensure `codeapi-s3` and `codeapi-redis` have persistent volumes mapped in `docker-compose.override.yml`. Without these, files are lost if containers restart.
  2. **Session Expiry:** Code interpreter sessions and their files are cleaned up after 24 hours by default.
- **500 Internal Server / Mount Errors:**
  1. **Check Mount Points:** If logs show `mount point does not exist`, verify that the `codeapi` image contains the required directories (`/app/ssl`, `/app/src`, etc.).
  2. **Rebuild Container:** Forced rebuild ensures `Dockerfile.codeapi` patches and directory creation are applied:
     ```bash
     docker compose up -d --build codeapi
     ```

### Infrastructure & Persistence
- **Volumes:**
  - `codeapi-s3-data`: Persists agent-generated files (Minio).
  - `codeapi-redis-data`: Persists session metadata.
  - `codeapi-sandbox-data`: Persists sandbox environment state.
- **Service Dependencies:** The `codeapi` service depends on `codeapi-redis` and `codeapi-s3` being healthy before starting.

### Workflows
- **Shared Volumes:**
  - **Redis:** `codeapi-redis` (Session management)
  - **S3:** `codeapi-s3` (Minio - File storage)
- **Image:** Custom build from `Dockerfile.codeapi`
- **Supported Libraries:**
  - **Node.js:** `docx`, `exceljs`
  - **Python:** `python-docx`, `openpyxl`, `pandas`, `pypdf`, `pdfplumber`, `reportlab`

### Stability & Compatibility
- **Privileged Mode:** The `codeapi` service runs with `privileged: true` to support `nsjail` sandboxing on all host systems.
- **One-off Execution:** `SANDBOX_POOL_ENABLED=false` is used for maximum stability across different environments.
- **Environment Sync:** Both `CODE_API_URL` and `CODEAPI_KEY` are explicitly defined in the `api` service environment within `docker-compose.yml`.

### Ensured Tool Use (Auto-Triggering)
To ensure the agent automatically uses the Code Interpreter for binary files (like `.docx`, `.xlsx`, `.pdf`) without being explicitly told to "use the tool," add this rule to the **Agent Instructions** (System Prompt):
> "Whenever asked to create binary files like .docx, .xlsx, or .pdf, you MUST use the `execute_code` tool. 
> - For Word documents (.docx), use the `python-docx` library.
> - For Excel documents (.xlsx), use the `openpyxl` library.
> - For PDF documents (.pdf), use the `pypdf` or `reportlab` library.
> - Do not attempt to create these files using any other method."

### UX Fix: Hiding Raw Tool Tags
If you see raw `<tool_use>` or `{"name": "write_file", ...}` tags in the chat, it means the AI model is using its internal tool format instead of the LibreChat format.

**To fix this:**
1. Open the **Agent Settings** for the AI you are using.
2. Ensure the **"Execute Code"** tool is the ONLY tool enabled for code tasks.
3. In the **"Instructions"** (System Prompt) field, add this rule:
   > "Do not use <tool_use> or <tool_response> tags. If you need to execute code, use the `execute_code` tool exclusively. Perform all tool calls silently and do not explain your tool usage unless requested."

### Workflows
- **Local Backend Changes:** To apply changes to the Node.js backend (e.g., in `ToolService.js`), you must rebuild the `api` container. The `docker-compose.override.yml` has been configured to build from the local `Dockerfile` instead of using a pre-built image:
  ```bash
  docker compose up -d --build api
  ```
- **CodeAPI Customizations:** The `codeapi` service uses a custom `Dockerfile.codeapi` that applies runtime patches to the base image to support `Bearer` tokens and the `language` parameter alias.
- To add Node.js libraries to the Code Interpreter:
  1. Modify `Dockerfile.codeapi`.
  2. Run `docker compose up -d --build codeapi`.

## Agent Skills
The project has been enhanced with official Anthropics skills to provide specialized capabilities.

### Installation & Management
- **Location:** `.agents/skills/`
- **Tool:** Managed via the `skills` CLI (`npx skills`).
- **Initial Setup:** Installed using `npx skills add anthropics/skills --all`.
- **Installed Skills:** 18 skills from `anthropics/skills`, including:
  - **Documents:** `pdf`, `docx`, `pptx`, `xlsx`
  - **Design:** `frontend-design`, `algorithmic-art`, `canvas-design`, `theme-factory`
  - **AI Tools:** `mcp-builder`, `skill-creator`, `claude-api`

### Execution Mechanism
LibreChat uses a multi-stage approach to give agents access to skills without polluting the context window:
1. **The Catalog (Discovery):** When the "Skills" capability is enabled, the agent receives a list of available skill names and short descriptions in its system instructions.
2. **Dynamic Priming (On-Demand):** When the agent invokes the `skill` tool (e.g., `skill(name="pdf")`), the backend reads the full `SKILL.md` content from the `.agents/skills/` folder and injects it into the conversation as a "meta" message. This provides the agent with specific code patterns and library guidance only when needed.
3. **Manual Trigger:** Users can manually force-prime a skill by typing `$skill-name` (e.g., `$pdf`) in the chat. This confirms the skill is correctly loaded and ready for use.

### Usage
- These skills are automatically loaded by the agent when relevant tasks are requested.
- Each skill provides specialized instructions and code patterns (stored in `SKILL.md` within each skill folder) to ensure high-quality, idiomatic output for specific domains.

### Troubleshooting Artifacts (React/Dashboard)
- **Syntax Errors (`$${}`):** When using the `web-artifacts-builder` or `frontend-design` skills, avoid double dollar signs in template literals (e.g., use `${var}` not `$${var}`). This often happens when the model incorrectly mixes CSS variables with JS interpolation.
- **Truncation Errors:** If a dashboard preview fails with "Unterminated JSX" or "Unexpected token", the AI response was likely truncated. Ask the agent to "Continue from line [X]" or "Provide the full code again with better modularization" to ensure the component is properly closed.

## Custom Endpoints (KNP Lab AI)
The project uses a custom endpoint for KNP Lab AI, configured in `librechat.yaml` under the `custom` section.

### Configuration
- **Type:** Custom Endpoint (appears as a separate dropdown in the UI).
- **Base URL:** `https://api.knplabai.com/ai/v1`
- **Authentication:** Uses `KNP_API_KEY` from the `.env` file.
- **Models:** Configured with `gpt-5-nano` (default for summarization), `claude-sonnet-4-6`, `gpt-4o-mini`, and `gpt-4o`. `fetch: true` is enabled to discover additional models automatically.
- **Interface:** The `custom` endpoint must be explicitly added to the `interface.endpoints` list in `librechat.yaml` to be visible.

## Context Compaction (Summarization)
The system is configured to automatically manage conversation context to prevent token limit crashes.

### Configuration
- **Global Provider:** KNP Lab AI
- **Summarization Model:** `gpt-5-nano`
- **Logic:** When a conversation approaches its token limit, the system uses the `gpt-5-nano` model to generate a concise summary of the earlier turns. This summary is injected as the starting point for subsequent turns, effectively "compacting" the history.
- **Enforcement:** Set via the `summarization` block in `librechat.yaml`.

## File Management & Code Interpreter
Generated files from the Code Interpreter are now correctly persisted and accessible.

### Fixed Issues
- **Persistence Fix:** Resolved a `ReferenceError` in `api/server/services/Files/Code/process.js` where `getCodeApiAuthHeaders` was incorrectly imported. This fix ensures files are downloaded from the sandbox and saved to the user's permanent storage instead of falling back to temporary, conversation-scoped download URLs.
- **UI Labeling:** Added `FileContext.execute_code` support to the "My Files" table. These files are now clearly labeled as "Code Execution" in the Context column (verified in English).

## Common Configuration Issues
### librechat.yaml Syntax Errors
- **Object vs. Array:** The `endpoints.openAI` and other named endpoints must be **Objects**, not Arrays. Using a hyphen (`-`) before the endpoint configuration will cause a `ZodError` and crash the `api` container, making port 3080 unresponsive.
- **Validation:** LibreChat performs strict schema validation on startup. If the container keeps restarting, check `docker compose logs api` for `ZodError` details.
- **Bypass:** `CONFIG_BYPASS_VALIDATION=true` can be set in `.env` to ignore validation, but fixing the YAML syntax is the recommended approach.

## Environment Notes
- The `.env` file encoding should be strictly UTF-8 without null characters to avoid Docker Compose parsing errors.
- Foundational settings for assistants and agents are managed via `librechat.yaml`.
