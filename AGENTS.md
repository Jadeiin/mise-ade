# Working on mise-ade

- Use the user's mise config, tool store and systemd user services. Keep deployment commands in mise tasks.
- Use ADE-native paths. Start each ADE with its configured runtime and preserve the user's tool precedence for project commands.
- Bind ADE listeners to loopback and issue credentials through explicit password or pairing tasks.
- Use mise's tool updater for opted-in tools. Keep ADE deployment, restarts and service removal explicit. Preserve application data during removal.
- For deployment changes, check [the pinned upstream interfaces](docs/upstream.md) and verify the affected mise tasks over SSH in a disposable Linux user session.
