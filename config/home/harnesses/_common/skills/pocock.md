Use `~/.local/share/mattpocock-skills/` as the library root.

Resolve the requested name against `engineering/` and `productivity/` under
that root. For example, `pocock tdd` selects `engineering/tdd/SKILL.md`.
For `list` or an unknown name, list directory names only and ask which to use.
For `setup`, select `engineering/setup-matt-pocock-skills/SKILL.md`.

Read and follow only the selected `SKILL.md`. Resolve its supporting files
relative to that skill's directory, loading them only as needed. Resolve
references to other Pocock skills the same way. Keep the working directory
in the user's project. Do not run setup unless requested.
