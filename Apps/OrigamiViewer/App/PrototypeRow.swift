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

import OrigamiViewerCore
import SwiftUI

/// A list row styled like the Origami Viewer's feed cell: 70 pt thumbnail, title, details, "…" menu.
struct PrototypeRow<MenuItems: View>: View {
  let prototype: Prototype
  let thumbnail: UIImage?
  @ViewBuilder let menu: () -> MenuItems

  var body: some View {
    HStack(spacing: 12) {
      Group {
        if let thumbnail {
          Image(uiImage: thumbnail).resizable().scaledToFit()
        } else {
          Image(systemName: "rectangle.on.rectangle")
            .font(.system(size: 24))
            .foregroundStyle(Theme.secondaryText)
        }
      }
      .frame(width: 70, height: 70)
      .background(Color(uiColor: .tertiarySystemFill))
      .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

      VStack(alignment: .leading, spacing: 2) {
        Text(prototype.name)
          .font(.system(size: 15, weight: .bold))
          .foregroundStyle(Theme.text)
        Text(subtitle)
          .font(.footnote)
          .foregroundStyle(Theme.secondaryText)
        Text(ByteCountFormatter.string(fromByteCount: prototype.byteCount, countStyle: .file))
          .font(.caption)
          .foregroundStyle(Theme.secondaryText)
      }
      Spacer(minLength: 0)
      Menu(content: menu) {
        Theme.glyph("ic-Card-Ellipse")
          .foregroundStyle(Theme.secondaryText)
          .frame(width: 48, height: 48)
      }
      .accessibilityLabel("More")
    }
    .padding(.vertical, 4)
  }

  private var subtitle: String {
    if prototype.source == .sample {
      return "Sample prototype"
    }
    guard let date = prototype.modificationDate else {
      return prototype.fileName
    }
    return "Modified " + date.formatted(.relative(presentation: .named))
  }
}
