// Gives an iOS app a dark launch screen: the app's own background color with
// its icon (rounded, 88pt) centered, and the same background behind the Flutter
// view until its first frame. Without it iOS shows the template's white
// storyboard for as long as the app takes to start.
//
// Run once per app, and again after `flutter create`. The background is
// RRGGBB hex of the color the app paints first; omitted, EColors.background.
//   swift Flutter/ethan_ui/scripts/install_ios_dark_launch_screen.swift Flutter/books/ios
//   swift Flutter/ethan_ui/scripts/install_ios_dark_launch_screen.swift Flutter/viant/apps/viant_ios/ios 000000
//
// Idempotent. Replaces the template LaunchImage imageset with LaunchIcon.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let launchIconPoints = 88
let appIconCornerRadiusFraction = 0.2237

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("error: \(message)\n".utf8))
  exit(1)
}

func renderRoundedIcon(from sourceUrl: URL, pixels: Int, to destinationUrl: URL) {
  guard let source = CGImageSourceCreateWithURL(sourceUrl as CFURL, nil),
    let sourceImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
  else { fail("cannot read \(sourceUrl.path)") }
  guard
    let context = CGContext(
      data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
  else { fail("cannot create bitmap context") }
  let bounds = CGRect(x: 0, y: 0, width: pixels, height: pixels)
  let radius = Double(pixels) * appIconCornerRadiusFraction
  context.addPath(CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil))
  context.clip()
  context.interpolationQuality = .high
  context.draw(sourceImage, in: bounds)
  guard let rendered = context.makeImage(),
    let destination = CGImageDestinationCreateWithURL(
      destinationUrl as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { fail("cannot write \(destinationUrl.path)") }
  CGImageDestinationAddImage(destination, rendered, nil)
  guard CGImageDestinationFinalize(destination) else { fail("cannot finalize \(destinationUrl.path)") }
}

func srgbComponents(hex: String) -> (red: String, green: String, blue: String) {
  guard hex.count == 6, let value = UInt32(hex, radix: 16) else { fail("background must be RRGGBB hex, got \(hex)") }
  func component(_ shift: UInt32) -> String { String(Double((value >> shift) & 0xFF) / 255) }
  return (component(16), component(8), component(0))
}

func launchScreenStoryboard(backgroundSrgb: (red: String, green: String, blue: String)) -> String {
  """
  <?xml version="1.0" encoding="UTF-8" standalone="no"?>
  <document type="com.apple.InterfaceBuilder3.CocoaTouch.Storyboard.XIB" version="3.0" toolsVersion="12121" systemVersion="16G29" targetRuntime="iOS.CocoaTouch" propertyAccessControl="none" useAutolayout="YES" launchScreen="YES" colorMatched="YES" initialViewController="01J-lp-oVM">
      <dependencies>
          <deployment identifier="iOS"/>
          <plugIn identifier="com.apple.InterfaceBuilder.IBCocoaTouchPlugin" version="12089"/>
      </dependencies>
      <scenes>
          <!--View Controller-->
          <scene sceneID="EHf-IW-A2E">
              <objects>
                  <viewController id="01J-lp-oVM" sceneMemberID="viewController">
                      <layoutGuides>
                          <viewControllerLayoutGuide type="top" id="Ydg-fD-yQy"/>
                          <viewControllerLayoutGuide type="bottom" id="xbc-2k-c8Z"/>
                      </layoutGuides>
                      <view key="view" contentMode="scaleToFill" id="Ze5-6b-2t3">
                          <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                          <subviews>
                              <imageView opaque="NO" clipsSubviews="YES" multipleTouchEnabled="YES" contentMode="center" image="LaunchIcon" translatesAutoresizingMaskIntoConstraints="NO" id="YRO-k0-Ey4">
                              </imageView>
                          </subviews>
                          <color key="backgroundColor" red="\(backgroundSrgb.red)" green="\(backgroundSrgb.green)" blue="\(backgroundSrgb.blue)" alpha="1" colorSpace="custom" customColorSpace="sRGB"/>
                          <constraints>
                              <constraint firstItem="YRO-k0-Ey4" firstAttribute="centerX" secondItem="Ze5-6b-2t3" secondAttribute="centerX" id="1a2-6s-vTC"/>
                              <constraint firstItem="YRO-k0-Ey4" firstAttribute="centerY" secondItem="Ze5-6b-2t3" secondAttribute="centerY" id="4X2-HB-R7a"/>
                          </constraints>
                      </view>
                  </viewController>
                  <placeholder placeholderIdentifier="IBFirstResponder" id="iYj-Kq-Ea1" userLabel="First Responder" sceneMemberID="firstResponder"/>
              </objects>
              <point key="canvasLocation" x="53" y="375"/>
          </scene>
      </scenes>
      <resources>
          <image name="LaunchIcon" width="\(launchIconPoints)" height="\(launchIconPoints)"/>
      </resources>
  </document>

  """
}

guard (2...3).contains(CommandLine.arguments.count) else {
  fail("usage: install_ios_dark_launch_screen.swift <app>/ios [RRGGBB]")
}
// EColors.background
let backgroundSrgb = srgbComponents(hex: CommandLine.arguments.count == 3 ? CommandLine.arguments[2] : "1A1B2E")
let iosUrl = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
let runnerUrl = iosUrl.appendingPathComponent("Runner")
let assetsUrl = runnerUrl.appendingPathComponent("Assets.xcassets")
let appIconUrl = assetsUrl.appendingPathComponent("AppIcon.appiconset/Icon-App-1024x1024@1x.png")
guard FileManager.default.fileExists(atPath: appIconUrl.path) else { fail("no \(appIconUrl.path)") }

let fileManager = FileManager.default
let launchIconSetUrl = assetsUrl.appendingPathComponent("LaunchIcon.imageset")
try? fileManager.removeItem(at: assetsUrl.appendingPathComponent("LaunchImage.imageset"))
try? fileManager.removeItem(at: launchIconSetUrl)
try fileManager.createDirectory(at: launchIconSetUrl, withIntermediateDirectories: true)

var imageEntries: [String] = []
for scale in 1...3 {
  let suffix = scale == 1 ? "" : "@\(scale)x"
  let fileName = "LaunchIcon\(suffix).png"
  renderRoundedIcon(
    from: appIconUrl, pixels: launchIconPoints * scale,
    to: launchIconSetUrl.appendingPathComponent(fileName))
  imageEntries.append(
    "    { \"idiom\" : \"universal\", \"filename\" : \"\(fileName)\", \"scale\" : \"\(scale)x\" }")
}
let imagesetContents = """
  {
    "images" : [
  \(imageEntries.joined(separator: ",\n"))
    ],
    "info" : { "version" : 1, "author" : "xcode" }
  }

  """
try imagesetContents.write(
  to: launchIconSetUrl.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

try launchScreenStoryboard(backgroundSrgb: backgroundSrgb).write(
  to: runnerUrl.appendingPathComponent("Base.lproj/LaunchScreen.storyboard"),
  atomically: true, encoding: .utf8)

let mainStoryboardUrl = runnerUrl.appendingPathComponent("Base.lproj/Main.storyboard")
let darkBackground =
  "<color key=\"backgroundColor\" red=\"\(backgroundSrgb.red)\" green=\"\(backgroundSrgb.green)\" blue=\"\(backgroundSrgb.blue)\" alpha=\"1\" colorSpace=\"custom\" customColorSpace=\"sRGB\"/>"
let mainStoryboard = try String(contentsOf: mainStoryboardUrl, encoding: .utf8)
try mainStoryboard.replacingOccurrences(
    of: "<color key=\"backgroundColor\"[^>]*/>", with: darkBackground, options: .regularExpression
  ).write(to: mainStoryboardUrl, atomically: true, encoding: .utf8)

print("dark launch screen installed: \(iosUrl.path)")
