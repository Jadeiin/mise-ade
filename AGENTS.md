# Working on mise-ade

- Use the user's mise config, tool store and systemd user services. Keep deployment commands in mise tasks.
- Use ADE-native paths. Start each ADE with its configured runtime and preserve the user's tool precedence for project commands.
- Bind ADE listeners to loopback and issue credentials through explicit password or pairing tasks.
- Keep ADE versions pinned. Use mise registry names and mise's updater for opted-in agent and CLI tools.
- Keep ADE deployment, restarts and service removal explicit. Preserve application data during removal.
- Prune only the requested tools using the user's mise config and active environments. Run optional restart cleanup after the health check passes.
- For deployment changes, check [the pinned upstream interfaces](docs/upstream.md) and verify the affected mise tasks.
