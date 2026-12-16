// Run from the game root with swift marketing/tools/make-teaser.swift [output.mp4].
// Requires macOS and FFmpeg with libx264 and AAC. All sources are local.
import Foundation
import CoreGraphics
import CoreText
import ImageIO

let files = FileManager.default
let root = URL(fileURLWithPath: files.currentDirectoryPath)
let tmp = files.temporaryDirectory.appendingPathComponent("neon-teaser-" + UUID().uuidString)
try files.createDirectory(at: tmp, withIntermediateDirectories: true)
defer { try? files.removeItem(at: tmp) }
let typeface = CGFont(CGDataProvider(url: root.appendingPathComponent("fonts/Tiny5.ttf") as CFURL)!)!
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let fps = 30, tempo = 92.0
func frame(_ beat: Double) -> Int { Int((beat * 60 / tempo * Double(fps)).rounded()) }
let danceStart = frame(32), danceLength = 4*fps
let duration = Double(frame(37) + danceLength) / Double(fps)
let output = CommandLine.arguments.dropFirst().first ?? "marketing/public/assets/teaser.mp4"

func ffmpeg(_ args:[String]) throws {
    let encoder=Process()
    encoder.executableURL=URL(fileURLWithPath:"/usr/bin/env")
    encoder.arguments=["ffmpeg","-nostdin","-v","warning","-y"] + args
    try encoder.run()
    encoder.waitUntilExit()
    precondition(encoder.terminationStatus==0)
}

// Use the pristine capture when available. A checkout without the ignored
// build directory can reconstruct all 64 frames from the published demo.
let directory = ProcessInfo.processInfo.environment["NH_SHUFFLE_FRAMES"] ?? ".build/check/shuffle"
var capture = URL(fileURLWithPath:directory, isDirectory:true)
func danceFrame(_ index:Int) -> URL {
    capture.appendingPathComponent(String(format:"frame-%02d.png",index))
}
if !(0..<64).allSatisfy({ files.fileExists(atPath:danceFrame($0).path) }) {
    capture=tmp
    try ffmpeg(["-i","documentation/shuffle.mp4","-an","-vf","scale=480:270:flags=neighbor",
                "-frames:v","64","-start_number","0",tmp.path+"/frame-%02d.png"])
}

func color(_ rgb: Int) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat(rgb >> 16)/255,
        CGFloat(rgb >> 8 & 255)/255, CGFloat(rgb & 255)/255, 1])!
}

// Two purpose-drawn intertitles. Tiny5's cap height is five pixels on its
// eight-pixel grid. Match the resolution of the captured GameMaker surface.
func card(_ end: Bool, _ age: Int, _ output: URL) {
    let c = CGContext(data:nil,width:480,height:270,bitsPerComponent:8,bytesPerRow:480*4,
        space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setShouldAntialias(false)
    c.setShouldSmoothFonts(false)
    let night=0x11132b, dusk=0x211d40, violet=0x473554, shadow=0x773950
    let cream=0xfff0cd, gold=0xffbd64, mint=0x7be8ce, coral=0xf27167
    func rect(_ x: Int,_ y: Int,_ w: Int,_ h: Int,_ col: Int) {
        c.setFillColor(color(col))
        c.fill(CGRect(x:x,y:270-y-h,width:w,height:h))
    }
    func diamond(_ x:Int,_ y:Int,_ r:Int,_ col:Int) {
        for i in -r...r { rect(x-r+abs(i),y+i,2*(r-abs(i))+1,1,col) }
    }
    func label(_ str:String,_ baseline:Int,_ size:Int,_ col:Int, dx:Int=0) {
        let font = CTFontCreateWithGraphicsFont(typeface,CGFloat(size),nil,nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string:str,attributes:[
            NSAttributedString.Key(kCTFontAttributeName as String):font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String):color(col)
        ]))
        let w = CTLineGetTypographicBounds(line,nil,nil,nil)
        c.textPosition = CGPoint(x:CGFloat(Int((480-w)/2)+dx),y:CGFloat(270-baseline))
        CTLineDraw(line,c)
    }
    rect(0,0,480,270,night)
    // Twilight port silhouette and reflections. Only the signal lamps, train
    // and short highlights on the water move. The gameplay frames stay intact.
    for i in 0..<48 {
        let h = 6 + (i*23+i*i*7)%30
        rect(i*10,226-h,11,h,dusk)
    }
    rect(0,222,480,48,dusk)
    for i in 0..<28 {
        let h = 8 + (i*7+i*i*13)%24
        let x=i*19-17
        rect(x,228-h,20,h,night)
        if i%5==0 { rect(x+12,215-h,2,14,night);rect(x+12,214-h,2,2,coral) }
        for j in 0..<5 where (j+i*3)%4==1 || (i+j*2)%5==1 {
            let p=x+2+3*j, lit = (i+j)%3==0 ? 0x488e93 : 0xbc6358
            rect(p,233-h,2,3,lit)
            for v in 0..<3 {
                let yy = 230 + (5*i+v*11)%30
                let drift = (age/6+i+v)%4
                rect(p-2+drift,yy,2+v,1,v == 0 ? lit : violet)
            }
        }
    }
    for i in 0..<50 {
        let x=(i*149+29)%472 + 4, y=12+((i*7+i*i*11)%51)
        if x>177 && x<303 && y>45 { continue }
        rect(x,y,1,1,(age/8+i)%7 == 0 ? gold : violet)
    }
    for side in [-1,1] {
        let x=240+side*179
        rect(x-1,147,3,80,night);rect(x,149,1,48,violet)
        rect(x-9,148,19,2,shadow);rect(x-5,153,11,1,violet)
        rect(x-1,141,3,6,violet); rect(x,140,1,1,coral)
        for i in 0..<67 {
            let y = 151 + Int(13*sin(Double(i)*0.021))
            rect(x+side*i,y,1,1,violet)
        }
    }
    let stops = 8
    let train = min(7,max(0,(age-3)/8))
    // A schematic transit line, with a pulse that travels between stops.
    let lineY = end ? 75 : 92
    rect(135,lineY,211,1,violet)
    rect(135,lineY,min(210,max(0,(age-3)*30/8)),1,mint)
    for i in 0..<stops {
        let x=135+i*30
        diamond(x,lineY,4,i==train ? gold : (i<train ? mint : violet))
        diamond(x,lineY,2,i==train ? cream : night)
    }
    if end {
        label("NEON HARBOR",134,48,shadow,dx:2)
        label("NEON HARBOR",130,48,cream)
        label("In development for Mac",163,16,mint)
    } else {
        label("One more stop?",150,32,shadow,dx:1)
        label("One more stop?",148,32,cream)
    }
    let dst=CGImageDestinationCreateWithURL(output as CFURL, "public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(dst,c.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(dst))
}

let cuts:[(Double, String)] = [
    (0,"Iris-street"),(4,"Iris-ramen"),(8,"line"),
    (12,"Juniper-split"),(14,"Juniper-market"),(16,"Tour-line2"),
    (18,"Doors-arcade"),(19,"Doors-laundry"),(20,"Doors-greenhouse"),
    (22,"Tour-line7"),(24,"Juniper-harbor"),(27,"Sol-relay"),
    (29,"Juniper-upstairs"),(32,"end")
]
for (i, cut) in cuts.enumerated() {
    let next = i+1 < cuts.count ? cuts[i+1].0 : 37.0
    for f in frame(cut.0)..<frame(next) {
        let index = f < danceStart ? f : f+danceLength
        let dest=tmp.appendingPathComponent(String(format:"%04d.png",index))
        if cut.1=="line" || cut.1=="end" {
            card(cut.1=="end",f-frame(cut.0),dest)
        } else {
            let source=root.appendingPathComponent("documentation/screenshots/nh-"+cut.1+".png")
            precondition(files.fileExists(atPath:source.path),source.path)
            try files.createSymbolicLink(at:dest,withDestinationURL:source)
        }
    }
}

// The friends reunite upstairs, dance under the station lights, then the
// title lands on the returning piano. Repeat whole source frames at 30 fps.
for i in 0..<danceLength {
    let dest=tmp.appendingPathComponent(String(format:"%04d.png",danceStart+i))
    try files.createSymbolicLink(at:dest,withDestinationURL:danceFrame(i*16/fps))
}

var args=["-framerate",String(fps),"-i",tmp.path+"/%04d.png","-i","audio/mu_station.ogg"]
let at=Double(danceStart)/Double(fps)
// Keep both tempos intact. The station score resumes on its next downbeat.
var chain=[
    "[1:a]asplit=2[head][tail]",
    "[head]atrim=end=\(at),asetpts=PTS-STARTPTS,afade=t=out:st=\(at-0.16):d=0.16,apad=pad_dur=4[before]",
    "[tail]atrim=start=\(at):end=\(duration-4),asetpts=PTS-STARTPTS,afade=t=in:d=0.04[after]",
    "[before][after]concat=n=2:v=0:a=1,volume=0.9,afade=t=out:st=\(duration-2.2):d=2.2[piano]"
]
let sounds:[(String,Double,Double,Double)] = [
    // Source, entrance beat, length in seconds, gain.
    ("am_rain.ogg",0,3.3,0.28),("fx_chat.wav",0.22,0.74,0.54),
    ("fx_cook.wav",4.15,1.64,0.27),("fx_train.wav",10.35,3.08,0.38),
    ("am_market.ogg",14,2.55,0.23),("fx_emote.wav",17.9,0.95,0.37),
    ("fx_bird.wav",20.1,0.50,0.32),("am_port.ogg",23,2.65,0.43),
    ("fx_join.wav",27,1.07,0.61),("fx_shuffle.wav",32,4,1.10),("fx_coin.wav",32,0.86,0.35)
]
for (i,s) in sounds.enumerated() {
    args += ["-i","audio/"+s.0]
    let seconds = s.1 < 32 ? 60*s.1/tempo : at + (s.0=="fx_shuffle.wav" ? 0 : 4)
    let delay=Int((1000*seconds).rounded())
    let fade = s.0=="fx_shuffle.wav" ? 0.04 : min(0.4, s.2 * 0.24)
    chain.append("[\(i+2):a]atrim=duration=\(s.2),asetpts=PTS-STARTPTS,volume=\(s.3),afade=t=out:st=\(s.2-fade):d=\(fade),adelay=\(delay):all=1[a\(i)]")
}
let tracks = sounds.indices.map { "[a\($0)]" }.joined()
chain.append("[piano]"+tracks+"amix=inputs=\(sounds.count+1):normalize=0:duration=first,alimiter=limit=0.9:level=false:latency=1[mix]")
args += ["-filter_complex",chain.joined(separator:";"),"-map","0:v","-map","[mix]",
    "-vf","scale=1920:1080:flags=neighbor:out_color_matrix=bt709,format=yuv420p,setsar=1",
    "-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",
    "-c:v","libx264","-preset","fast","-crf","16","-tune","stillimage",
    "-profile:v","high","-level","4.0","-g","90","-c:a","aac","-b:a","192k",
    "-movflags","+faststart","-metadata","title=Neon Harbor | One More Stop",
    "-metadata","comment=Game captures with The 8:05 and Citrus Shuffle from Neon Harbor.",output]
try ffmpeg(args)
