### Purpose
- Provides quickstart, structure, requirements, and common commands for Part 1.

### Key Sections
- Quick Start: `make up`, SSH helpers, `make down`.
- Structure: lists `Vagrantfile`, `Makefile`, `.env`, `scripts/`, and `shared/` token.
- Requirements: Vagrant, VirtualBox, available memory.
- Configuration: edit `.env` for username, network, and VM resources.
- Commands: mirrors Makefile helpers for discoverability.

### Usage Notes
- Run `./setup.sh` once to create `.env` and set execute bits.
- Use `make status` to validate token and VM state if provisioning issues arise.
