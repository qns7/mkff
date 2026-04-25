import Foundation

// MARK: - Media Key Constants

/// NX_KEYTYPE values from IOKit/hidsystem/ev_keymap.h
enum MediaKeyCode: Int32 {
    case play     = 16  // NX_KEYTYPE_PLAY
    case fast     = 19  // NX_KEYTYPE_FAST
    case rewind   = 20  // NX_KEYTYPE_REWIND
    case next     = 17  // NX_KEYTYPE_NEXT
    case previous = 18  // NX_KEYTYPE_PREVIOUS
}

// MARK: - Media Key Event

struct MediaKeyEvent {
    let keyCode: MediaKeyCode
    let isPressed: Bool
}

// MARK: - System Event Constants

let kMediaKeyEventSubtype: Int16 = 8
let NX_SYSDEFINED: Int32 = 14
