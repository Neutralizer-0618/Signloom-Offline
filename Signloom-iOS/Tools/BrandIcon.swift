// Run from the project root on macOS. This reproduces the native BrandMark curves.
// The generated, full-bleed RGB icon is already included in the Xcode project.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let dim=1024
let space=CGColorSpace(name:CGColorSpace.sRGB)!
let context=CGContext(data:nil,width:dim,height:dim,bitsPerComponent:8,bytesPerRow:dim*4,
                      space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
let size=CGFloat(dim)
func color(_ r:Int,_ g:Int,_ b:Int)->CGColor {
    CGColor(colorSpace:space,components:[CGFloat(r)/255,CGFloat(g)/255,CGFloat(b)/255,1])!
}
func wash(_ colors:[CGColor], _ from:CGPoint, _ to:CGPoint) {
    let gradient=CGGradient(colorsSpace:space,colors:colors as CFArray,locations:nil)!
    context.drawLinearGradient(gradient,start:from,end:to,options:[.drawsAfterEndLocation,.drawsBeforeStartLocation])
}
context.translateBy(x:0,y:size)
context.scaleBy(x:size/36,y:-size/36)
wash([color(34,108,89),color(17,81,66),color(9,54,47)],.init(x:6,y:0),.init(x:29,y:37))
context.translateBy(x:18,y:18)
context.scaleBy(x:1.10,y:1.10)
context.translateBy(x:-17.1,y:-18.4)
let mark=CGMutablePath()
mark.move(to:.init(x:8,y:20))
mark.addQuadCurve(to:.init(x:16,y:10),control:.init(x:16,y:18))
mark.move(to:.init(x:9,y:25))
mark.addQuadCurve(to:.init(x:21,y:8),control:.init(x:21,y:22))
mark.move(to:.init(x:15,y:28))
mark.addQuadCurve(to:.init(x:26,y:12),control:.init(x:26,y:23))
mark.move(to:.init(x:8,y:14))
mark.addLine(to:.init(x:8,y:12))
context.addPath(mark)
context.setLineWidth(2.5)
context.setLineCap(.round)
context.replacePathWithStrokedPath()
context.clip()
wash([color(240,252,211),color(213,241,166),color(176,230,166)],.init(x:6,y:8),.init(x:26,y:29))
let file=URL(fileURLWithPath:"Signloom/Assets.xcassets/AppIcon.appiconset/Signloom.png")
let output=CGImageDestinationCreateWithURL(file as CFURL,UTType.png.identifier as CFString,1,nil)!
CGImageDestinationAddImage(output,context.makeImage()!,nil)
precondition(CGImageDestinationFinalize(output))
