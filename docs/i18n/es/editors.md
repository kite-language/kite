# Editores

El soporte para editores vive en repositorios separados de la organización [kite-language](https://github.com/kite-language),
cada uno con **su propia versión**.

| editor | repositorio / ruta | cómo usarlo |
|---|---|---|
| VS Code | [`vscode-kite`](https://github.com/kite-language/vscode-kite) | instalar el `.vsix` (`kite-language.kite-language-vscode`) |
| Zed | [`zed-kite`](https://github.com/kite-language/zed-kite) (gramática de [`tree-sitter-kite`](https://github.com/kite-language/tree-sitter-kite)) | `zed: install dev extension`, o el registro cuando se publique |
| Neovim, Helix | [`tree-sitter-kite`](https://github.com/kite-language/tree-sitter-kite) | gramática tree-sitter + `queries/` |
| Kate, KWrite, KDevelop | [`kate-kite`](https://github.com/kite-language/kate-kite) | `scripts/install.sh` (copia `kite.xml` en `~/.local/share/org.kde.syntax-highlighting/syntax/`) |
| Notepad++ | [`notepadpp-kite`](https://github.com/kite-language/notepadpp-kite) | ejecutar `install.ps1` o importar `Kite.xml` |
| GitHub | `linguist/` (este repositorio) | material para un pull request a `github-linguist/linguist` |

Desarrollo local de todo a la vez: `scripts/dev-install.sh --help`.
