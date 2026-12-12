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

import DEView
import Foundation
import OrigamiStyles

class DEWelcomeWindowSpacerView: DEView {

  override required init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    self.backgroundColor = NSColor.fbeWelcomeWindowComponentCellSeparator()
  }

  required init?(coder: NSCoder) {
    return nil
  }
}

@objc public class DEWelcomeWindowComponentFlowLayout: NSCollectionViewFlowLayout {

  let kSpacerElementKind = "DEWelcomeWindowSpacer"
  var wantsSeparators: Bool

  @objc public required convenience init(itemSize: CGSize, lineSpacing: CGFloat, wantsSeparators: Bool) {
    self.init()
    self.itemSize = itemSize
    self.wantsSeparators = wantsSeparators
    minimumLineSpacing = lineSpacing
  }

  override init() {
    wantsSeparators = false

    super.init()

    minimumInteritemSpacing = 8
    sectionInset = NSEdgeInsets(top: 0, left: 40, bottom: 0, right: 38)

    register(DEWelcomeWindowSpacerView.self, forDecorationViewOfKind: kSpacerElementKind)
  }

  required init?(coder: NSCoder) {
    return nil
  }

  override open func layoutAttributesForDecorationView(
    ofKind elementKind: NSCollectionView.DecorationElementKind,
    at indexPath: IndexPath
  ) -> NSCollectionViewLayoutAttributes? {
    if !wantsSeparators { return nil }

    let attributes = super.layoutAttributesForItem(at: indexPath)
    if indexPath.item > 0, let attributes {
      let decorationAttributes = NSCollectionViewLayoutAttributes(
        forDecorationViewOfKind: elementKind,
        with: indexPath)
      let frame = attributes.frame
      decorationAttributes.frame = CGRect(
        x: frame.origin.x + 64,
        y: frame.origin.y - 1,
        width: frame.width - 64,
        height: 1)
      return decorationAttributes
    }
    return super.layoutAttributesForDecorationView(ofKind: elementKind, at: indexPath)
  }

  override open func layoutAttributesForElements(in rect: NSRect) -> [NSCollectionViewLayoutAttributes] {
    var attributes = super.layoutAttributesForElements(in: rect)
    for attribute in attributes {
      if let path = attribute.indexPath {
        guard let attribute = layoutAttributesForDecorationView(ofKind: kSpacerElementKind, at: path) else {
          continue
        }
        attributes.append(attribute)
      }
    }
    return attributes
  }

  override open func layoutAttributesForItem(at indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
    return layoutAttributesForDecorationView(ofKind: kSpacerElementKind, at: indexPath)
  }
}
