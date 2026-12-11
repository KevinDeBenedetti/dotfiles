#!/usr/bin/env swift
//
// gen-terminal-profiles.swift — write the Terminal.app profiles of
// config/terminal/ (Catppuccin Latte and Mocha, JetBrains Mono Nerd Font).
//
// Usage (macOS, from the repository root):
//   swift scripts/gen-terminal-profiles.swift
//
// Terminal.app keeps each colour and the font as an archived NSColor / NSFont,
// which only AppKit can write: the profiles are generated here and committed,
// so the install (os/helpers/terminal.sh) needs no Swift. Re-run it after a
// change below and commit the .terminal files it rewrites.
//
// The palettes are Catppuccin's (https://catppuccin.com/palette), as the
// Ghostty themes the repository used before carry them. They are archived in
// sRGB: a calibrated (Generic RGB) colour would shift every hex value. The
// selection is surface2 (palette 8), as Catppuccin's own Terminal.app port
// has it: Terminal.app cannot swap the text colour of a selection.

import AppKit

let fontName = "JetBrainsMonoNFM-Regular"  // the Mono variant: icons one cell wide
let fontSize: CGFloat = 14

struct Palette {
  let name: String
  let file: String
  let ansi: [String]  // the 16 ANSI colours, black to bright white
  let background: String
  let foreground: String
  let cursor: String
}

let palettes = [
  Palette(
    name: "Catppuccin Latte", file: "catppuccin-latte.terminal",
    ansi: [
      "#bcc0cc", "#d20f39", "#40a02b", "#df8e1d", "#1e66f5", "#ea76cb", "#179299", "#5c5f77",
      "#acb0be", "#e7103f", "#46b02f", "#e49931", "#3878f6", "#ef95d7", "#19a1a8", "#6c6f85",
    ],
    background: "#eff1f5", foreground: "#4c4f69", cursor: "#dc8a78"),
  Palette(
    name: "Catppuccin Mocha", file: "catppuccin-mocha.terminal",
    ansi: [
      "#45475a", "#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5", "#bac2de",
      "#585b70", "#f7aec2", "#c2ecbf", "#fcd682", "#aeccfc", "#f398da", "#b1eae1", "#a6adc8",
    ],
    background: "#1e1e2e", foreground: "#cdd6f4", cursor: "#f5e0dc"),
]

let ansiKeys = [
  "ANSIBlackColor", "ANSIRedColor", "ANSIGreenColor", "ANSIYellowColor",
  "ANSIBlueColor", "ANSIMagentaColor", "ANSICyanColor", "ANSIWhiteColor",
  "ANSIBrightBlackColor", "ANSIBrightRedColor", "ANSIBrightGreenColor", "ANSIBrightYellowColor",
  "ANSIBrightBlueColor", "ANSIBrightMagentaColor", "ANSIBrightCyanColor", "ANSIBrightWhiteColor",
]

func fail(_ message: String) -> Never {
  FileHandle.standardError.write("gen-terminal-profiles: \(message)\n".data(using: .utf8)!)
  exit(1)
}

func color(_ hex: String) -> NSColor {
  guard hex.count == 7, let v = UInt32(hex.dropFirst(), radix: 16) else { fail("bad colour \(hex)") }
  return NSColor(
    srgbRed: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255,
    blue: CGFloat(v & 0xff) / 255, alpha: 1)
}

func hex(_ c: NSColor) -> String {
  guard let s = c.usingColorSpace(.sRGB) else { return "?" }
  return String(
    format: "#%02x%02x%02x", Int((s.redComponent * 255).rounded()),
    Int((s.greenComponent * 255).rounded()), Int((s.blueComponent * 255).rounded()))
}

func archive(_ object: NSObject) -> Data {
  do {
    return try NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: false)
  } catch { fail("cannot archive \(object): \(error)") }
}

// An NSFont archive holds the font's name and size, nothing of the font file:
// written from this stand-in, it needs no font installed here. The keys and
// the flags are those AppKit and Terminal.app write for an NSFont.
final class FontReference: NSObject, NSCoding {
  let name: String
  let size: CGFloat
  init(name: String, size: CGFloat) {
    self.name = name
    self.size = size
  }
  required init?(coder: NSCoder) { nil }
  func encode(with coder: NSCoder) {
    coder.encode(name, forKey: "NSName")
    coder.encode(Double(size), forKey: "NSSize")
    coder.encode(Int32(16), forKey: "NSfFlags")
  }
}

func archiveFont(name: String, size: CGFloat) -> Data {
  let archiver = NSKeyedArchiver(requiringSecureCoding: false)
  archiver.setClassName("NSFont", for: FontReference.self)
  archiver.encode(FontReference(name: name, size: size), forKey: NSKeyedArchiveRootObjectKey)
  archiver.finishEncoding()
  return archiver.encodedData
}

// The name and size of an NSFont archive, read from its plist.
func archivedFont(_ data: Data) -> (name: String, size: Double)? {
  guard
    let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
    let objects = plist["$objects"] as? [Any],
    let root = objects.compactMap({ $0 as? [String: Any] }).first(where: { $0["NSSize"] != nil }),
    let size = (root["NSSize"] as? NSNumber)?.doubleValue,
    let name = objects.compactMap({ $0 as? String }).first(where: { $0 != "$null" }),
    objects.contains(where: { ($0 as? [String: Any])?["$classname"] as? String == "NSFont" })
  else { return nil }
  return (name, size)
}

// The colours each profile holds, by key, as hex.
func colours(_ p: Palette) -> [String: String] {
  var c = Dictionary(uniqueKeysWithValues: zip(ansiKeys, p.ansi))
  c["BackgroundColor"] = p.background
  c["TextColor"] = p.foreground
  c["TextBoldColor"] = p.foreground
  c["CursorColor"] = p.cursor
  c["SelectionColor"] = p.ansi[8]
  return c
}

// The profiles name the font; Terminal.app falls back to its default font
// where it is missing. Say so, but write them: they are meant for other Macs.
if NSFont(name: fontName, size: fontSize) == nil {
  print("warning: \(fontName) is not installed here (brew install --cask font-jetbrains-mono-nerd-font)")
}

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let dir = root.appendingPathComponent("config/terminal")

for p in palettes {
  guard p.ansi.count == 16 else { fail("\(p.name) needs 16 ANSI colours") }
  // Only keys the Terminal.app profiles of macOS carry, at their version.
  var profile: [String: Any] = [
    "name": p.name,
    "type": "Window Settings",
    "ProfileCurrentVersion": 2.09,
    "Font": archiveFont(name: fontName, size: fontSize),
    "FontAntialias": true,
  ]
  for (key, value) in colours(p) { profile[key] = archive(color(value)) }

  let url = dir.appendingPathComponent(p.file)
  do {
    let data = try PropertyListSerialization.data(fromPropertyList: profile, format: .xml, options: 0)
    try data.write(to: url)
  } catch { fail("cannot write \(url.path): \(error)") }

  // Round trip: read the file back and check every colour and the font.
  guard let read = NSDictionary(contentsOf: url) else { fail("cannot read back \(url.path)") }
  for (key, want) in colours(p) {
    guard let data = read[key] as? Data,
      let c = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: data),
      hex(c) == want
    else { fail("\(p.file): \(key) does not read back as \(want)") }
  }
  guard let data = read["Font"] as? Data, let f = archivedFont(data),
    f.name == fontName, f.size == Double(fontSize)
  else { fail("\(p.file): the font does not read back as \(fontName) \(fontSize)") }

  print("wrote \(url.path)")
}
