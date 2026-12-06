# team-java plugin (skeleton)

Packages the kit's `.claude/` examples so every Spring Boot repo gets the same setup.

Build it from the examples:
```bash
cd examples/team-java-plugin
cp -R ../.claude/skills ./skills
cp -R ../.claude/agents ./agents
cp ../.claude/hooks/*.sh ./hooks/ && chmod +x hooks/*.sh
```
`hooks/hooks.json` is the `hooks` object from `settings.json`, with script paths switched to
`${CLAUDE_PLUGIN_ROOT}/hooks/…` so they resolve inside the installed plugin.

Try it locally (from a Spring Boot repo):
```bash
claude --plugin-dir ~/claude-code-sdd-training/examples/team-java-plugin
> /team-java:add-rest-endpoint GET /api/orders/{id}
```
When it works, publish it in an internal marketplace repo (`/plugin marketplace add your-org/claude-plugins`)
and remove the copied files and hooks from each repo's `.claude/` so hooks don't run twice.
