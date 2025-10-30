### Purpose
- Installs required tools for the bonus: Git and Helm, cross-platform (Linux/macOS).

### Behavior
- Sources `.env` (optional).
- Detects OS via `$OSTYPE` and installs:
  - Git: apt on Linux, Homebrew on macOS.
  - Helm: snap or install script on Linux; Homebrew on macOS.
- Uses `set -euo pipefail` and a trap for robust error reporting.

### Notes
- Requires sudo privileges for package installs.
- Skips installs if tools already present.
