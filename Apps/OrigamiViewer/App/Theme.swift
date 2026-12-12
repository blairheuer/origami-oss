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

import SwiftUI
import UIKit

/// Colors and images of the Origami Viewer (UIColor+DVAdditions and Viewer resources).
enum Theme {
  static let accent = Color(red: 0x01 / 255, green: 0x88 / 255, blue: 0xF6 / 255)
  static let text = Color(
    UIColor { traits in
      traits.userInterfaceStyle == .dark ? .white : UIColor(red: 0x1B / 255, green: 0x21 / 255, blue: 0x27 / 255, alpha: 1)
    })
  static let secondaryText = Color(red: 0x88 / 255, green: 0x91 / 255, blue: 0x98 / 255)

  /// A PNG shipped in the app bundle (Viewer resources), or an empty image.
  static func image(_ name: String) -> Image {
    UIImage(named: name).map { Image(uiImage: $0) } ?? Image(systemName: "questionmark.square.dashed")
  }

  /// A glyph from the Viewer resources (drawn as a mask), tinted like text.
  static func glyph(_ name: String) -> Image {
    UIImage(named: name).map { Image(uiImage: $0.withRenderingMode(.alwaysTemplate)) }
      ?? Image(systemName: "questionmark.square.dashed")
  }

  static let origamiWebsiteURL = URL(string: "https://origami.design")!
}
