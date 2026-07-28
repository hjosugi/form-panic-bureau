<!-- i18n: language-switcher -->
[English](README.md) | [日本語](README.ja.md)

# Form Panic

A browser game about beating an unreasonable form, built entirely in Elm.

Clear every complaint the form raises within 60 seconds and manage to hit the fleeing `Accept` button, and you win. It takes the long-standing "deliberately awful form" parody and turns it into a single-screen game you can pick up quickly.

## Getting started

The toolchain for this repo is standardised on Nix.

```bash
nix develop
npm run build
npm start
```

Open it in a browser.

```text
http://127.0.0.1:4000
```

The build output lands in `dist/`. Opening `dist/index.html` directly works too.

## Commands

```bash
npm run build
npm run check
npm run test
npm run review
npm run dev
npm start
```

They can also be invoked as Nix apps.

```bash
nix run .#build
nix run .#check
nix run .#dev
```

## VS Code

```bash
direnv allow
code .
```

The recommended extensions are Elm Language Server, Nix IDE, and direnv. The tasks in `.vscode/tasks.json` run through `nix develop --command ...`. The Elm project itself lives in `frontend/` (`frontend/elm.json` is the only definition).

## Deployment

Pushing to `main` makes the GitHub Pages workflow publish `dist/`.

```text
https://hjosugi.github.io/form-panic-bureau/
```

## License

0BSD. You can use, copy, modify, and distribute this project for almost any purpose.
