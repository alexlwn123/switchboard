extension Catalog {
    static let documents: [FileCategory] = [spreadsheets, wordProcessing, presentations, pdf, ebooks, databases]

    static let spreadsheets = FileCategory(
        id: "spreadsheets",
        name: "Spreadsheets & CSV",
        symbol: "tablecells",
        group: .documents,
        summary: "Excel, Numbers, OpenDocument sheets and delimited text.",
        extensions: [
            "csv", "tsv", "tab", "xls", "xlsx", "xlsm", "xlsb", "xlt", "xltx", "xltm",
            "ods", "fods", "numbers",
        ]
    )

    static let wordProcessing = FileCategory(
        id: "word-processing",
        name: "Word Processing",
        symbol: "doc.richtext",
        group: .documents,
        summary: "Word, Pages, OpenDocument text and RTF.",
        extensions: ["doc", "docx", "docm", "dotx", "dotm", "odt", "fodt", "rtf", "pages"]
    )

    static let presentations = FileCategory(
        id: "presentations",
        name: "Presentations",
        symbol: "play.rectangle",
        group: .documents,
        summary: "PowerPoint, Keynote and OpenDocument slides.",
        extensions: ["ppt", "pptx", "pptm", "pps", "ppsx", "potx", "odp", "fodp", "key"]
    )

    static let pdf = FileCategory(
        id: "pdf",
        name: "PDF & PostScript",
        symbol: "doc.text.magnifyingglass",
        group: .documents,
        summary: "PDF documents and PostScript files.",
        extensions: ["pdf", "ps", "eps"]
    )

    static let ebooks = FileCategory(
        id: "ebooks",
        name: "eBooks & Comics",
        symbol: "book",
        group: .documents,
        summary: "EPUB, Kindle formats, DjVu and comic archives.",
        extensions: ["epub", "mobi", "azw", "azw3", "fb2", "djvu", "cbz", "cbr", "cb7", "ibooks"]
    )

    static let databases = FileCategory(
        id: "databases",
        name: "Databases",
        symbol: "cylinder.split.1x2",
        group: .documents,
        summary: "SQLite and DuckDB database files.",
        extensions: ["sqlite", "sqlite3", "db", "db3", "s3db", "sl3", "duckdb"]
    )
}
