# Gitlink Extension For Quarto

`gitlink` is an extension for Quarto that turns Git hosting references into links, across GitHub, GitLab, Codeberg, Gitea, and Bitbucket, and draws a repository widget with live star and fork counts.

## Installation

```bash
quarto add mcanouil/quarto-gitlink@1.16.0
```

This will install the extension under the `_extensions` subdirectory.

If you're using version control, you will want to check in this directory.

## Switching the extension off

Set `enabled` to `false` to stop the extension from rewriting links.
Use it in one document, or in `_quarto.yml` for a whole project.
The repository widget has its own `widget.enabled` switch and still runs.

```yaml
extensions:
  gitlink:
    enabled: false
```

## Documentation

The full documentation lives at <https://m.canouil.dev/quarto-gitlink/>: every option, the supported platforms and their reference forms, URL processing, badges, the repository widget, and custom platforms.

[`example.qmd`](example.qmd) is a short, standalone starting point you can copy.

## Licence

[MIT](https://github.com/mcanouil/quarto-gitlink?tab=MIT-1-ov-file#readme).
