# extendr.rs

The [extendr.rs](https://extendr.rs) website provides documentation and news for 
**extendr**, a developer-first utility for building R packages that call Rust 
code. The website is built using the Rust-powered static site generator, 
[Zola](https://www.getzola.org/). This directory holds its source code. The 
following information is for contributors.

## Stack

-   **[Zola](https://www.getzola.org/)** — Rust-powered static site generator,
    a simplified version of Hugo with a powerful templating engine
-   **[Tailwind CSS v4](https://tailwindcss.com/)** — utility-first CSS 
    framework
-   **[basecoat-css](https://basecoatui.com/)** — a lightweight shadcn/ui 
    components library built with Tailwind CSS
-   **[knitr](https://yihui.org/knitr/)** — an R package that executes code 
    chunks, interleaves output, and writes back to markdown
-   **[Bun](https://bun.com/)** — javascript runtime and package manager
-   **[iconify](https://iconify.design/docs/usage/css/tailwind/tailwind4/)** — a 
    Tailwind extension for icons (currently limited to fa7-brands, lucide, and 
    mdi icons)

The build pipeline:

1.  **Tailwind** compiles `css/*.css` to `static/style.css`.
2.  **knitr** executes code in `r-markdown/**/*.qmd` and compiles to commonmark 
    in `content/**/*.md`.
3.  **Zola** compiles commonmark in `content/` to HTML and builds site in `public/`.

## Structure

```
.
├── zola.toml          # Site configuration
├── justfile           # All build/dev/scaffolding tasks
├── content/           # Zola markdown
│   ├── blog/          # Blog posts
│   ├── contributing/  # Contributor docs
│   ├── development/   # Development docs
│   ├── publishing/    # Publishing docs
│   └── rust-intro/    # Rust intro for R users
├── r-markdown/        # R markdown
├── templates/         # Zola HTML templates + shortcodes and macros
├── css/               # Tailwind input
├── static/            # Compiled CSS, JS, assets
├── bun.lock           # Pinned dependency versions
├── package.json       # Bun project manifest
├── packages/          # Example R packages built with extendr
└── scripts/           # R scripts
```

## Development

**Prerequisites**

In addition to the stack software listed above, you will need R installed and 
the most recent release version of the rextendr package. The `just` command line 
runner will also be very beneficial to you.

**Installation**

```
# install Node.js dependencies
just install
```

**Development**

```
# start a local development server (Zola serve and Tailwind watcher)
just dev
```

**Building**

```
# render Tailwind style.css and call zola build
just build
```

**Available recipes**

Run `just` without arguments to list available recipes.