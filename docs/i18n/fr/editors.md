# Éditeurs

La prise en charge des éditeurs vit dans des dépôts séparés de l'organisation [kite-language](https://github.com/kite-language),
chacun avec **sa propre version**.

| éditeur | dépôt / chemin | utilisation |
|---|---|---|
| VS Code | [`vscode-kite`](https://github.com/kite-language/vscode-kite) | installer le `.vsix` (`kite-language.kite-language-vscode`) |
| Zed | [`zed-kite`](https://github.com/kite-language/zed-kite) (grammaire de [`tree-sitter-kite`](https://github.com/kite-language/tree-sitter-kite)) | `zed: install dev extension`, ou le registre une fois publié |
| Neovim, Helix | [`tree-sitter-kite`](https://github.com/kite-language/tree-sitter-kite) | grammaire tree-sitter + `queries/` |
| Kate, KWrite, KDevelop | [`kate-kite`](https://github.com/kite-language/kate-kite) | `scripts/install.sh` (copie `kite.xml` dans `~/.local/share/org.kde.syntax-highlighting/syntax/`) |
| Notepad++ | [`notepadpp-kite`](https://github.com/kite-language/notepadpp-kite) | lancer `install.ps1` ou importer `Kite.xml` |
| GitHub | `linguist/` (ce dépôt) | matière pour une pull request vers `github-linguist/linguist` |

Développement local de tout à la fois : `scripts/dev-install.sh --help`.
