# Testing

Run from the repository root with ast-grep and ShellCheck on your path.

```sh
ast-grep test --skip-snapshot-tests
bash tests/scan-files.sh
shellcheck scripts/scan-files.sh tests/scan-files.sh
```

Keep a test only if it fails on a fault that no other test catches. Every checker
needs at least one bad example that it must report.
