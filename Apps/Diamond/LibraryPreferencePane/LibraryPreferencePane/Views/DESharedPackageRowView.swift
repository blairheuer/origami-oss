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
import DEView

class DESharedPackageRowView: DEPackageRowView {
  var enabled: Bool = true {
    didSet {
      checkbox.state = enabled ? .on : .off
    }
  }
  let version = NSTextField()
  private var checkbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)

  required init(frame: NSRect) {

    super.init(frame: frame)

    version.font = NSFont.systemFont(ofSize: 13)
    version.drawsBackground = false
    version.isBordered = false
    version.textColor = NSColor.secondaryLabelColor
    version.isEditable = false
    version.alignment = .right

    imageView.frame = NSRect(x: 42, y: 11, width: 40, height: 40)

    checkbox.target = self
    checkbox.action = #selector(DESharedPackageRowView.checkboxToggled(checkbox:))
    checkbox.frame = NSRect(x: 12, y: 24, width: 16, height: 14)
    checkbox.state = enabled ? .on : .off

    addSubview(checkbox)
    addSubview(version)
  }

  override func layout() {
    super.layout()

    version.frame = NSRect(x: frame.width - 56, y: 14, width: 40, height: 16)
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
  }

  @objc private func checkboxToggled(checkbox: NSButton) {
    delegate?.toggleSystem(on: checkbox.state == .on, row: row)
  }

  override func rightMouseDown(with event: NSEvent) {
    let menu = NSMenu()
    let uninstall = NSMenuItem(
      title: "Uninstall \"\(name.stringValue)\"",
      action: #selector(wantsUninstall(menuItem:)),
      keyEquivalent: "")
    uninstall.target = self
    menu.addItem(uninstall)
    menu.popUp(
      positioning: uninstall,
      at: NSEvent.mouseLocation,
      in: nil)
  }

  @objc private func wantsUninstall(menuItem: NSMenuItem) {
    delegate?.uninstall(row: row)
  }
}
