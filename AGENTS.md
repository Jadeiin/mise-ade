# Working on mise-ade

- Use mise inventory, config environments, dotfiles, tool backends and user services for provisioning. Keep the public interface in mise tasks.
- Keep provisioning in the private mise directories. Start ADEs with their own runtime and preserve host tool precedence for project commands.
- Keep ADE listeners on loopback. Issue credentials through the explicit password or pairing flow.
- Treat tool updates, service restarts and service removal as separate operations. Retain ADE data during service removal.
- For changes to deployment, check the pinned mise interfaces in [upstream notes](docs/upstream.md) and verify the affected tasks through SSH against a disposable Linux user session.
