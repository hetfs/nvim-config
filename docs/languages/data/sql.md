# SQL Support

## Overview

Stage 13 introduces SQL support as an additional language integration in the `nvim-config` project.

The implementation provides SQL editing through Neovim's native Language Server Protocol (LSP), Tree-sitter, the shared Conform formatting infrastructure, and native diagnostic integration for SQLFluff.

The SQL language pack is maintained separately from the core language groups so that SQL-specific tooling, dialect configuration, and optional database integration remain isolated from shared infrastructure.

The initial dialect targets are:

1. PostgreSQL
2. MySQL
3. SQLite

**Architectural principle:** SQL editing, syntax parsing, formatting, and static analysis must not depend on a running database server. Database-aware capabilities require explicit user configuration and the necessary database infrastructure.

## 1. Implementation Status

The SQL implementation integrates SQLS, SQL Formatter, and SQLFluff. Core LSP, formatting, dialect-resolution, and static-analysis workflows have passed their reported Windows validation tests.

| Component | Selection | Status |
|---|---|---|
| Language pack | `lua/langs/sql.lua` | Implemented |
| Language server | SQLS (`sqls`) | Installed; attachment verified |
| LSP client | Native Neovim LSP | Verified |
| Server definition | `nvim-lspconfig` | Existing definition provider |
| Syntax parser | Tree-sitter `sql` | Installation initiated; parser functionality pending final verification |
| Formatter | `sql-formatter` | Installed; formatting verified |
| Formatting integration | Conform | Verified |
| Dialect resolution | SQL language pack | Implemented and tested |
| Static analysis | SQLFluff | Approved and integrated; real-buffer diagnostics verified |
| Diagnostic integration | Native Neovim diagnostics | Verified |
| Database connections | External SQLS configuration | Not configured or tested |

### 1.1 Verified dependency versions

The following versions were recorded in the Windows validation environment:

| Dependency | Verified version |
|---|---:|
| Neovim | 0.12.6 |
| Go | 1.27.3 |
| Node.js | 26.12.1 |
| npm | 11.20.0 |
| SQLS | 0.2.48 |
| SQL Formatter | 15.9.0 |
| SQLFluff | 4.5.0 |
| Python | 3.14.7 |

SQLFluff 4.5.0 was installed using:

```powershell
uv tool install --python 3.14 sqlfluff==4.5.0
```

These are versions observed in the validation environment, not a finalized cross-platform dependency policy. Version changes must be tested before updating project dependency documentation or installation scripts.

## 2. Architecture

### 2.1 Language-pack location and responsibilities

The SQL language-pack entry point is:

```text
lua/langs/sql.lua
```

SQLFluff integration is maintained separately:

```text
lua/langs/sql/lint.lua
```

The existing language-pack registry discovers root-level language-pack modules and initializes discovered packs according to its current lifecycle. SQL must follow that implementation rather than introduce a separate activation mechanism or a new registry contract.

The SQL module owns:

1. SQLS configuration and activation.
2. SQLFluff initialization.
3. SQL parser metadata.
4. SQL formatter metadata.
5. Dialect validation and resolution.
6. SQL workspace-root behavior.

The SQLFluff module owns:

1. SQLFluff process execution.
2. Lint-request lifecycle.
3. Buffer-change handling.
4. Diagnostic conversion and publication.
5. Stale-result protection.
6. Debounced automatic linting.

The implementation consumes the existing language-pack metadata and setup mechanisms. It does not introduce a new `servers` metadata contract.

### 2.2 Shared infrastructure boundaries

| Concern | Owner |
|---|---|
| Language-pack discovery and lifecycle | `lua/langs/init.lua` |
| SQL LSP configuration and activation | `lua/langs/sql.lua` |
| SQL workspace-root resolution | `lua/langs/sql.lua` |
| SQLFluff initialization | `lua/langs/sql.lua` |
| SQLFluff execution and diagnostics | `lua/langs/sql/lint.lua` |
| LSP client | Native Neovim LSP |
| LSP server definitions | `nvim-lspconfig` |
| Parser metadata | `lua/langs/sql.lua` |
| Parser installation and highlighting | Shared Tree-sitter infrastructure |
| Formatter metadata | `lua/langs/sql.lua` |
| Formatter registration and execution | Shared Conform infrastructure |
| SQL formatter arguments and working directory | `lua/config/format.lua` |
| Dialect resolution | `lua/langs/sql.lua` |
| Formatter preferences | `lua/config/languages.lua` |
| Project dialect configuration | `.sql-formatter.json` |
| SQLFluff project configuration | `.sqlfluff` |
| Database connections and credentials | External, user-controlled configuration |
| SQL Formatter installation | `scripts/windows/17-sql-tools.ps1` |
| SQLS installation | Explicit Go-based installation |
| SQLFluff installation | Explicit external installation; project installer not approved |

Shared infrastructure must remain in its existing modules. SQL-specific modules should contain only the configuration and integration logic required by SQL.

### 2.3 Filetype policy

The mandatory SQL filetype is:

```text
sql
```

The initial parser and formatter metadata use this filetype.

A separate `mysql` filetype must not be introduced solely to select a formatter or linter dialect. MySQL behavior is selected through the SQL pack's dialect configuration.

Custom filetype registration should be introduced only when required by the project's filetype policy and validated against the selected language-server definition.

## 3. Language Server: SQLS

SQLS is the selected language server for SQL support.

- [SQLS repository](https://github.com/sqls-server/sqls)
- [SQLS README and configuration](https://github.com/sqls-server/sqls/blob/master/README.md)

The implementation uses Neovim's native LSP APIs:

- `vim.lsp.config()` defines the SQLS configuration.
- `vim.lsp.enable()` activates SQLS.

The server definition is supplied by the existing `nvim-lspconfig` plugin. Neovim's native LSP client owns configuration and activation.

The SQL pack checks whether the `sqls` executable is available. If it is missing, SQLS activation is skipped without preventing SQLFluff or other SQL functionality from initializing.

The implementation does not use the legacy setup interface:

```lua
require("lspconfig").sqls.setup()
```

SQL-specific LSP configuration remains in `lua/langs/sql.lua`.

### 3.1 Workspace-root policy

The SQL implementation uses this root-resolution policy:

1. SQL files inside a Git repository use the Git repository root.
2. SQL files outside Git repositories use their containing directory.
3. Unnamed buffers use the current working directory.
4. No SQLS-specific project configuration file is required for basic attachment.
5. A database connection is not required for basic LSP startup.

The root callback follows the native Neovim LSP contract and delegates resolution to `M.workspace_root()`.

The following cases were tested:

- An unnamed buffer.
- A standalone SQL file.
- A SQL file inside a temporary Git repository.

The tests confirmed the expected roots. Multiple-file client reuse should remain part of broader workspace regression testing.

### 3.2 Runtime verification

SQLS was tested without an active database connection.

| Capability | Result |
|---|---|
| Executable discovery | Verified |
| LSP startup | Verified |
| SQL buffer attachment | Verified |
| Workspace-root resolution | Verified |
| Keyword completion | Verified; 145 completion items returned |
| Document formatting request | Verified; text edits returned |
| Code actions | Verified; seven actions returned |
| Hover | No content returned at the tested position |
| Signature help | No content returned for the tested `COUNT()` expression |

The seven returned code actions were:

- Execute Query
- Show Databases
- Show Schemas
- Show Connections
- Switch Database
- Switch Connections
- Show Tables

These results establish that SQLS exposes the commands through its code-action interface. They do not establish that database-dependent operations execute successfully.

SQLS also reported:

```text
LSP[sqls] no database connection
```

This warning did not prevent LSP attachment, keyword completion, document formatting, or code-action retrieval.

**Capability distinction:** Advertising an LSP capability does not prove that every request returns useful results. Hover and signature help remain unverified beyond the specific test cases above.

Database-aware completion, schema information, and database-dependent diagnostics remain unverified because no database connection has been configured.

### 3.3 Native LSP lifecycle

The SQL pack follows the existing language-pack setup lifecycle:

1. The registry discovers the SQL module.
2. The module's `setup()` function is invoked.
3. SQLFluff initializes independently.
4. The module checks for the SQLS executable.
5. If SQLS is available, the module configures it through `vim.lsp.config()`.
6. The module activates SQLS through `vim.lsp.enable()`.

SQLFluff initialization must not be placed behind the SQLS executable check. Missing SQLS must not prevent static analysis from initializing.

## 4. Tree-sitter

The SQL language pack declares its parser through:

```lua
parser_by_filetype = {
  sql = "sql",
}
```

The shared Tree-sitter infrastructure discovers parser metadata from language packs and manages parser installation and highlighting.

The SQL pack must not introduce a separate parser installation mechanism.

During integration testing, Neovim reported:

```text
[nvim-treesitter/install/sql]: Downloading tree-sitter-sql...
```

This confirms that the automatic installation workflow was initiated. It does not establish successful installation or working syntax highlighting.

**Remaining verification:**

- Successful parser installation.
- SQL syntax highlighting.
- Representative SQL parsing.
- Representative PostgreSQL, MySQL, and SQLite syntax.

Tree-sitter provides syntax parsing and syntax-based editor functionality. It does not replace:

- LSP language intelligence.
- Static analysis.
- Database-aware diagnostics.
- Database-engine syntax validation.
- SQL query execution.

Parser support must not be treated as proof of complete dialect compatibility.

## 5. Formatting: SQL Formatter and Conform

The approved SQL formatter is `sql-formatter`.

- [SQL Formatter repository](https://github.com/sql-formatter-org/sql-formatter)
- [SQL Formatter dialect documentation](https://github.com/sql-formatter-org/sql-formatter/blob/master/docs/dialect.md)
- [Conform.nvim](https://github.com/stevearc/conform.nvim)

The external executable is:

```text
sql-formatter
```

Conform identifies its integration as:

```text
sql_formatter
```

The SQL language pack declares formatter metadata through the existing shared mechanism:

```lua
formatters = {
  sql = { "sql_formatter" },
}
```

The shared `lua/config/format.lua` module owns formatter registration and execution.

The SQL-specific formatter definition supplies a dialect-aware argument callback and a working directory based on the buffer being formatted:

```lua
sql_formatter = {
  prepend_args = function(_, ctx)
    return {
      "--language",
      require("langs.sql").resolve_dialect(ctx.buf),
    }
  end,

  cwd = function(_, ctx)
    return ctx.dirname
  end,
}
```

The working directory allows SQL Formatter to discover project configuration relative to the SQL file.

The implementation extends the existing Conform formatter definition rather than introducing another formatting framework.

### 5.1 Formatting verification

The following behavior has been verified:

- SQL Formatter 15.9.0 is available to Neovim.
- Conform recognizes `sql_formatter`.
- The custom `prepend_args` callback is registered.
- The custom `cwd` callback is registered.
- The dialect argument is resolved for the buffer being formatted.
- PostgreSQL, MySQL, and SQLite dialect arguments are generated correctly.
- Project-level SQLite dialect resolution produces the expected argument.
- Actual formatting through Conform succeeds.
- SQL formatting works independently of database connectivity.

The implementation retains the existing manual formatting workflow.

Format-on-save remains disabled by default. LSP-formatting fallback also remains disabled by default.

SQLS advertises document-formatting support and returned formatting edits during testing. Conform remains the default formatting owner to avoid competing formatting providers.

The SQL pack must not disable SQLS formatting capabilities merely to enforce the default Conform policy. The shared formatting policy determines which provider is used by the normal formatting workflow.

## 6. SQL Dialect Resolution

Dialect resolution belongs to `lua/langs/sql.lua`.

The initial supported dialects are:

| Database | SQL Formatter dialect |
|---|---|
| PostgreSQL | `postgresql` |
| MySQL | `mysql` |
| SQLite | `sqlite` |

The default dialect is:

```text
postgresql
```

The implementation resolves the dialect using this precedence:

1. Buffer-local override: `b:sql_dialect`.
2. Filetype-specific override: `vim.g.sql_dialect_by_ft`.
3. Nearest project configuration: `.sql-formatter.json`.
4. Global override: `vim.g.sql_dialect`.
5. Pack default: `postgresql`.

### 6.1 Configuration examples

Buffer-local override:

```lua
vim.b.sql_dialect = "mysql"
```

Filetype-specific override:

```lua
vim.g.sql_dialect_by_ft = {
  sql = "sqlite",
}
```

Global override:

```lua
vim.g.sql_dialect = "postgresql"
```

Project configuration:

```text
.sql-formatter.json
```

Example contents:

```json
{
  "language": "sqlite"
}
```

The implementation validates dialect values and rejects unsupported values. Invalid values produce a warning and allow resolution to continue to the next valid source.

Invalid configuration types and malformed project JSON are handled without preventing basic SQL editing.

The implementation reads the project's `language` property for dialect resolution. SQL Formatter also discovers its project configuration through the Conform working directory. Other project-level formatter options should be verified independently rather than assumed to be covered by dialect resolution.

Formatter dialect selection is independent of SQLS database connections.

## 7. Static Analysis: SQLFluff

SQLFluff is the approved static-analysis tool for the SQL language pack.

- [SQLFluff documentation](https://docs.sqlfluff.com/en/stable/)
- [SQLFluff repository](https://github.com/sqlfluff/sqlfluff)
- [SQLFluff rule reference](https://docs.sqlfluff.com/en/stable/reference/rules/)
- [SQLFluff dialect reference](https://docs.sqlfluff.com/en/stable/reference/dialects/)
- [SQLFluff configuration](https://docs.sqlfluff.com/en/stable/configuration/)

SQLFluff owns static analysis only. It does not own SQL formatting, language-server functionality, database connectivity, or query execution.

| Tool | Responsibility |
|---|---|
| SQLS | Language-server functionality |
| SQL Formatter | SQL formatting |
| SQLFluff | Static analysis |
| Tree-sitter | Syntax parsing and syntax-based editor functionality |
| Database engine | Database-specific validation and query execution |

### 7.1 Dialect mapping

The SQL pack maps its canonical dialect names to SQLFluff dialect identifiers:

| Database | SQL pack dialect | SQLFluff dialect |
|---|---|---|
| PostgreSQL | `postgresql` | `postgres` |
| MySQL | `mysql` | `mysql` |
| SQLite | `sqlite` | `sqlite` |

SQLFluff dialect identifiers must not be confused with SQL Formatter dialect identifiers.

The default SQL dialect remains `postgresql`, which maps to SQLFluff's `postgres` dialect.

SQLFluff obtains the dialect from the SQL pack's `resolve_dialect()` function. This centralizes dialect precedence and validation instead of introducing a second resolution system.

### 7.2 Neovim integration

The SQLFluff implementation is located at:

```text
lua/langs/sql/lint.lua
```

The SQL language-pack entry point initializes it through:

```lua
require("langs.sql.lint").setup()
```

SQLFluff initialization occurs independently of SQLS executable discovery. A missing `sqls` executable must not prevent SQLFluff from registering its linting behavior.

The implementation uses native Neovim functionality:

- `vim.system()` to execute SQLFluff asynchronously.
- `vim.diagnostic` to publish and clear diagnostics.
- `vim.api.nvim_buf_attach()` to observe buffer changes and lifecycle events.
- `vim.defer_fn()` to debounce lint requests.
- `vim.schedule()` to perform editor API operations safely from process callbacks.

No `nvim-lint` plugin is required.

### 7.3 Lint behavior

The current implementation:

1. Runs SQLFluff against the SQL buffer content through standard input.
2. Passes the resolved dialect to SQLFluff.
3. Restricts the initial rule selection to `RF02` and `AM05`.
4. Requests JSON output.
5. Supplies `--stdin-filename` for named buffers so SQLFluff can discover project configuration.
6. Converts SQLFluff's one-based source positions to Neovim's zero-based diagnostic positions.
7. Publishes diagnostics under the `sqlfluff` source.
8. Clears stale diagnostics when the buffer changes.
9. Debounces automatic linting by 500 milliseconds.
10. Rejects stale process results when a newer request or buffer edit supersedes them.
11. Stops superseded processes where possible.
12. Handles missing executables and process-start failures without crashing Neovim.

The initial configured rules are:

| Rule | Purpose |
|---|---|
| `RF02` | Detects unqualified column references in queries with multiple referenced tables or views |
| `AM05` | Requires fully qualified join clauses |

These rules are the initial integration baseline, not a complete SQL quality policy. Rule selection can evolve through explicit evaluation and project configuration.

### 7.4
