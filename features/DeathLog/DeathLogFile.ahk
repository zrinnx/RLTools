DLFileData(file) {
    item := 0, data := 0
    iid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{43826d1e-e718-42ee-bc55-a1e261c37bfe}", "ptr", iid)
    if DllCall("shell32\SHCreateItemFromParsingName", "wstr", file, "ptr", 0, "ptr", iid, "ptr*", &item) || !item
        return 0
    bhid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{B8C0BD9F-ED24-455C-83E6-D5390C4FE8C4}", "ptr", bhid)
    did := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{0000010e-0000-0000-C000-000000000046}", "ptr", did)
    try ComCall(3, item, "ptr", 0, "ptr", bhid, "ptr", did, "ptr*", &data)
    ObjRelease(item)
    return data
}
DLCopyFile(file) {
    DllCall("ole32\OleInitialize", "ptr", 0)
    if data := DLFileData(file)
        DllCall("ole32\OleSetClipboard", "ptr", data), DllCall("ole32\OleFlushClipboard"), ObjRelease(data)
}
