extension Catalog {
    static let other: [FileCategory] = [web, archives]

    static let web = FileCategory(
        id: "web",
        name: "Web Pages",
        symbol: "globe",
        group: .other,
        summary: "HTML files you open from Finder. Links you click are set in System Settings.",
        extensions: ["html", "htm", "xhtml", "xht", "shtml", "mhtml", "mht"]
    )

    static let archives = FileCategory(
        id: "archives",
        name: "Archives",
        symbol: "archivebox",
        group: .other,
        summary: "Zip, tar, gzip, 7-Zip, RAR and other compressed files.",
        extensions: [
            "zip", "tar", "gz", "tgz", "bz2", "tbz", "tbz2", "xz", "txz", "7z", "rar", "zst", "tzst",
            "lz", "lzma", "lz4", "z", "cab", "cpio", "sit", "sitx",
        ]
    )
}
