extension Catalog {
    static let media: [FileCategory] = [audio, video, images, cameraRaw]

    static let audio = FileCategory(
        id: "audio",
        name: "Audio",
        symbol: "waveform",
        group: .media,
        summary: "Music, recordings, lossless formats and MIDI.",
        extensions: [
            "mp3", "m4a", "m4b", "aac", "wav", "aif", "aiff", "aifc", "flac", "ogg", "oga", "opus",
            "wma", "ape", "wv", "mka", "caf", "mid", "midi", "amr", "au", "snd", "dsf", "dff", "ac3",
        ]
    )

    static let video = FileCategory(
        id: "video",
        name: "Video",
        symbol: "film",
        group: .media,
        summary: "Movies and clips. .ts video is listed under Source Code as TypeScript.",
        extensions: [
            "mp4", "m4v", "mov", "qt", "mkv", "avi", "wmv", "webm", "flv", "f4v", "mpg", "mpeg", "m2v",
            "m2ts", "mts", "vob", "3gp", "3g2", "ogv", "divx", "asf", "rm", "rmvb", "mxf", "dv",
        ]
    )

    static let images = FileCategory(
        id: "images",
        name: "Images",
        symbol: "photo",
        group: .media,
        summary: "Photos, screenshots, web images, icons and SVG.",
        extensions: [
            "png", "jpg", "jpeg", "jpe", "jfif", "gif", "bmp", "tif", "tiff", "heic", "heif",
            "webp", "avif", "jxl", "ico", "icns", "svg", "tga", "exr", "hdr",
        ]
    )

    static let cameraRaw = FileCategory(
        id: "camera-raw",
        name: "Camera RAW",
        symbol: "camera.aperture",
        group: .media,
        summary: "RAW files from Canon, Nikon, Sony, Fujifilm, Olympus, Panasonic and others.",
        extensions: [
            "dng", "cr2", "cr3", "crw", "nef", "nrw", "arw", "srf", "sr2", "orf", "rw2", "raf",
            "pef", "srw", "x3f", "3fr", "fff", "iiq", "rwl", "mos", "erf", "kdc", "mrw", "dcr",
        ]
    )
}
