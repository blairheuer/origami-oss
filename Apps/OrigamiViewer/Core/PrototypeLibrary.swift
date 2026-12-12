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
import Observation

/// A prototype file: a `.origami` file (zipped bundle) or a `.diamond` bundle.
public struct Prototype: Identifiable, Hashable, Sendable {
  public enum Source: Sendable {
    /// In the app's Documents folder: imported, received from Studio or copied with Finder.
    case documents
    /// Bundled with the app.
    case sample
  }

  public let url: URL
  public let source: Source
  public let modificationDate: Date?
  public let byteCount: Int64

  public var id: URL { url }
  public var name: String { url.deletingPathExtension().lastPathComponent }
  public var fileName: String { url.lastPathComponent }
}

public enum PrototypeSortOrder: String, CaseIterable, Sendable {
  case lastViewed
  case name
}

public enum PrototypeLibraryError: LocalizedError, Equatable {
  case notAPrototype(String)
  case invalidName
  case nameTaken(String)
  case notInLibrary

  public var errorDescription: String? {
    switch self {
    case .notAPrototype(let name):
      return "\(name) is not an Origami prototype."
    case .invalidName:
      return "Enter a name without slashes."
    case .nameTaken(let name):
      return "A prototype named \(name) already exists."
    case .notInLibrary:
      return "This prototype can't be changed."
    }
  }
}

/// The prototypes on this device: plain files in the app's Documents folder plus the
/// bundled samples. There is no database; "last viewed" dates live in UserDefaults,
/// keyed by file name.
@MainActor
@Observable
public final class PrototypeLibrary {
  public static let prototypeExtensions: Set<String> = ["origami", "diamond"]
  static let lastViewedKey = "OrigamiViewerLastViewed"
  static let sortOrderKey = "OrigamiViewerSortOrder"

  /// Extracts the prototypes in a `.zip` archive (first URL) into a directory (second URL).
  public typealias ArchiveExtractor = (URL, URL) throws -> [URL]

  public let documentsURL: URL
  public let samplesURL: URL?
  public private(set) var prototypes: [Prototype] = []
  public private(set) var samples: [Prototype] = []

  public var sortOrder: PrototypeSortOrder {
    didSet {
      defaults.set(sortOrder.rawValue, forKey: Self.sortOrderKey)
      prototypes = sorted(prototypes)
    }
  }

  @ObservationIgnored private let defaults: UserDefaults
  @ObservationIgnored private let extractArchive: ArchiveExtractor
  @ObservationIgnored private let fileManager = FileManager.default

  public init(
    documentsURL: URL,
    samplesURL: URL?,
    defaults: UserDefaults = .standard,
    extractArchive: @escaping ArchiveExtractor
  ) {
    self.documentsURL = documentsURL
    self.samplesURL = samplesURL
    self.defaults = defaults
    self.extractArchive = extractArchive
    sortOrder = PrototypeSortOrder(rawValue: defaults.string(forKey: Self.sortOrderKey) ?? "") ?? .lastViewed
    reload()
  }

  public static func isPrototype(_ url: URL) -> Bool {
    prototypeExtensions.contains(url.pathExtension.lowercased())
  }

  /// Rescans the Documents folder and the samples.
  public func reload() {
    prototypes = sorted(scan(documentsURL, source: .documents))
    samples = samplesURL.map { scan($0, source: .sample) } ?? []
  }

  /// Copies (or moves) a prototype or a `.zip` of prototypes into Documents, replacing
  /// prototypes with the same file name. Returns the imported prototypes.
  @discardableResult
  public func importFile(at url: URL, move: Bool = false) throws -> [Prototype] {
    try fileManager.createDirectory(at: documentsURL, withIntermediateDirectories: true)
    var imported: [URL] = []
    if Self.isPrototype(url) {
      let destination = documentsURL.appendingPathComponent(url.lastPathComponent)
      if destination.standardizedFileURL != url.standardizedFileURL {
        try? fileManager.removeItem(at: destination)
        if move {
          try fileManager.moveItem(at: url, to: destination)
        } else {
          try fileManager.copyItem(at: url, to: destination)
        }
      }
      imported = [destination]
    } else if url.pathExtension.lowercased() == "zip" {
      imported = try extractArchive(url, documentsURL)
      if move {
        try? fileManager.removeItem(at: url)
      }
    } else {
      throw PrototypeLibraryError.notAPrototype(url.lastPathComponent)
    }
    reload()
    let names = Set(imported.map(\.lastPathComponent))
    return prototypes.filter { names.contains($0.fileName) }
  }

  /// Renames a prototype in Documents, keeping its extension.
  @discardableResult
  public func rename(_ prototype: Prototype, to newName: String) throws -> Prototype {
    guard prototype.source == .documents else {
      throw PrototypeLibraryError.notInLibrary
    }
    let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty, !name.contains("/"), !name.hasPrefix(".") else {
      throw PrototypeLibraryError.invalidName
    }
    let fileName = name + "." + prototype.url.pathExtension
    let destination = documentsURL.appendingPathComponent(fileName)
    if fileName != prototype.fileName {
      guard !fileManager.fileExists(atPath: destination.path) else {
        throw PrototypeLibraryError.nameTaken(name)
      }
      try fileManager.moveItem(at: prototype.url, to: destination)
      var viewed = lastViewedDates
      viewed[fileName] = viewed.removeValue(forKey: prototype.fileName)
      lastViewedDates = viewed
    }
    reload()
    return prototypes.first { $0.fileName == fileName }
      ?? Prototype(url: destination, source: .documents, modificationDate: nil, byteCount: 0)
  }

  public func delete(_ prototype: Prototype) throws {
    guard prototype.source == .documents else {
      throw PrototypeLibraryError.notInLibrary
    }
    try fileManager.removeItem(at: prototype.url)
    var viewed = lastViewedDates
    viewed[prototype.fileName] = nil
    lastViewedDates = viewed
    reload()
  }

  public func markViewed(_ prototype: Prototype, at date: Date = Date()) {
    var viewed = lastViewedDates
    viewed[prototype.fileName] = date
    lastViewedDates = viewed
    prototypes = sorted(prototypes)
  }

  public func lastViewed(_ prototype: Prototype) -> Date? {
    lastViewedDates[prototype.fileName]
  }

  /// Removes what the system leaves in Documents/Inbox after "Open in" (imports move files out).
  public func cleanUpInbox() {
    try? fileManager.removeItem(at: documentsURL.appendingPathComponent("Inbox"))
  }

  // MARK: - Private

  private var lastViewedDates: [String: Date] {
    get { defaults.dictionary(forKey: Self.lastViewedKey) as? [String: Date] ?? [:] }
    set { defaults.set(newValue, forKey: Self.lastViewedKey) }
  }

  private func sorted(_ items: [Prototype]) -> [Prototype] {
    let viewed = lastViewedDates
    return items.sorted { a, b in
      if sortOrder == .lastViewed {
        let da = viewed[a.fileName] ?? a.modificationDate ?? .distantPast
        let db = viewed[b.fileName] ?? b.modificationDate ?? .distantPast
        if da != db {
          return da > db
        }
      }
      return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }
  }

  private func scan(_ directory: URL, source: Prototype.Source) -> [Prototype] {
    let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey, .isDirectoryKey]
    let items =
      (try? fileManager.contentsOfDirectory(
        at: directory, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])) ?? []
    return items.filter(Self.isPrototype).map { url in
      let values = try? url.resourceValues(forKeys: Set(keys))
      return Prototype(
        url: url,
        source: source,
        modificationDate: values?.contentModificationDate,
        byteCount: values?.isDirectory == true ? directorySize(url) : Int64(values?.fileSize ?? 0))
    }
  }

  private func directorySize(_ url: URL) -> Int64 {
    var total: Int64 = 0
    let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey])
    while let file = enumerator?.nextObject() as? URL {
      total += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
    }
    return total
  }
}
