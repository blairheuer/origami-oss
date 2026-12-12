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

protocol DEPackageRowViewDelegate: AnyObject {
  func toggleSystem(on: Bool, row: Int)
  func uninstall(row: Int)
  func updateFileVersion(row: Int)
}

class DEPackageRowView: DEView {
  var subtext = NSTextField()
  var name = NSTextField()
  var delegate: DEPackageRowViewDelegate?
  var row = -1
  var imageView = NSImageView()

  override func layout() {
    super.layout()

    name.frame = NSRect(x: textOffset, y: 14, width: 322, height: 18)

    subtext.frame = NSRect(x: textOffset, y: 35, width: 322, height: 13)
  }

  var textOffset: CGFloat {
    return 94
  }

  override required init(frame: NSRect) {
    name.font = NSFont.fbePackageRowName()
    name.drawsBackground = false
    name.isBordered = false
    name.isEditable = false

    subtext.font = NSFont.fbePackageRowSubtext()
    subtext.textColor = NSColor.secondaryLabelColor
    subtext.drawsBackground = false
    subtext.isBordered = false
    subtext.isEditable = false
    subtext.lineBreakMode = .byTruncatingMiddle

    super.init(frame: frame)

    addSubview(name)
    addSubview(subtext)
    addSubview(imageView)

    wantsLayer = true
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
  }
}
