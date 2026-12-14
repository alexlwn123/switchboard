extension Catalog {
    static let codeAndText: [FileCategory] = [code, config, text]

    static let code = FileCategory(
        id: "code",
        name: "Source Code",
        symbol: "chevron.left.forwardslash.chevron.right",
        group: .codeAndText,
        summary: "Programming languages, shell scripts, stylesheets and templates.",
        extensions: [
            // C family, systems and GPU
            "c", "h", "cc", "cpp", "cxx", "c++", "hpp", "hxx", "hh", "h++", "ipp", "inl", "tpp",
            "m", "mm", "swift", "rs", "go", "zig", "nim", "d", "odin", "v", "sv", "svh", "vhd", "vhdl",
            "asm", "s", "nasm", "cu", "cuh", "metal", "hlsl", "glsl", "vert", "frag", "wgsl", "wat",
            // JVM and .NET
            "java", "kt", "kts", "scala", "sc", "sbt", "groovy", "gradle", "clj", "cljs", "cljc", "edn",
            "cs", "csx", "fs", "fsi", "fsx", "vb",
            // Scripting
            "py", "pyi", "pyw", "pyx", "rb", "rake", "gemspec", "php", "phtml", "pl", "pm", "pod",
            "lua", "r", "jl", "tcl", "awk", "dart", "cr", "coffee", "applescript", "ipynb",
            // Functional
            "hs", "lhs", "elm", "ml", "mli", "ex", "exs", "erl", "hrl", "gleam", "purs", "re", "rei",
            "rkt", "scm", "ss", "lisp", "el",
            // Web
            "js", "mjs", "cjs", "jsx", "ts", "tsx", "vue", "svelte", "astro",
            "css", "scss", "sass", "less", "styl",
            // Templates
            "erb", "haml", "pug", "jade", "hbs", "handlebars", "mustache", "ejs", "twig", "liquid",
            "njk", "j2", "jinja", "jinja2",
            // Shells
            "sh", "bash", "zsh", "fish", "ksh", "csh", "tcsh", "ps1", "psm1", "psd1", "bat", "cmd",
            // Data, infra and schema languages
            "sql", "prisma", "graphql", "gql", "proto", "thrift", "sol",
            "tf", "tfvars", "hcl", "nix", "bzl", "cmake", "mk", "mak",
            // Everything else
            "f", "f90", "f95", "f03", "for", "pas", "ada", "adb", "ads", "cob", "cbl",
            "hx", "gd", "ino", "qml", "vim", "diff", "patch",
        ]
    )

    static let config = FileCategory(
        id: "config",
        name: "Config & Structured Text",
        symbol: "curlybraces",
        group: .codeAndText,
        summary: "JSON, YAML, TOML, XML, env files, lockfiles and logs.",
        extensions: [
            "json", "jsonc", "json5", "jsonl", "ndjson", "geojson",
            "yaml", "yml", "toml", "ini", "cfg", "conf", "config", "properties", "env",
            "xml", "xsd", "xsl", "xslt", "dtd", "csproj", "fsproj", "vcxproj",
            "lock", "log",
        ]
    )

    static let text = FileCategory(
        id: "text",
        name: "Plain Text & Markdown",
        symbol: "doc.plaintext",
        group: .codeAndText,
        summary: "Notes, Markdown, reStructuredText, AsciiDoc, Org and LaTeX.",
        extensions: [
            "txt", "text", "md", "markdown", "mdown", "mkd", "mkdn", "mdx", "rmd", "qmd",
            "rst", "adoc", "asciidoc", "org", "textile", "nfo",
            "tex", "ltx", "bib", "sty", "cls",
        ]
    )
}
