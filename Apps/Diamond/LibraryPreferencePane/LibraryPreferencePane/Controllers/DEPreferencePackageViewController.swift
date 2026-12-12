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
import ComponentLibraryModel
import ComponentStoreAPI
import ComponentStoreManager
import ComponentStoreModel
import DEReportSwift
import DEView
import DiamondEngineWrapper
import DiamondPreferences
import Foundation
import PatchLibraryCore
import UniformTypeIdentifiers

extension Notification.Name {
  static let DESystemUpdatedNotification = Notification.Name("DESystemUpdatedNotification")
}

@objc extension NSNotification {
  public static let DESystemUpdatedNotification = Notification.Name.DESystemUpdatedNotification
}

private struct DEPackageRowData {
  let systemID: String?
  let name: String
  let type: DEPatchLibrarySourceType
  var version: String?
  var latest: String?
  let baseURL: URL
  let modDateStr: String?
  var loaded: Bool = true
}

protocol DETableViewSelectionDelegate: AnyObject {
  func didSelectRow()
  func didDeselectRow()
}

@objc public protocol DEUpdateChecker {
  @objc func needsUpdate(libraryPath: NSURL) -> Bool
  @objc func update(_ libraryPath: NSURL, completionHandler: @escaping ((_ success: Bool) -> Void))
}

@objc public final class DEPreferencePackageViewController: NSObject, DEPackageRowViewDelegate, NSTableViewDelegate, NSTableViewDataSource {
  private var rowData: [DEPackageRowData] {
    didSet {
      setCurrentRowDataAndReload()
    }
  }
  private var currentRowData: [DEPackageRowData]
  let componentStore: DEComponentStore
  let patchLibrary: DEPatchLibrarySwiftBridge
  let patchLoader: DESharedPatchLoaderSwiftBridge
  let inactiveSources: [DEPatchLibrarySource]
  let tableView: NSTableView
  let enabledPkgImage: NSImage
  var disabledPkgImage: NSImage
  var viewState: SelectedPackageViewType = .shared {
    didSet {
      tableView.selectionHighlightStyle = viewState == .local ? .regular : .none
      setCurrentRowDataAndReload()
    }
  }
  var delegate: DETableViewSelectionDelegate?
  var updateDelegate: DEUpdateChecker?

  @objc public init(withLibrary library: DEPatchLibrarySwiftBridge, loader: DESharedPatchLoaderSwiftBridge, delegate: DEUpdateChecker) {
    patchLibrary = library
    patchLoader = loader
    inactiveSources = []
    currentRowData = []
    rowData = []
    tableView = NSTableView()
    enabledPkgImage = NSImage(named: "OrigamiPackage") ?? NSImage()
    disabledPkgImage = DEPreferencePackageViewController.grayscale(image: enabledPkgImage)
    componentStore = DEComponentStoreManager.sharedInstance()
    updateDelegate = delegate
    super.init()

    tableView.delegate = self
    tableView.dataSource = self
    tableView.usesAlternatingRowBackgroundColors = true
    tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("col")))
    tableView.selectionHighlightStyle = .none

    coercePatchSourcesAndViewsIntoTableViewData()

    NotificationCenter.default.addObserver(self, selector: #selector(coercePatchSourcesAndViewsIntoTableViewData), name: Notification.Name.DESystemUpdatedNotification, object: nil)
  }

  private func setCurrentRowDataAndReload() {
    currentRowData = rowData.filter { (datum) in
      viewState == .shared ? datum.type == .npm : datum.type == .shared || datum.type == .user
    }
    .sorted(by: { (lhs, rhs) -> Bool in
      lhs.name < rhs.name
    })

    tableView.reloadData()
  }

  private func dateDisplayFor(url: URL?) -> String? {
    if url == nil {
      return nil
    }
    if let packageJSONURL: URL = url?.appendingPathComponent("info.json") {
      let path = packageJSONURL.path
      let fileDict = try? FileManager.default.attributesOfItem(atPath: path) as Dictionary
      if let modDate = fileDict?[.modificationDate] as? Date {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "'Published' MMMM d',' yyyy 'at' h:mm a"
        return dateFormatter.string(from: modDate)
      }
    }
    return nil
  }

  private static func grayscale(image: NSImage) -> NSImage {
    let context = CIContext(options: nil)
    if let filter = CIFilter(name: "CIPhotoEffectTonal") {
      if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
        filter.setValue(CIImage(cgImage: cgImage), forKey: kCIInputImageKey)
      }
      if let output = filter.outputImage {
        if let cgImage = context.createCGImage(output, from: output.extent) {
          return NSImage(cgImage: cgImage, size: image.size)
        }
      }
    }
    return image
  }

  @objc private func coercePatchSourcesAndViewsIntoTableViewData() {
    componentStore.componentStoreGetLibraryInstallations { [weak self] (installations, error) in
      guard let self else {
        return
      }

      // Add shared libraries from the patch library for Local Components section.
      var urlToData: [String: DEPackageRowData] = self.patchLibrary.currentSources().filter { src in
        // Grab shared libraries from the patch library. If we are in the warning period for removing old migrations, then also show User library.
        src.type == .shared || (src.type == .user && DiamondEngineWrapper.origamiFileVersionWarningMinimumToUpdate() > 0)
      }.reduce([String: DEPackageRowData]()) { (dict, src) in
        guard let baseURL = src.baseURL else {
          return dict
        }
        guard let path = src.baseURL?.path else {
          return dict
        }

        var dict = dict
        dict[path] = DEPackageRowData(
          systemID: nil,
          name: self._getSystemName(for: baseURL) ?? src.localizedName,
          type: src.type,
          version: nil,
          latest: nil,
          baseURL: baseURL as URL,
          modDateStr: self.dateDisplayFor(url: baseURL as URL),
          loaded: true
        )
        return dict
      }

      // Add libraries from the component store for Installed Components section.
      for installation in installations {
        urlToData[installation.url.path] = DEPackageRowData(
          systemID: installation.systemID,
          name: self._getSystemName(for: installation.url) ?? installation.url.deletingPathExtension().lastPathComponent,
          type: .npm,
          version: installation.info.semanticVersion.toString(),
          latest: nil,
          baseURL: installation.url,
          modDateStr: self.dateDisplayFor(url: installation.url),
          loaded: installation.enabled
        )
      }

      self.rowData = Array(urlToData.values)
    }
  }

  public final class _ParsedSystemInfo: NSObject, Decodable {
    var name: String

    private enum CodingKeys: String, CodingKey {
      case name = "name"
    }

    public required init(from decoder: Decoder) throws {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      name = try container.decode(String.self, forKey: .name)
    }
  }

  private func _getSystemName(for url: URL) -> String? {
    let packageJSONURL: URL = url.appendingPathComponent("info.json")
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: packageJSONURL.path), options: .mappedIfSafe) else {
      return nil
    }
    let decoder = JSONDecoder()
    let systemInfo = try? decoder.decode(_ParsedSystemInfo.self, from: data)
    return systemInfo?.name
  }

  public func numberOfRows(in tableView: NSTableView) -> Int {
    return currentRowData.count
  }

  // MARK: DEPackageRowViewDelegate

  func toggleSystem(on: Bool, row: Int) {
    if row < 0 || row > currentRowData.count {
      DEReportMustFix("Attempted to toggle enabled state of library with an invalid row referenced.")
      return
    }

    currentRowData[row].loaded = on

    let datum = currentRowData[row]
    guard let systemID = datum.systemID else {
      DEReportMustFix("Attempted to toggle enabled state of library with no systemID specified.")
      return
    }

    componentStore.componentStoreSetEnabled(on, forInstalledLibraryID: systemID)

    let baseURL = datum.baseURL as NSURL
    if on {
      patchLibrary.addComponentStoreSourceWithBaseURL(baseURL)
    } else {
      patchLibrary.removeComponentStoreSourceWithBaseURL(baseURL)
    }

    tableView.reloadData(forRowIndexes: [row], columnIndexes: [0])
  }

  func uninstall(row: Int) {
    if row < 0 || row >= currentRowData.count {
      DEReportMustFix("Attempted to uninstall library with an invalid row referenced.")
      return
    }

    let datum = currentRowData[row]
    guard let systemID = datum.systemID else {
      DEReportMustFix("Attempted to uninstall library with no systemID specified.")
      return
    }

    componentStore.componentStoreUninstallLibraryID(systemID) { [weak self] (error) in
      guard let self else {
        return
      }
      if error == nil {
        self.patchLibrary.removeComponentStoreSourceWithBaseURL(datum.baseURL as NSURL)
        self.rowData = self.rowData.filter({ $0.name != datum.name })
      }
    }
  }

  func updateFileVersion(row: Int) {
    if row < 0 || row >= currentRowData.count {
      DEReportMustFix("Attempted to update installed library with an invalid row referenced.")
      return
    }

    let datum = currentRowData[row]

    updateDelegate?.update(datum.baseURL as NSURL) { [weak self] (success) in
      DispatchQueue.main.async {
        guard let self else { return }
        self.tableView.reloadData(forRowIndexes: [row], columnIndexes: [0])
      }
    }
  }

  @objc private func needsUpdate(path: NSURL) -> Bool {
    if let delegate = updateDelegate {
      return delegate.needsUpdate(libraryPath: path)
    }
    return false
  }

  // MARK: NSTableViewDelegate

  public func tableView(
    _ tableView: NSTableView,
    viewFor tableColumn: NSTableColumn?,
    row: Int
  ) -> NSView? {
    let viewStateCellID = NSUserInterfaceItemIdentifier(viewState.rawValue)
    var reusableCell = tableView.makeView(withIdentifier: viewStateCellID, owner: self) as? DEPackageRowView
    if reusableCell == nil {
      let cellWidth = tableColumn?.width ?? tableView.frame.width
      let frame = NSRect(x: 0, y: 0, width: cellWidth, height: tableView.rowHeight)
      if viewState == .local {
        reusableCell = DELocalPackageRowView(frame: frame)
      } else {
        reusableCell = DESharedPackageRowView(frame: frame)
      }
      reusableCell?.identifier = viewStateCellID
    } else {
      guard let reusableCell else {
        return nil
      }
      reusableCell.frame = NSRect(x: 0, y: 0, width: reusableCell.frame.width, height: reusableCell.frame.height)
    }
    guard let cell = reusableCell else {
      return nil
    }
    let data = currentRowData[row]
    cell.row = row
    cell.delegate = self
    cell.name.stringValue = data.name
    if let refinedCell = cell as? DELocalPackageRowView {
      refinedCell.subtext.textColor = NSColor.deTextSecondary()
      refinedCell.subtext.stringValue = (data.baseURL.path as NSString).abbreviatingWithTildeInPath
      refinedCell.imageView.image = NSWorkspace.shared.icon(forFile: data.baseURL.path)
      if DiamondEngineWrapper.origamiFileVersionWarningMinimumToUpdate() > 0 {
        refinedCell.needsUpdate = self.needsUpdate(path: data.baseURL as NSURL)
      }
    } else if let refinedCell = cell as? DESharedPackageRowView {
      refinedCell.subtext.stringValue = data.modDateStr ?? ""
      refinedCell.version.stringValue = data.version ?? ""
      refinedCell.imageView.image = data.loaded ? enabledPkgImage : disabledPkgImage
      refinedCell.enabled = data.loaded
    }
    return cell
  }

  public func tableViewSelectionIsChanging(_ notification: Notification) {
    if viewState == .shared { return }
    for i in 0..<tableView.numberOfRows {
      guard let view = tableView.view(atColumn: 0, row: i, makeIfNecessary: false) as? DELocalPackageRowView else {
        continue
      }
      view.subtext.textColor = i == tableView.selectedRow ? NSColor.white : NSColor.deTextSecondary()
    }
  }

  public func tableViewSelectionDidChange(_ notification: Notification) {
    if viewState == .shared { return }
    if tableView.selectedRow == -1 {
      delegate?.didDeselectRow()
    } else {
      delegate?.didSelectRow()
    }
  }

  // MARK: Action handlers

  @objc func addOrRemoveLocalPackage(selector: NSSegmentedControl) {
    if selector.selectedSegment == 0 { // add
      let openPanel = NSOpenPanel()
      openPanel.canChooseDirectories = true
      openPanel.canChooseFiles = true
      openPanel.allowedContentTypes = [UTType(filenameExtension: "origami-system")].compactMap { $0 }
      openPanel.title = NSLocalizedString(
        "Select Patch Source",
        comment: "Title for finder modal when selecting a system/package to add")
      openPanel.begin(completionHandler: { [weak self] (result) in
        guard let self else { return }
        guard let url = openPanel.url else { return }
        if result == NSApplication.ModalResponse.OK {
          self.patchLibrary.addLocalSourceWithBaseURL(url as NSURL)
          self.patchLoader.loadSystemDocumentAtURL(url as NSURL, completion: nil)
          self.coercePatchSourcesAndViewsIntoTableViewData()
        }
      })
    } else { // remove
      if tableView.selectedRow != -1 && tableView.selectedRow < currentRowData.count {
        patchLibrary.removeLocalSourceWithBaseURL(currentRowData[tableView.selectedRow].baseURL as NSURL)
        tableView.deselectRow(tableView.selectedRow)
        coercePatchSourcesAndViewsIntoTableViewData()
      }
    }
  }
}
