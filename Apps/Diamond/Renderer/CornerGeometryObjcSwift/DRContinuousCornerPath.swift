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
import SwiftUI

@objc public final class DRContinuousCornerPath: NSObject {
  /// Returns a borrowed path. Objective-C callers use CGPathCreateCopy to retain it.
  @objc(pathInRect:topLeft:topRight:bottomLeft:bottomRight:)
  public static func path(
    in rect: CGRect,
    topLeft: CGFloat,
    topRight: CGFloat,
    bottomLeft: CGFloat,
    bottomRight: CGFloat
  ) -> CGPath {
    guard !rect.isEmpty else { return CGMutablePath() }

    if topLeft == topRight && topRight == bottomLeft && bottomLeft == bottomRight {
      return RoundedRectangle(cornerRadius: topLeft, style: .continuous).path(in: rect).cgPath
    }

    if #available(iOS 16, macOS 13, *) {
      return UnevenRoundedRectangle(
        topLeadingRadius: topLeft,
        bottomLeadingRadius: bottomLeft,
        bottomTrailingRadius: bottomRight,
        topTrailingRadius: topRight,
        style: .continuous
      ).path(in: rect).cgPath
    }

    return legacyPath(in: rect, topLeft: topLeft, topRight: topRight, bottomLeft: bottomLeft, bottomRight: bottomRight)
  }

  static func legacyPath(
    in rect: CGRect,
    topLeft: CGFloat,
    topRight: CGFloat,
    bottomLeft: CGFloat,
    bottomRight: CGFloat
  ) -> CGPath {
    guard !rect.isEmpty else { return CGMutablePath() }

    let result = CGMutablePath()
    result.move(to: CGPoint(x: rect.maxX, y: rect.midY))
    let corners = [
      (radius: bottomRight, right: true, bottom: true),
      (radius: bottomLeft, right: false, bottom: true),
      (radius: topLeft, right: false, bottom: false),
      (radius: topRight, right: true, bottom: false),
    ]

    for corner in corners {
      guard corner.radius > 0 else {
        result.addLine(
          to: CGPoint(
            x: corner.right ? rect.maxX : rect.minX,
            y: corner.bottom ? rect.maxY : rect.minY
          ))
        continue
      }

      let source = RoundedRectangle(cornerRadius: corner.radius, style: .continuous).path(in: rect).cgPath
      var current = CGPoint.zero
      var started = false
      source.applyWithBlock { elementPointer in
        let element = elementPointer.pointee
        let endpoint: CGPoint
        switch element.type {
        case .moveToPoint, .addLineToPoint:
          current = element.points[0]
          return
        case .addQuadCurveToPoint:
          endpoint = element.points[1]
        case .addCurveToPoint:
          endpoint = element.points[2]
        case .closeSubpath:
          return
        @unknown default:
          return
        }

        let inHorizontalHalf =
          corner.right
          ? min(current.x, endpoint.x) >= rect.midX
          : max(current.x, endpoint.x) <= rect.midX
        let inVerticalHalf =
          corner.bottom
          ? min(current.y, endpoint.y) >= rect.midY
          : max(current.y, endpoint.y) <= rect.midY
        if inHorizontalHalf && inVerticalHalf {
          if !started {
            result.addLine(to: current)
            started = true
          }
          if element.type == .addCurveToPoint {
            result.addCurve(to: endpoint, control1: element.points[0], control2: element.points[1])
          } else {
            result.addQuadCurve(to: endpoint, control: element.points[0])
          }
        }
        current = endpoint
      }
    }
    result.closeSubpath()
    return result
  }
}
