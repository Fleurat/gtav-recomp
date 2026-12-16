// flatten_icon.swift <in.png> <out.png> <red> <green> <blue>
// Draws the image, slightly inset, on an opaque 1024x1024 square.
import CoreGraphics
import Foundation
import ImageIO

let a = CommandLine.arguments
let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil)!
let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(CGColor(red: Double(a[3])!, green: Double(a[4])!, blue: Double(a[5])!, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
ctx.interpolationQuality = .high
ctx.draw(img, in: CGRect(x: 26, y: 26, width: 972, height: 972))
let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
exit(CGImageDestinationFinalize(out) ? 0 : 1)
