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

import AppKit

class DELocalPackageRowView: DEPackageRowView {

  var finder: NSButton
  var updateButton: NSButton
  var needsUpdate: Bool = false

  required init(frame: NSRect) {

    finder = NSButton(
      image: NSImage(named: NSImage.revealFreestandingTemplateName) ?? NSImage(),
      target: nil,
      action: #selector(onFinderTap(finder:)))

    updateButton = NSButton(title: "Update", target: nil, action: #selector(onUpdateTap(sender:)))

    super.init(frame: frame)

    finder.target = self
    imageView.frame = NSRect(x: 8, y: 11, width: 40, height: 40)

    finder.setButtonType(.momentaryLight)
    finder.imagePosition = .imageOnly
    finder.isBordered = false
    finder.toolTip = NSLocalizedString(
      "Show in Finder",
      comment: "Tooltip for the finder icon in systems preference pane")

    addSubview(finder)

    updateButton.target = self
    updateButton.title = "Update"

    addSubview(updateButton)
  }

  override func layout() {
    super.layout()

    finder.frame = NSRect(x: self.frame.width - 31, y: 23, width: 16, height: 16)
    if needsUpdate {
      updateButton.isEnabled = true
      updateButton.isHidden = false
      updateButton.frame = NSRect(x: self.frame.width - 31 - 75, y: 23, width: 70, height: 20)
    } else {
      updateButton.isHidden = true
    }
  }

  override var textOffset: CGFloat {
    return 63
  }

  required init?(coder: NSCoder) {
    finder = NSButton()
    updateButton = NSButton()
    needsUpdate = false
    super.init(coder: coder)
  }

  @objc private func onFinderTap(finder: NSImageView) {
    let path = (subtext.stringValue as NSString).standardizingPath
    if !FileManager.default.fileExists(atPath: path) { return }

    let url = URL(fileURLWithPath: path)
    if url.pathExtension == "origami-system" {
      NSWorkspace.shared.activateFileViewerSelecting([url])
    } else {
      NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
    }
  }

  @objc private func onUpdateTap(sender: NSButton) {
    sender.isEnabled = false
    delegate?.updateFileVersion(row: row)
  }
}
