import AppKit

/// A complete in-memory snapshot of NSPasteboard.general at a point in time.
///
/// Used to save → mutate → restore the system clipboard around a synthetic
/// paste, so the user's original clipboard content is preserved.
struct ClipboardSnapshot {
    struct ItemSnapshot {
        let typeDataMap: [NSPasteboard.PasteboardType: Data]
        let typeStringMap: [NSPasteboard.PasteboardType: String]
    }

    let items: [ItemSnapshot]
    let originalChangeCount: Int

    /// Captures every type + data for every NSPasteboardItem currently on the pasteboard.
    static func capture(from pasteboard: NSPasteboard = .general) -> ClipboardSnapshot {
        let originalChangeCount = pasteboard.changeCount
        let rawItems = pasteboard.pasteboardItems ?? []

        var snapshotItems: [ItemSnapshot] = []
        for item in rawItems {
            var dataMap: [NSPasteboard.PasteboardType: Data] = [:]
            var stringMap: [NSPasteboard.PasteboardType: String] = [:]
            for type in item.types {
                if let data = item.data(forType: type) {
                    dataMap[type] = data
                }
                if let str = item.string(forType: type) {
                    stringMap[type] = str
                }
            }
            snapshotItems.append(ItemSnapshot(typeDataMap: dataMap, typeStringMap: stringMap))
        }

        return ClipboardSnapshot(items: snapshotItems, originalChangeCount: originalChangeCount)
    }

    /// Writes the snapshot back to the pasteboard.
    ///
    /// If `onlyIfChangeCountIs` is supplied and the pasteboard's current
    /// changeCount doesn't match, the restore is skipped — this protects
    /// against clobbering user activity that happened during the paste window.
    func restore(
        to pasteboard: NSPasteboard = .general,
        onlyIfChangeCountIs expected: Int? = nil
    ) {
        if let expected, pasteboard.changeCount != expected {
            NSLog("Plainly: skipping restore — pasteboard changed externally " +
                  "(expected \(expected), got \(pasteboard.changeCount))")
            return
        }

        pasteboard.clearContents()

        let nsItems: [NSPasteboardItem] = items.map { snap in
            let pbItem = NSPasteboardItem()
            for (type, data) in snap.typeDataMap {
                pbItem.setData(data, forType: type)
            }
            return pbItem
        }
        pasteboard.writeObjects(nsItems)
    }
}
