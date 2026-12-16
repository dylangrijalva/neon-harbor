#!/bin/bash
# Assemble the native host / join launcher from the latest compiled Mac VM and
# release server. No GameMaker executable or licensed runtime is redistributed.
set -euo pipefail
cd "$(dirname "$0")/.."
game="dist/NeonHarbor.vm.zip"
server="server-rs/target/release/harbor-server"
[[ -s "$game" ]] || bash tools/build.sh
if [[ ! -x "$server" ]]; then
  PATH="$HOME/.cargo/bin:$PATH" cargo build --manifest-path server-rs/Cargo.toml --locked --release
fi
mkdir -p dist
stage="$(mktemp -d "$PWD/dist/.harbor-bundle.XXXXXX")"
target="$PWD/dist/Neon Harbor.app"
bundle="$stage/Neon Harbor.app"
cleanup() {
  if [[ -d "$stage/previous.app" && ! -e "$target" ]]; then
    mv "$stage/previous.app" "$target"
  fi
  rm -rf "$stage"
}
trap cleanup EXIT
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources" "$stage/Harbor.iconset"
resources="$bundle/Contents/Resources"
cp "$game" "$server" art/quay6.png art/interface.png "$resources/"
mv "$resources/quay6.png" "$resources/station.png"
swiftc -swift-version 5 -O -target "$(uname -m)-apple-macosx13.0" tools/Harbor.swift \
  -o "$bundle/Contents/MacOS/NeonHarbor"

# Original pixel icon, a front-facing amber rail car under a station arch.
# Bitmap rendering only. The launcher is never opened during packaging.
HARBOR_ICONSET="$stage/Harbor.iconset" swift - <<'SWIFT'
import Foundation
import CoreGraphics
import ImageIO

let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["HARBOR_ICONSET"]!)
for base in [16,32,128,256,512] {
    for scale in [1,2] {
        let side = base*scale
        let g = CGContext(data:nil, width:side, height:side, bitsPerComponent:8, bytesPerRow:side*4,
                          space:CGColorSpaceCreateDeviceRGB(), bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        g.scaleBy(x:CGFloat(side)/32, y:CGFloat(side)/32)
        g.translateBy(x:0,y:32)
        g.scaleBy(x:1,y:-1)
        func set(_ hex:Int) {
            g.setFillColor(red:CGFloat(hex>>16)/255, green:CGFloat(hex>>8 & 255)/255,
                           blue:CGFloat(hex & 255)/255,alpha:1)
        }
        func box(_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ hex:Int) {
            set(hex)
            g.fill(CGRect(x:x,y:y,width:w,height:h))
        }
        g.setShouldAntialias(false)
        set(0x1a113e)
        g.addPath(CGPath(roundedRect:CGRect(x:2,y:2,width:28,height:28),cornerWidth:6,cornerHeight:6,transform:nil))
        g.fillPath()
        let ink=0x1a113e, teal=0x308089, glow=0x86e3b6, amber=0xfdb427, cream=0xfff6cb
        box(5,10,22,14,teal);box(7,7,18,18,teal);box(10,5,12,3,teal)
        box(8,9,16,17,ink);box(10,7,12,2,ink)
        box(9,11,14,12,0xcd4b35);box(10,10,12,12,amber)
        box(12,8,8,3,amber);box(14,8,4,2,cream)
        box(10,12,12,6,ink);box(11,13,4,4,teal);box(17,13,4,4,teal)
        for x in [11,17] { box(x,13,4,1,glow);box(x,14,1,2,0x4db3e3) }
        for x in [6,25] { box(x,12,1,9,glow) }
        for x in [10,20] { box(x,19,2,2,cream) }
        box(13,20,6,1,0xe1682f);box(11,23,10,1,cream)
        for i in 0...2 {
            box(11-i,24+i,2,1,0xfca055)
            box(19+i,24+i,2,1,0xfca055)
        }
        // Brass clock above the driver's window and twin route markers.
        box(10,4,12,4,ink);box(12,3,8,5,ink)
        box(13,4,6,3,amber);box(14,3,4,5,amber)
        box(14,4,4,3,cream);box(15,4,1,2,ink);box(16,5,1,1,ink)
        for x in [6,24] {
            box(x,12,2,8,0x235755);box(x,12,2,3,amber);box(x,16,1,2,glow)
        }
        let suffix = scale==2 ? "@2x" : ""
        let url=directory.appendingPathComponent("icon_\(base)x\(base)\(suffix).png")
        let file=CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
        CGImageDestinationAddImage(file,g.makeImage()!,nil)
        precondition(CGImageDestinationFinalize(file))
    }
}
SWIFT
iconutil -c icns "$stage/Harbor.iconset" -o "$resources/Harbor.icns"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
 <key>CFBundleName</key><string>Neon Harbor</string>
 <key>CFBundleDisplayName</key><string>Neon Harbor</string>
 <key>CFBundleIdentifier</key><string>games.neonharbor.launcher</string>
 <key>CFBundleExecutable</key><string>NeonHarbor</string>
 <key>CFBundleIconFile</key><string>Harbor.icns</string>
 <key>CFBundlePackageType</key><string>APPL</string>
 <key>CFBundleShortVersionString</key><string>1.0</string>
 <key>CFBundleVersion</key><string>1</string>
 <key>LSMinimumSystemVersion</key><string>13.0</string>
 <key>NSHighResolutionCapable</key><true/>
 <key>NSPrincipalClass</key><string>NSApplication</string>
 <key>NSLocalNetworkUsageDescription</key><string>Host a game or join friends on your local network.</string>
 <key>NSMicrophoneUsageDescription</key><string>Send your voice to nearby players only when you enable push-to-talk.</string>
</dict>
</plist>
PLIST
plutil -lint "$bundle/Contents/Info.plist"
unzip -tq "$resources/NeonHarbor.vm.zip"
codesign --force --sign - "$bundle"
codesign --verify --strict --deep "$bundle"
if [[ -e "$target" ]]; then
  if [[ "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist")" != games.neonharbor.launcher ]]; then
    echo "A different application exists at $target. Preserve it before packaging." >&2
    exit 1
  fi
  mv "$target" "$stage/previous.app"
fi
mv "$bundle" "$target"
printf 'Built %s\n' "$target"
