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

import OrigamiPlayer
import OrigamiViewerCore
import SwiftUI
import UIKit

/// Prototype thumbnails: the preview Origami Studio stored in the document, else the first
/// rendered frame, drawn inside the phone frame (iphone7_mask) like the Origami Viewer did.
@MainActor
@Observable
final class ThumbnailCache {
  private(set) var images: [URL: UIImage] = [:]
  @ObservationIgnored private var requested: Set<URL> = []

  func image(for prototype: Prototype) -> UIImage? {
    let key = Self.key(prototype)
    if images[key] == nil, !requested.contains(key) {
      requested.insert(key)
      load(prototype, key: key)
    }
    return images[key]
  }

  private static func key(_ prototype: Prototype) -> URL {
    // A new modification date (Studio saved again, rename) loads a new thumbnail.
    var components = URLComponents(url: prototype.url, resolvingAgainstBaseURL: false)
    components?.fragment = prototype.modificationDate.map { String($0.timeIntervalSince1970) }
    return components?.url ?? prototype.url
  }

  private func load(_ prototype: Prototype, key: URL) {
    let url = prototype.url
    Task { [weak self] in
      let stored = await Task.detached(priority: .utility) {
        DVPrototypeFiles.storedPreviewImage(forPrototypeAt: url)
      }.value
      if let stored {
        self?.images[key] = Self.framed(stored)
      } else {
        self?.render(url, key: key)
      }
    }
  }

  private func render(_ url: URL, key: URL) {
    DVPrototypeFiles.renderPreviewImage(forPrototypeAt: url) { [weak self] rendered in
      MainActor.assumeIsolated {
        if let rendered {
          self?.images[key] = Self.framed(rendered)
        }
      }
    }
  }

  nonisolated private static func framed(_ image: UIImage) -> UIImage {
    guard let phone = UIImage(named: "iphone7_mask") else {
      return image
    }
    let renderer = UIGraphicsImageRenderer(size: phone.size)
    return renderer.image { _ in
      phone.draw(in: CGRect(origin: .zero, size: phone.size))
      image.draw(in: CGRect(x: 11, y: 28, width: 70, height: 124))
    }
  }
}
