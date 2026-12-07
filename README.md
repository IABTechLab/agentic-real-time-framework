![IAB Tech Lab](https://drive.google.com/uc?id=10yoBoG5uRETSXRrnJPUDuONujvADrSG1)

# **Agentic Real Time Framework**

#### About Agentic Real Time Framework (ARTF)
https://iabtechlab.com/standards/artf/

#### How to get started

##### Use the Go bindings

Generated Go code for the ARTF and OpenRTB protos is committed under `pkg/` as an importable module:

```bash
go get github.com/IABTechLab/agentic-real-time-framework/pkg
```

```go
import (
	"github.com/IABTechLab/agentic-real-time-framework/pkg/pb/artf"
	"github.com/IABTechLab/agentic-real-time-framework/pkg/pb/openrtb"
)
```

The module lives in a subdirectory, so release tags for it take the form `pkg/vX.Y.Z`. Until one exists, `go get` resolves a pseudo-version from `main`. See `pkg/pb/artf/example_test.go` for a minimal agent.

##### Regenerate code after changing a `.proto`

Requires `make` and Docker. Generation runs in `tools/protoc/Dockerfile`, which pins protoc 33.4, protoc-gen-go v1.36.11 and protoc-gen-go-grpc v1.6.2, so everyone gets byte-identical output.

```bash
make generate         # regenerate pkg/
make check-generated  # regenerate and fail if pkg/ differs from what is committed
make go-check-docker  # go build, vet and test pkg/ and examples/golang in golang:1.23
```

Commit the regenerated `pkg/` together with the proto change. CI runs the same checks on every pull request.

##### Vendored OpenRTB proto

`proto/com/iabtechlab/openrtb/v2/openrtb.proto` is an unmodified copy of the [openrtb2.x](https://github.com/InteractiveAdvertisingBureau/openrtb2.x) `2.6-202611` release. The tag, commit and sha256 are pinned in the root `Makefile`. `make verify-openrtb` checks the file; `make fetch-openrtb` re-downloads it at the pinned commit. To move to a newer release, update `OPENRTB_TAG`, `OPENRTB_COMMIT` and `OPENRTB_SHA256` together and regenerate. Don't edit the file by hand.

##### Other languages

`make generate-local` runs `scripts/generate.sh` with whatever `protoc` and plugins are on your `PATH`, for languages the pinned image doesn't cover:

```bash
make generate-local LANGS=java
make generate-local LANGS=go,cpp,java
```

`LANGS` selects the languages; if it is not set, Go is generated. `LANG=java` on the make command line also works, but the shell's own `LANG` locale is ignored. Output goes to `pkg/`.

#### Package names in generated code

If you want generated code to use your own repo/package name, set the package options in the `.proto` files before generating code.

Examples:

- Go: `option go_package = "github.com/your-org/your-repo/pkg/pb/artf;artf";`
- Java: `option java_package = "com.yourorg.yourrepo.artf";`
- C++: `option cpp_namespace = "your::org::yourrepo::artf";`
- Rust: use the generator/tooling-specific crate/module naming options for your Rust codegen pipeline

#### Contact
For more information, or to get involved, please email support@iabtechlab.com.

---

## Go Reference Implementation

A Go implementation of the IAB Tech Lab's **Agentic Real Time Framework (ARTF) v1.0** specification for agent-driven containers in OpenRTB and Digital Advertising.

### Overview

This project implements a multi-protocol server that conforms to the ARTF specification, enabling:

- **Segment Activation** - Activate user segments based on bid request data
- **Deal Management** - Activate, suppress, and adjust deals dynamically
- **Bid Shading** - Optimize bid prices using intelligent pricing strategies
- **Metrics Addition** - Add viewability and other metrics to impressions

### Supported Protocols

| Protocol | Port | Description |
|----------|------|-------------|
| gRPC | 50051 | Native RTBExtensionPoint service |
| MCP | 50052* | Model Context Protocol for AI agents |
| Web UI | 8081 | Browser-based testing interface |
| Health | 8080 | Kubernetes liveness/readiness probes |

*When both Web UI and MCP are enabled, MCP is served on the Web UI port (8081) at `/mcp` for simplified load balancer configuration.

### Quick Start

#### Prerequisites

- Go 1.23+
- Docker, for `make generate` (the pinned protoc toolchain runs in a container) and for containerized deployment

The generated Go code is committed, so building the example does not need `protoc`. You only need Docker to regenerate it after changing a `.proto` (see [How to get started](#how-to-get-started)).

Go module dependencies are managed in the workspace modules:

| Package | Version | Purpose |
|---------|---------|---------|
| `google.golang.org/grpc` | 1.64.0 | gRPC framework |
| `google.golang.org/protobuf` | 1.36.11 | Protocol Buffers runtime |
| `github.com/mark3labs/mcp-go` | 0.43.1 | Model Context Protocol server |

#### Build and Run

```bash
# Optional: regenerate protobuf code after a proto change (needs Docker)
make generate

# Build the service binary
make -C examples/golang build

# Run with all interfaces enabled
make -C examples/golang run-all

# Run specific service modes
make -C examples/golang run-grpc
make -C examples/golang run-mcp
make -C examples/golang run-web
```

#### Docker Deployment

```bash
# Build the service Docker image
make -C examples/golang docker-build

# Run the image directly
make -C examples/golang docker-run-all

# Or use the service compose file
cd examples/golang && docker compose up --build
```

#### Rust Implementation

A Rust example lives in `examples/rust/` (see its [README](examples/rust/README.md)):

```bash
# Build and run the Rust server (gRPC on 50051, HTTP health on 8080)
cargo run --manifest-path examples/rust/Cargo.toml
```

### Architecture

```
.
├── examples/golang/
│   ├── cmd/agent/       # Main agent entry point
│   └── internal/
│       ├── agent/       # gRPC agent implementation
│       ├── handlers/    # Mutation handlers for different intents
│       ├── health/      # Kubernetes health check endpoints
│       ├── mcp/         # MCP server implementation
│       └── web/         # Web UI for testing
├── pkg/                  # Shared Go module for generated protobuf code
│   └── pb/              # Generated protobuf Go code
├── proto/               # Protocol buffer definitions
│   ├── agenticrtbframework.proto  # ARTF service definition
│   └── com/iabtechlab/openrtb/    # OpenRTB v2.6 definitions
├── samples/             # Sample ORTB payloads for testing
├── docs/                # Specifications and documentation
├── scripts/             # Build and utility scripts
├── Makefile             # Root proto generation tasks
└── go.work              # Go workspace for repo modules
```

### API

#### RTBExtensionPoint Service (gRPC)

```protobuf
service RTBExtensionPoint {
  rpc GetMutations (RTBRequest) returns (RTBResponse);
}
```

#### MCP Tool: extend_rtb

The MCP server exposes an `extend_rtb` tool that accepts OpenRTB bid requests and returns proposed mutations.

### Supported Intents

| Intent | Description |
|--------|-------------|
| `ACTIVATE_SEGMENTS` | Activate user segments by external segment IDs |
| `ACTIVATE_DEALS` | Activate deals by external deal IDs |
| `SUPPRESS_DEALS` | Suppress deals by external deal IDs |
| `ADJUST_DEAL_FLOOR` | Adjust the bid floor of a specific deal |
| `ADJUST_DEAL_MARGIN` | Adjust the deal margin |
| `BID_SHADE` | Adjust the bid price |
| `ADD_METRICS` | Add metrics to an impression |

### Configuration

| Flag | Default | Description |
|------|---------|-------------|
| `--listen` | "" | Bind address for all services (default: all interfaces) |
| `--external-url` | "" | External base URL for load balancer (rewrites all service URLs) |
| `--enable-grpc` | true | Enable gRPC server |
| `--enable-mcp` | false | Enable MCP server |
| `--enable-web` | false | Enable web interface |
| `--grpc-port` | 50051 | gRPC server port |
| `--mcp-port` | 50052 | MCP server port (ignored when both Web and MCP enabled) |
| `--web-port` | 8081 | Web interface port |
| `--health-port` | 8080 | Health check HTTP port |

#### Load Balancer Configuration

When deploying behind a load balancer, use `--external-url` to ensure all generated URLs point to the external address:

```bash
./artf-agent --enable-grpc --enable-mcp --enable-web \
  --external-url "https://rtb.example.com"
```

This configures the agent so that:
- Web UI and MCP are served on the same port (8081)
- The MCP endpoint URL shown in the Web UI will be `https://rtb.example.com/mcp`
- All health and service URLs use the external base URL

### Testing

```bash
# Run unit tests
make -C examples/golang test

# Test gRPC endpoint manually (requires grpcurl)
grpcurl -plaintext localhost:50051 describe
grpcurl -plaintext -d @ localhost:50051 \
  com.iabtechlab.bidstream.mutation.services.v1.RTBExtensionPoint/GetMutations \
  < samples/banner-basic.json

# Check health endpoints
curl http://localhost:8080/health/live
curl http://localhost:8080/health/ready
```

### Security

This implementation follows ARTF security requirements:

- Runs as non-root user
- Drops unnecessary capabilities
- Read-only filesystem
- No external network access (configurable)
- Health probes for Kubernetes integration

### Documentation

- [Implementation Specification](docs/00-EXAMPLE.md)
- [MCP Integration Guide](docs/01-MCP.md)

### AI Assistant Integration (MCP)

The ARTF agent can be added as an MCP server to AI assistants that support the Model Context Protocol, giving them access to the `extend_rtb` tool for processing OpenRTB bid requests.

#### Claude Desktop

Add to your Claude Desktop configuration file:

**macOS:** `~/Library/Application Support/Claude/claude_desktop_config.json`
**Windows:** `%APPDATA%\Claude\claude_desktop_config.json`
**Linux:** `~/.config/Claude/claude_desktop_config.json`

```json
{
  "mcpServers": {
    "artf": {
      "command": "/path/to/artf-agent",
      "args": ["--enable-mcp", "--enable-grpc=false"],
      "env": {}
    }
  }
}
```

After saving, restart Claude Desktop. The `extend_rtb` tool will be available for RTB mutation requests.

#### Claude Code (CLI)

Create a `.mcp.json` file in your project root or home directory:

```json
{
  "mcpServers": {
    "artf": {
      "command": "/path/to/artf-agent",
      "args": ["--enable-mcp", "--enable-grpc=false"],
      "env": {}
    }
  }
}
```

Or add to your existing Claude Code settings.

#### Remote MCP Server (HTTP)

For remote deployments, run the agent with MCP enabled and connect via HTTP:

```bash
# Start the agent with MCP over HTTP
./artf-agent --enable-mcp --enable-web --web-port=8081

# MCP endpoint will be available at: http://localhost:8081/mcp
```

For Claude Desktop with a remote server, use an MCP proxy or configure your client to connect to the HTTP endpoint.

#### ChatGPT

ChatGPT does not natively support MCP. However, you can:

1. **Use the Web UI** - Access the built-in testing interface at `http://localhost:8081`
2. **Custom GPT with Actions** - Create a Custom GPT that calls the MCP HTTP endpoint via Actions (requires exposing the endpoint publicly)
3. **API Integration** - Use the gRPC or MCP HTTP API directly in your application

#### Available MCP Tool

Once connected, the following tool is available:

| Tool | Description |
|------|-------------|
| `extend_rtb` | Process OpenRTB bid request/response and return proposed mutations |

Example prompt: *"Use extend_rtb to activate segments for a user born in 1990 viewing a sports website"*

---

#### About IAB Tech Lab
The IAB Technology Laboratory is a nonprofit research and development consortium charged
with producing and helping companies implement global industry technical standards and
solutions. The goal of the Tech Lab is to reduce friction associated with the digital advertising
and marketing supply chain while contributing to the safe growth of an industry.
The IAB Tech Lab spearheads the development of technical standards, creates and maintains a
code library to assist in rapid, cost-effective implementation of IAB standards, and establishes a
test platform for companies to evaluate the compatibility of their technology solutions with IAB
standards, which for 18 years have been the foundation for interoperability and profitable growth
in the digital advertising supply chain.

Learn more about IAB Tech Lab here: [https://www.iabtechlab.com/](https://www.iabtechlab.com/)

### License

**Reference Implementation (Source Code):** The Go reference implementation in this repository is Copyright (c) 2025 Index Exchange Inc. and is licensed under the GNU Affero General Public License v3.0 (AGPL-3.0). See the [LICENSE](LICENSE) file for details.

**ARTF Specification:** The IAB Tech Lab ARTF Specification is licensed under a Creative Commons Attribution 3.0 License. To view a copy of this license, visit creativecommons.org/licenses/by/3.0/ or write to Creative Commons, 171 Second Street, Suite 300, San Francisco, CA 94105, USA.

By submitting an idea, specification, software code, document, file, or other material (each, a "Submission") to the ARTF repository, or to the IAB Tech Lab in relation to ARTF you agree to and hereby license such Submission to the IAB Tech Lab under the Creative Commons Attribution 3.0 License and agree that such Submission may be used and made available to the public under the terms of such license.  If you are a member of the IAB Tech Lab then the terms and conditions of the [IPR Policy](https://iabtechlab.com/ipr-iab-techlab/acknowledge-ipr/) may also be applicable to your Submission, and if the IPR Policy is applicable to your Submission then the IPR Policy will control  in the event of a conflict between the Creative Commons Attribution 3.0 License and the IPR Policy.

#### Disclaimer

THE STANDARDS, THE SPECIFICATIONS, THE MEASUREMENT GUIDELINES, AND ANY OTHER MATERIALS OR SERVICES PROVIDED TO OR USED BY YOU HEREUNDER (THE "PRODUCTS AND SERVICES") ARE PROVIDED "AS IS" AND "AS AVAILABLE," AND IAB TECHNOLOGY LABORATORY, INC. ("TECH LAB") MAKES NO WARRANTY WITH RESPECT TO THE SAME AND HEREBY DISCLAIMS ANY AND ALL EXPRESS, IMPLIED, OR STATUTORY WARRANTIES, INCLUDING, WITHOUT LIMITATION, ANY WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AVAILABILITY, ERROR-FREE OR UNINTERRUPTED OPERATION, AND ANY WARRANTIES ARISING FROM A COURSE OF DEALING, COURSE OF PERFORMANCE, OR USAGE OF TRADE. TO THE EXTENT THAT TECH LAB MAY NOT AS A MATTER OF APPLICABLE LAW DISCLAIM ANY IMPLIED WARRANTY, THE SCOPE AND DURATION OF SUCH WARRANTY WILL BE THE MINIMUM PERMITTED UNDER SUCH LAW. THE PRODUCTS AND SERVICES DO NOT CONSTITUTE BUSINESS OR LEGAL ADVICE. TECH LAB DOES NOT WARRANT THAT THE PRODUCTS AND SERVICES PROVIDED TO OR USED BY YOU HEREUNDER SHALL CAUSE YOU AND/OR YOUR PRODUCTS OR SERVICES TO BE IN COMPLIANCE WITH ANY APPLICABLE LAWS, REGULATIONS, OR SELF-REGULATORY FRAMEWORKS, AND YOU ARE SOLELY RESPONSIBLE FOR COMPLIANCE WITH THE SAME, INCLUDING, BUT NOT LIMITED TO, DATA PROTECTION LAWS, SUCH AS THE PERSONAL INFORMATION PROTECTION AND ELECTRONIC DOCUMENTS ACT (CANADA), THE DATA PROTECTION DIRECTIVE (EU), THE E-PRIVACY DIRECTIVE (EU), THE GENERAL DATA PROTECTION REGULATION (EU), AND THE E-PRIVACY REGULATION (EU) AS AND WHEN THEY BECOME EFFECTIVE.
