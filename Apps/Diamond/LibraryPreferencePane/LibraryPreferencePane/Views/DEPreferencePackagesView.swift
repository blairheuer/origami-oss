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

import ComponentStoreAPI
import ComponentStoreManager
import DEView
import OrigamiStyles

enum SelectedPackageViewType: String {
  case shared = "Installed Components"
  case local = "Local Components"
}

@objc public protocol DEPreferenceComponentStoreButtonDelegate {
  @objc func showComponentStore(_ sender: NSButton)
}

@objc public class DEPreferencePackagesView: DEView, DETableViewSelectionDelegate {

  private lazy var localPackageManageSelector = NSSegmentedControl()

  let insetBackground = NSBox()
  let tableViewContainer = NSScrollView()
  let preferenceDesc = NSTextField()
  let progressIndicatorView = NSView()
  let spinner = NSProgressIndicator()

  var componentStoreButtonDelegate: DEPreferenceComponentStoreButtonDelegate?
  let systemCategorySelector = NSSegmentedControl(
    labels: [
      SelectedPackageViewType.shared.rawValue,
      SelectedPackageViewType.local.rawValue,
    ],
    trackingMode: .selectOne,
    target: nil,
    action: nil)
  let componentStoreButton = NSButton(
    title: "Component Store", target: nil, action: nil
  )
  let updateComponentsButton = NSButton(
    title: "Update All", target: nil, action: nil
  )

  var systemCategorySelectorBackingBox = NSView()
  @objc public var packageViewController: DEPreferencePackageViewController? {
    didSet {
      packageViewController?.delegate = self
      setupLayers()
    }
  }
  var _frameResized = false

  override open var frame: NSRect {
    didSet {
      _frameResized = true
      setupLayers()
    }
  }

  override init(frame: NSRect) {
    super.init(frame: frame)

    if let addTemplateImage = NSImage(named: NSImage.addTemplateName),
      let removeTemplateImage = NSImage(named: NSImage.removeTemplateName)
    {

      localPackageManageSelector = NSSegmentedControl(
        images: [addTemplateImage, removeTemplateImage],
        trackingMode: .momentary,
        target: nil,
        action: nil)
    } else {
      localPackageManageSelector = NSSegmentedControl()
    }

    wantsLayer = true
    addSubview(tableViewContainer)
    addSubview(insetBackground)
    addSubview(systemCategorySelectorBackingBox)
    addSubview(preferenceDesc)
    addSubview(systemCategorySelector)
    addSubview(localPackageManageSelector)
    addSubview(componentStoreButton)
    addSubview(updateComponentsButton)
    progressIndicatorView.addSubview(spinner)
    addSubview(progressIndicatorView)
  }

  required init?(coder decoder: NSCoder) {
    super.init(coder: decoder)
  }

  // need frame resize and assignment of the view's controller for layer setup. Only do this once.
  private func setupLayers() {
    if _frameResized {
      _setupLayers()
    }
    _frameResized = false
  }

  // Since ComponentKit has its own lifecycle, hooking this directly into the first frame setter
  private func _setupLayers() {
    guard let packageViewController else { return }
    insetBackground.frame = NSRect(x: 12, y: 27, width: self.frame.width - (12 * 2), height: self.frame.height - 12 - 27)
    insetBackground.cornerRadius = 4
    insetBackground.titlePosition = .noTitle
    insetBackground.contentViewMargins = .zero

    preferenceDesc.frame = NSRect(x: 32, y: 52, width: insetBackground.frame.width - 32, height: 16)
    preferenceDesc.isEditable = false
    preferenceDesc.isSelectable = false
    preferenceDesc.drawsBackground = false
    preferenceDesc.isBezeled = false

    let width = self.frame.width * 0.75
    let widthOffset = insetBackground.frame.origin.x + (insetBackground.frame.width - width) / 2
    systemCategorySelector.segmentDistribution = .fillEqually

    let state: SelectedPackageViewType
    if DEComponentStoreManager.sharedInstance().componentStoreIsAvailable {
      state = SelectedPackageViewType.shared
      systemCategorySelector.frame = NSRect(x: widthOffset, y: insetBackground.frame.origin.y - 9, width: width, height: 22)
      systemCategorySelector.setSelected(true, forSegment: 0)
      systemCategorySelector.wantsLayer = true
      systemCategorySelector.layer?.zPosition = 1

      systemCategorySelectorBackingBox.wantsLayer = true
      systemCategorySelectorBackingBox.layer?.cornerRadius = 5
      self.setSystemCategorySelectorBackingBoxAppearance()
      systemCategorySelectorBackingBox.frame = NSRect(x: widthOffset + 2, y: insetBackground.frame.origin.y - 9, width: width - 4, height: 22)
    } else {
      state = SelectedPackageViewType.local
      systemCategorySelector.isHidden = true
      packageViewController.viewState = .local
    }
    tableViewContainer.frame = NSRect(x: 32, y: 82, width: self.frame.width - 2 * 32, height: 301)
    tableViewContainer.borderType = .lineBorder

    let tableView: NSTableView = packageViewController.tableView
    tableView.frame = tableViewContainer.bounds
    tableView.tableColumns[0].width = tableView.frame.width
    tableView.headerView = nil
    tableView.backgroundColor = NSColor.deWashLightest()
    tableView.rowHeight = 62.0
    tableView.intercellSpacing = NSSize.zero
    tableViewContainer.documentView = tableView

    localPackageManageSelector.target = packageViewController
    localPackageManageSelector.action = #selector(packageViewController.addOrRemoveLocalPackage(selector:))
    localPackageManageSelector.frame = NSRect(x: self.frame.width - 82, y: self.frame.height - 43, width: 52, height: 21)
    localPackageManageSelector.setEnabled(false, forSegment: 1)

    componentStoreButton.target = componentStoreButtonDelegate
    componentStoreButton.action = #selector(componentStoreButtonDelegate?.showComponentStore)
    componentStoreButton.tag = 3
    componentStoreButton.sizeToFit()
    componentStoreButton.frame = NSRect(x: 26, y: self.frame.height - 48, width: componentStoreButton.frame.width, height: componentStoreButton.frame.height)

    updateComponentsButton.target = DEComponentStoreManager.sharedInstance()
    updateComponentsButton.action = #selector(DEComponentStore.componentStoreUpdateInstalledLibraries)
    updateComponentsButton.sizeToFit()
    updateComponentsButton.frame = NSRect(x: self.frame.width - 122, y: self.frame.height - 48, width: updateComponentsButton.frame.width, height: updateComponentsButton.frame.height)

    systemCategorySelector.target = self
    systemCategorySelector.action = #selector(onSegmentTap(sourceSelector:))

    // Loading View
    spinner.controlSize = .small
    spinner.style = .spinning
    spinner.sizeToFit()
    spinner.startAnimation(nil)
    progressIndicatorView.wantsLayer = true
    progressIndicatorView.layer?.backgroundColor = NSColor(white: 1, alpha: 0.4).cgColor
    progressIndicatorView.frame.size = self.frame.size
    spinner.frame.origin = NSPoint(x: (self.frame.size.width - spinner.frame.size.width) / 2, y: (self.frame.size.height - spinner.frame.size.height) / 2)
    self.hideLoadingState()

    setViewFor(state: state)
  }

  override open func viewDidChangeEffectiveAppearance() {
    self.setSystemCategorySelectorBackingBoxAppearance()
  }

  private func setSystemCategorySelectorBackingBoxAppearance() {
    if NSColor.deIsDarkMode() {
      self.systemCategorySelectorBackingBox.layer?.backgroundColor = NSColor.fbeCategorySelectorBackingBoxDarkMode().cgColor
    } else {
      self.systemCategorySelectorBackingBox.layer?.backgroundColor = NSColor.fbeCategorySelectorBackingBoxLightMode().cgColor
    }
  }

  private func setViewFor(state: SelectedPackageViewType) {
    switch state {
    case .local:
      preferenceDesc.stringValue = NSLocalizedString(
        "Local Components are groups of components you've saved locally.",
        comment: "Description on the local components tab of preference pane")
      localPackageManageSelector.isHidden = false
      componentStoreButton.isHidden = true
      updateComponentsButton.isHidden = true
      packageViewController?.viewState = SelectedPackageViewType.local
    case .shared:
      preferenceDesc.stringValue = NSLocalizedString(
        "Installed Components from the Component Store",
        comment: "Description on the installed components tab of preference pane")
      localPackageManageSelector.isHidden = true
      localPackageManageSelector.setEnabled(false, forSegment: 1)
      componentStoreButton.isHidden = false
      updateComponentsButton.isHidden = false
      packageViewController?.viewState = SelectedPackageViewType.shared
    }
  }

  @objc private func onSegmentTap(sourceSelector: NSSegmentedControl) {
    if let label = sourceSelector.label(forSegment: sourceSelector.selectedSegment) {
      if let coercedViewState = SelectedPackageViewType(
        rawValue: label
      ) {
        packageViewController?.viewState = coercedViewState

        setViewFor(state: coercedViewState)
      }
    }
  }

  @objc public func openLocalLibraries() {
    systemCategorySelector.setSelected(true, forSegment: 1)
    packageViewController?.viewState = SelectedPackageViewType.local
    setViewFor(state: SelectedPackageViewType.local)
  }

  // MARK: Table View Delegate Methods

  func didSelectRow() {
    localPackageManageSelector.setEnabled(true, forSegment: 1)
  }

  func didDeselectRow() {
    localPackageManageSelector.setEnabled(false, forSegment: 1)
  }

  @objc public func showLoadingState() {
    progressIndicatorView.isHidden = false
    setNeedsLayout()
  }

  @objc public func hideLoadingState() {
    progressIndicatorView.isHidden = true
    setNeedsLayout()
  }
}
