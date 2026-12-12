/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import Foundation
import Lottie
import QuartzCore

#if os(macOS)
import AppKit
#endif

@objc open class DotLottieOrigami: NSObject {

  // MARK: iVars

  public var dotLottie: DotLottieFile?

  // MARK: Initializers

  public init(lottieFile: DotLottieFile) {
    self.dotLottie = lottieFile
    super.init()
  }

  // MARK: Static Loaders
  @objc
  public static func loadDottieFileAsync(
    filepath: String,
    dispatchQueue: DispatchQueue = .global(),
    completion: @escaping (DotLottieOrigami?, Error?) -> Void
  ) {
    DotLottieFile.loadedFrom(filepath: filepath) { result in
      switch result {
      case .success(let dotLottieFile):
        completion(DotLottieOrigami(lottieFile: dotLottieFile), nil)
      case .failure(let error):
        completion(nil, error)
      }
    }
  }

  @objc
  public static func loadDottieFileSync(filepath: String) -> DotLottieOrigami? {
    let result = DotLottieFile.SynchronouslyBlockingCurrentThread.loadedFrom(
      filepath: filepath)
    switch result {
    case .success(let dotLottieFile):
      return DotLottieOrigami(lottieFile: dotLottieFile)
    case .failure:
      return nil
    }
  }

  #if os(macOS)
  @objc
  public static func loadPreviewAsPNGData(
    filepath: String,
    progress: CGFloat = 0.5,
    size: CGSize = CGSize(width: 256, height: 256),
    dispatchQueue: DispatchQueue = .global(),
    completion: @escaping (CGSize, Double, NSData?, Error?) -> Void
  ) {
    DotLottieFile.loadedFrom(filepath: filepath) { result in
      switch result {
      case .success(let lottieFile):
        DispatchQueue.main.async {
          let configuration = LottieConfiguration(renderingEngine: .mainThread)
          let mainLayer = LottieAnimationLayer(dotLottie: lottieFile, configuration: configuration)
          guard let animation = mainLayer.animation else {
            dispatchQueue.async {
              completion(CGSize.zero, 0, nil, nil)
            }
            return
          }

          let layer = CALayer()
          layer.frame = CGRect(origin: CGPoint.zero, size: size)
          layer.addSublayer(mainLayer)
          mainLayer.currentProgress = progress

          var viewFrame = CGRect.zero
          let targetRatio = size.width / size.height
          let naturalRatio = animation.size.width / animation.size.height
          let animationSize = animation.size
          let duration = animation.framerate > 0 ? (animation.endFrame - animation.startFrame) / animation.framerate : 0

          if targetRatio > naturalRatio {
            let hScale = size.height / animation.size.height
            viewFrame =
              CGRect(
                origin:
                  CGPoint(x: floor(size.width - animation.size.width * hScale) / 2.0, y: 0),
                size: CGSize(width: ceil(animation.size.width * hScale), height: size.height))
          } else {
            let wScale = size.width / animation.size.width
            viewFrame =
              CGRect(
                origin:
                  CGPoint(x: 0, y: floor(size.height - animation.size.height * wScale) / 2.0),
                size: CGSize(width: size.width, height: ceil(animation.size.height * wScale)))
          }

          if let animationLayer = mainLayer.animationLayer {
            animationLayer.anchorPoint = CGPoint.zero
            let transform = CATransform3DMakeScale(
              viewFrame.size.width / animation.size.width,
              viewFrame.size.height / animation.size.height, 1)
            animationLayer.transform = transform
            animationLayer.position = viewFrame.origin
          }

          guard
            let btmpImgRep = NSBitmapImageRep(
              bitmapDataPlanes: nil,
              pixelsWide: Int(size.width),
              pixelsHigh: Int(size.height),
              bitsPerSample: 8,
              samplesPerPixel: 4,
              hasAlpha: true,
              isPlanar: false,
              colorSpaceName: NSColorSpaceName.deviceRGB,
              bytesPerRow: 0,
              bitsPerPixel: 32)
          else {
            dispatchQueue.async {
              completion(animationSize, duration, nil, nil)
            }
            return
          }

          guard let ctx = NSGraphicsContext(bitmapImageRep: btmpImgRep)
          else {
            dispatchQueue.async {
              completion(animationSize, duration, nil, nil)
            }
            return
          }

          let cgContext = ctx.cgContext
          var transform = CGAffineTransformIdentity
          transform = CGAffineTransformTranslate(transform, viewFrame.size.width, viewFrame.size.height)
          transform = CGAffineTransformRotate(transform, .pi)

          cgContext.concatenate(transform)

          layer.render(in: cgContext)

          let data = btmpImgRep.representation(using: NSBitmapImageRep.FileType.png, properties: [:]) as NSData?

          dispatchQueue.async {
            completion(animationSize, duration, data, nil)
          }
        }
      case .failure(let error):
        dispatchQueue.async {
          completion(CGSize.zero, 0, nil, error)
        }
      }
    }
  }
  #endif
}
