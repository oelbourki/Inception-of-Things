### Purpose
- Walks through the app deployment scenario for Part 2: three apps with host-based ingress on a single K3s server VM.

### Key Sections
- Quick Start with `make up` and common helpers.
- Structure: Vagrantfile, scripts, manifests (apps and ingress).
- Applications overview with expected hosts (`app1.com`, `app2.com`, `app3.com`).
- Requirements and configuration via `.env`.
- Access guidance (hosts or server IP); ensure local host resolution for `app*.com` if needed (e.g., `/etc/hosts`).
