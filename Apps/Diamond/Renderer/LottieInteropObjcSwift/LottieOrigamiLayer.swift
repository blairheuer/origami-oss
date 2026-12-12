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

@objc open class LottieOrigamiLayer: NSObject {

  // MARK: iVars

  @objc
  public var mainLayer: LottieAnimationLayer?

  // MARK: Initializers

  @objc
  public init(dictionary: [String: Any]) throws {
    let animation = try LottieAnimation(dictionary: dictionary)
    self.mainLayer = LottieAnimationLayer(animation: animation)
    self.mainLayer?.animationLayer?.anchorPoint = CGPoint.zero
    self.viewFrame = CGRect.zero
    super.init()
  }

  @objc
  public init(
    lottieFile: DotLottieOrigami,
    animationId: String? = nil
  ) {
    self.mainLayer = LottieAnimationLayer(dotLottie: lottieFile.dotLottie, animationId: animationId)
    self.mainLayer?.animationLayer?.anchorPoint = CGPoint.zero
    self.viewFrame = CGRect.zero
    super.init()
  }

  // MARK: Animation Properties

  @objc
  public var size: CGSize {
    guard let animation = mainLayer?.animation else { return CGSize.zero }
    return animation.size
  }

  @objc
  public var framerate: Double {
    guard let animation = mainLayer?.animation else { return 0 }
    return animation.framerate
  }

  @objc
  public var duration: Double {
    guard let animation = mainLayer?.animation else { return 0 }
    return animation.framerate > 0 ? (animation.endFrame - animation.startFrame) / animation.framerate : 0
  }

  @objc
  public var isAnimationPlaying: Bool {
    guard let mainLayer else { return false }
    return mainLayer.isAnimationPlaying
  }

  @objc
  public var currentProgress: CGFloat {
    get {
      if let mainLayer {
        return mainLayer.currentProgress
      } else {
        return 0
      }
    }
    set {
      if let mainLayer {
        mainLayer.currentProgress = newValue
      }
    }
  }

  @objc
  public var currentTime: TimeInterval {
    get {
      if let mainLayer {
        return mainLayer.currentTime
      } else {
        return 0
      }
    }
    set {
      if let mainLayer {
        mainLayer.currentTime = newValue
      }
    }
  }

  @objc
  public var animationSpeed: CGFloat {
    get {
      if let mainLayer {
        return mainLayer.animationSpeed
      } else {
        return 0
      }
    }
    set {
      if let mainLayer {
        mainLayer.animationSpeed = newValue
      }
    }
  }

  @objc
  public var viewFrame: CGRect {
    didSet {
      guard let animation = mainLayer?.animation, let animationLayer = mainLayer?.animationLayer else { return }
      let transform = CATransform3DMakeScale(
        self.viewFrame.size.width / animation.size.width,
        self.viewFrame.size.height / animation.size.height, 1)
      animationLayer.transform = transform
      animationLayer.position = self.viewFrame.origin
    }
  }

  @objc
  public var loop: Bool {
    get {
      if let mainLayer {
        return mainLayer.loopMode == .playOnce
      } else {
        return false
      }
    }
    set {
      if let mainLayer {
        mainLayer.loopMode = newValue ? .loop : .playOnce
      }
    }
  }

  // MARK: Layer methods

  @objc
  open func play(
    completion: @escaping LottieCompletionBlock
  ) {
    guard let mainLayer else {
      completion(false)
      return
    }

    mainLayer.play(completion: completion)
  }

  @objc
  open func stop() {
    mainLayer?.stop()
  }

  @objc
  open func pause() {
    mainLayer?.pause()
  }

  @objc
  open func removeFromSuperlayer() {
    mainLayer?.removeFromSuperlayer()
  }
}
