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

import CoreGraphics
import Foundation

@objc public class DESemaphoreDocument: NSObject, Codable {
  @objc public var version: Int
  @objc public var layers: DESemaphoreLayerArray
  @objc public var images: [DESemaphoreImage]
  @objc public var density: NullableFloat?
  var metadata: DESemaphoreDocumentMetadata?
  @objc public var pasteSource: String?
  @objc public var stats: DESemaphoreStats?

  @objc public class func create(data: Data) -> DESemaphoreDocument? {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    do {
      return try decoder.decode(DESemaphoreDocument.self, from: data)
    } catch {
      print("Invalid semaphore document: \(error)")
    }
    return nil
  }
}

@objc public class NullableFloat: NSObject, Codable {
  @objc public var val: NSNumber?

  public required init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let float = try? container.decode(Float.self) {
      val = NSNumber(value: float)
    } else {
      val = nil
    }
  }

  public func encode(to encoder: Encoder) throws {
    var singleValContainer = encoder.singleValueContainer()
    try singleValContainer.encode(val?.floatValue)
  }

  init(float: Float) {
    val = NSNumber(value: float)
  }
}

@objc public class NullableInt: NSObject, Codable {
  @objc public var val: NSNumber?

  public required init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let int = try? container.decode(Int.self) {
      val = NSNumber(value: int)
    } else {
      val = nil
    }
  }

  public func encode(to encoder: Encoder) throws {
    var singleValContainer = encoder.singleValueContainer()
    try singleValContainer.encode(val?.intValue)
  }
}

@objc public class NullableBool: NSObject, Codable {
  @objc public var val: NSNumber?

  public required init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let bool = try? container.decode(Bool.self) {
      val = NSNumber(value: bool)
    } else {
      val = nil
    }
  }

  public func encode(to encoder: Encoder) throws {
    var singleValContainer = encoder.singleValueContainer()
    try singleValContainer.encode(val?.boolValue)
  }

  @objc public init(boolean: Bool) {
    val = NSNumber(value: boolean)
  }
}

@objc public class DESemaphoreStats: NSObject, Codable {
  @objc public var duration: NullableInt?
  @objc public var numberOfLayers: NullableInt?
  @objc public var numberOfImages: NullableInt?
  @objc public var tool: String?

  @objc public func toDict() -> [String: Any] {
    let encoder = JSONEncoder()

    do {
      let data = try encoder.encode(self)
      return try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] ?? [String: Any]()
    } catch {
      print("toDict failed to serialize: \(error)\nReturning empty dictionary")
      return [String: Any]()
    }
  }
}

struct DESemaphoreDocumentMetadata: Codable {
  var artboard: DESemaphoreDimension
}

@objc public class DESemaphoreRect: NSObject, Codable {
  @objc public var x: CGFloat
  @objc public var y: CGFloat
  @objc public var width: CGFloat
  @objc public var height: CGFloat

  @objc public func toCGRect() -> CGRect {
    return CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height))
  }
}

struct DESemaphoreDimension: Codable {
  var height: Float
  var width: Float
}

@objc public class DESemaphoreBorder: NSObject, Codable {
  @objc public var type: String // color, gradient
  @objc public var thickness: Float
  @objc public var position: String // inside, center, outside
  @objc var dashes: [NullableFloat]?
  @objc public var color: DESemaphoreColor?
  @objc public var gradient: DESemaphoreGradient?
  @objc var lineCapStyle: NullableInt?
  @objc var lineJoinStyle: NullableInt?
}

@objc public class DESemaphoreLayout: NSObject, Codable {
  @objc public var isEnabled: NullableBool?
  @objc public var position: String? // relative, absolute
  @objc public var width: NullableFloat?
  @objc public var height: NullableFloat?
  @objc var flex: NullableFloat?
  @objc public var minWidth: NullableFloat?
  @objc public var minHeight: NullableFloat?
  @objc public var maxWidth: NullableFloat?
  @objc public var maxHeight: NullableFloat?
  var flexDirection: DESemaphoreLayoutFlexDirection?
  var flexWrap: DESemaphoreLayoutFlexWrap?
  var justifyContent: DESemaphoreLayoutJustifyContent?
  var alignItems: DESemaphoreLayoutAlignItems?
  var alignSelf: DESemaphoreLayoutAlignItems?
  @objc var marginLeft: NullableFloat?
  @objc var marginTop: NullableFloat?
  @objc var marginRight: NullableFloat?
  @objc var marginBottom: NullableFloat?
  @objc var paddingLeft: NullableFloat?
  @objc var paddingTop: NullableFloat?
  @objc var paddingRight: NullableFloat?
  @objc var paddingBottom: NullableFloat?

  @objc func copy(withZone: NSZone? = nil) -> DESemaphoreLayout? {
    let encoder = JSONEncoder()
    guard let data = try? encoder.encode(self) else {
      return nil
    }
    let decoder = JSONDecoder()
    return try? decoder.decode(DESemaphoreLayout.self, from: data)
  }
}

@objc public class DESemaphoreLayer: NSObject, Codable {
  var type: DESemaphoreLayerType
  @objc public var name: String
  @objc public var frame: DESemaphoreRect
  @objc public var layout: DESemaphoreLayout?
  @objc public var border: DESemaphoreBorder?
  @objc public var borders: [DESemaphoreBorder]?
  @objc public var fill: DESemaphoreFill?
  @objc public var fills: [DESemaphoreFill]?
  @objc public var gradientFill: DESemaphoreFill?
  @objc public var gradientLayerType: String?
  @objc public var gradientBorder: DESemaphoreBorder?
  @objc public var gradientBorders: [DESemaphoreBorder]?
  @objc public var innerShadows: [DESemaphoreShadow]?
  @objc public var shadows: [DESemaphoreShadow]?
  @objc public var effects: [DESemaphoreEffect]?
  @objc public var isFlippedHorizontal: NullableBool?
  @objc public var isFlippedVertical: NullableBool?
  @objc var locked: NullableBool?
  @objc public var visible: NullableBool?
  @objc public var mask: NullableBool?
  var maskType: DESemaphoreLayerMaskType?
  @objc public var maskTypeValue: String? {
    get { maskType?.rawValue }
    set { maskType = newValue.flatMap(DESemaphoreLayerMaskType.init(rawValue:)) }
  }
  @objc public var rasterizationReason: String?
  @objc public var blendMode: String?
  @objc public var opacity: NullableFloat?
  @objc public var rotation: NullableFloat?
  @objc public var metadata: DESemaphoreLayerMetadata?
  @objc var markers: [Int]?
  @objc public var ignoreMask: NullableBool?

  @objc public func toDict() -> [String: Any] {
    let encoder = JSONEncoder()

    do {
      let data = try encoder.encode(self)
      guard let jsonArray = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
        return [:]
      }
      return jsonArray
    } catch {
      print("toDict failed to serialize: \(error)\nReturning empty dictionary")
      return [String: Any]()
    }
  }

  @objc func copy(withZone: NSZone? = nil) -> DESemaphoreLayer? {
    let encoder = JSONEncoder()
    guard let data = try? encoder.encode(self) else {
      return nil
    }
    let decoder = JSONDecoder()
    let subclassType = DESemaphoreLayer.subclassType(forLayerType: self.type)
    return try? decoder.decode(subclassType, from: data)
  }

  @objc func mutableCopy(withZone: NSZone? = nil) -> DESemaphoreLayer? {
    return self.copy()
  }

  @objc public class func create(data: Data, layerType: String) -> DESemaphoreLayer? {
    guard let layerTypeEnum = DESemaphoreLayerType(rawValue: layerType) else {
      print("'\(layerType)' is not a recognized semaphore layer type")
      return nil
    }
    let subclassType = DESemaphoreLayer.subclassType(forLayerType: layerTypeEnum)
    let decoder = JSONDecoder()
    do {
      return try decoder.decode(subclassType, from: data)
    } catch {
      print("Invalid semaphore layer: \(error)")
      return nil
    }
  }

  class func subclassType(forLayerType: DESemaphoreLayerType) -> DESemaphoreLayer.Type {
    switch forLayerType {
    case .artboard:
      return DESemaphoreArtboardLayer.self
    case .ellipse:
      return DESemaphoreEllipseLayer.self
    case .group:
      return DESemaphoreGroupLayer.self
    case .rectangle:
      return DESemaphoreRectangleLayer.self
    case .shape:
      return DESemaphoreShapeLayer.self
    case .text:
      return DESemaphoreTextLayer.self
    }
  }
}

@objc public class DESemaphoreLayerArray: NSObject, Codable {

  public var layers: [DESemaphoreLayer]

  enum DESemaphoreLayerTypeKey: CodingKey {
    case type
  }

  public required init(from decoder: Decoder) throws {
    var layersArrayForType = try decoder.unkeyedContainer()
    layers = [DESemaphoreLayer]()
    var layersArray = layersArrayForType
    while !layersArray.isAtEnd {
      let layer = try layersArrayForType.nestedContainer(keyedBy: DESemaphoreLayerTypeKey.self)
      let type = try layer.decode(DESemaphoreLayerType.self, forKey: DESemaphoreLayerTypeKey.type)
      let layerSubclassType = DESemaphoreLayer.subclassType(forLayerType: type)
      layers.append(try layersArray.decode(layerSubclassType))
    }
  }

  @objc public init(layers: [DESemaphoreLayer]) {
    self.layers = layers
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.unkeyedContainer()
    for layer in layers {
      try container.encode(layer)
    }
  }

  @objc subscript(index: Int) -> DESemaphoreLayer {
    get {
      return layers[index]
    }
    set(newElm) {
      layers.insert(newElm, at: index)
    }
  }

  @objc public func forEach(layerFunc: (DESemaphoreLayer) -> Void) {
    for layer in layers {
      layerFunc(layer)
    }
  }

  @objc public func count() -> Int {
    return layers.count
  }

  @objc public func val() -> [DESemaphoreLayer] {
    return layers
  }
}

@objc public class DESemaphoreLayersLayer: DESemaphoreLayer {
  @objc public var layers: DESemaphoreLayerArray?

  private enum CodingKeys: CodingKey {
    case layers
  }

  public required init(from decoder: Decoder) throws {
    try super.init(from: decoder)
    let container = try decoder.container(keyedBy: CodingKeys.self)
    layers = try container.decode(DESemaphoreLayerArray.self, forKey: .layers)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(layers, forKey: .layers)
  }
}

@objc public class DESemaphoreArtboardLayer: DESemaphoreLayersLayer {
  var platform: DESemaphoreArtboardLayerPlatform?
  @objc public var density: NullableFloat?
  var isBackground: Bool?
  @objc public var system: String?
  @objc public var clip: NullableBool?
  @objc var corners: DECorners?
  @objc public var cornerRadius: NullableFloat? { return corners?.cornerRadius }
  @objc public var cornerRadii: [NullableFloat]? { return corners?.cornerRadii }
  @objc public var cornerSmoothing: NullableFloat? { return corners?.cornerSmoothing }

  private enum CodingKeys: CodingKey {
    case platform, density, isBackground, system, clip
  }

  public required init(from decoder: Decoder) throws {
    try super.init(from: decoder)
    corners = try? DECorners(from: decoder)
    let container = try decoder.container(keyedBy: CodingKeys.self)
    platform = try? container.decode(DESemaphoreArtboardLayerPlatform.self, forKey: .platform)
    density = try? container.decode(NullableFloat.self, forKey: .density)
    isBackground = try? container.decode(Bool.self, forKey: .isBackground)
    system = try? container.decode(String.self, forKey: .system)
    clip = try? container.decode(NullableBool.self, forKey: .clip)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    try corners?.encode(to: encoder)
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(platform, forKey: .platform)
    try container.encodeIfPresent(density, forKey: .density)
    try container.encodeIfPresent(isBackground, forKey: .isBackground)
    try container.encodeIfPresent(system, forKey: .system)
    try container.encodeIfPresent(clip, forKey: .clip)
  }
}

@objc public class DESemaphoreEllipseLayer: DESemaphoreLayer {
  @objc public class func from(layer: DESemaphoreLayer) -> DESemaphoreLayer {
    let encoder = JSONEncoder()
    do {
      let data = try encoder.encode(layer)
      let decoder = JSONDecoder()
      let ellipse = try decoder.decode(DESemaphoreEllipseLayer.self, from: data)
      ellipse.type = .ellipse
      return ellipse
    } catch {
      print("Failed to convert '\(layer.name)' layer to a DESemaphoreEllipseLayer. Returning original layer.")
      return layer
    }
  }
}

@objc public class DECorners: NSObject, Codable {
  @objc public var cornerRadius: NullableFloat?
  @objc public var cornerRadii: [NullableFloat]?
  @objc public var cornerSmoothing: NullableFloat?

  private enum CodingKeys: CodingKey {
    case cornerRadius, cornerRadii, cornerSmoothing
  }

  public required init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    cornerRadius = try? container.decode(NullableFloat.self, forKey: .cornerRadius)
    if var corners = try? container.nestedUnkeyedContainer(forKey: .cornerRadii) {
      cornerRadii = []
      while !corners.isAtEnd {
        let corner = try corners.decode(NullableFloat.self)
        cornerRadii?.append(corner)
      }
    }
    cornerSmoothing = try? container.decode(NullableFloat.self, forKey: .cornerSmoothing)
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(cornerRadius, forKey: .cornerRadius)
    try container.encodeIfPresent(cornerRadii, forKey: .cornerRadii)
    try container.encodeIfPresent(cornerSmoothing, forKey: .cornerSmoothing)
  }
}

@objc public class DESemaphoreGroupLayer: DESemaphoreLayersLayer {
  @objc public var boundsType: String?
  @objc public var clip: NullableBool?
  @objc var corners: DECorners?
  @objc public var cornerRadius: NullableFloat? { return corners?.cornerRadius }
  @objc public var cornerRadii: [NullableFloat]? { return corners?.cornerRadii }
  @objc public var cornerSmoothing: NullableFloat? { return corners?.cornerSmoothing }

  @objc(copyCornersFromRectangle:)
  public func copyCorners(from rectangle: DESemaphoreRectangleLayer) {
    guard let sourceCorners = rectangle.corners,
      let data = try? JSONEncoder().encode(sourceCorners)
    else {
      corners = nil
      return
    }
    corners = try? JSONDecoder().decode(DECorners.self, from: data)
  }

  private enum CodingKeys: CodingKey {
    case boundsType, clip
  }

  public required init(from decoder: Decoder) throws {
    try super.init(from: decoder)
    corners = try? DECorners(from: decoder)
    let container = try decoder.container(keyedBy: CodingKeys.self)
    boundsType = try? container.decode(String.self, forKey: .boundsType)
    clip = try? container.decode(NullableBool.self, forKey: .clip)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    try self.corners?.encode(to: encoder)
  }
}

@objc public class DESemaphoreRectangleLayer: DESemaphoreLayer {
  @objc var corners: DECorners?
  @objc public var cornerRadius: NullableFloat? { return corners?.cornerRadius }
  @objc public var cornerRadii: [NullableFloat]? { return corners?.cornerRadii }
  @objc public var cornerSmoothing: NullableFloat? { return corners?.cornerSmoothing }

  @objc public func clearCorners() {
    corners = nil
  }

  public required init(from decoder: Decoder) throws {
    try super.init(from: decoder)
    corners = try? DECorners(from: decoder)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    try self.corners?.encode(to: encoder)
  }

  @objc public class func from(layer: DESemaphoreLayer) -> DESemaphoreLayer {
    do {
      let layerData = try JSONEncoder().encode(layer)
      let rectLayer = try JSONDecoder().decode(DESemaphoreRectangleLayer.self, from: layerData)
      rectLayer.type = .rectangle
      return rectLayer
    } catch {
      print("Failed to convert '\(layer.name)' layer to a DESemaphoreRectangleLayer. Returning original layer.")
      return layer
    }
  }

  @objc public class func from(ellipse: DESemaphoreEllipseLayer) -> DESemaphoreRectangleLayer? {
    var ellipseDict = ellipse.toDict()
    ellipseDict["cornerRadius"] = ellipse.frame.width / 2.0
    do {
      let rectData = try JSONSerialization.data(withJSONObject: ellipseDict)
      let layer = try JSONDecoder().decode(DESemaphoreRectangleLayer.self, from: rectData)
      return layer
    } catch {
      print("Failed to convert DESemaphoreEllipseLayer '\(ellipse.name)' to a DESemaphoreRectangleLayer. Returning nil.")
      return nil
    }
  }
}

@objc public class DESemaphoreShapeLayer: DESemaphoreLayer {
  @objc public var path: [DESemaphorePathCommand]?

  private enum CodingKeys: CodingKey {
    case path
  }

  public required init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    path = []
    if var pathCommands = try? container.nestedUnkeyedContainer(forKey: .path) {
      while !pathCommands.isAtEnd {
        let pathCommand = try pathCommands.decode(DESemaphorePathCommand.self)
        path?.append(pathCommand)
      }
    }
    try super.init(from: decoder)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(path, forKey: .path)
  }
}

@objc public enum DESemaphoreTextAlignmentHorizontal: Int, RawRepresentable, Codable {
  case left, center, right, justified, natural

  public typealias RawValue = String

  public var rawValue: RawValue {
    switch self {
    case .left:
      return "left"
    case .center:
      return "center"
    case .right:
      return "right"
    case .justified:
      return "justified"
    case .natural:
      return "natural"
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "left":
      self = .left
    case "center":
      self = .center
    case "right":
      self = .right
    case "justified":
      self = .justified
    case "natural":
      self = .natural
    default:
      return nil
    }
  }
}

@objc public enum DESemaphoreTextAlignmentVertical: Int, RawRepresentable, Codable {
  case top, center, bottom

  public typealias RawValue = String

  public var rawValue: RawValue {
    switch self {
    case .top:
      return "top"
    case .center:
      return "center"
    case .bottom:
      return "bottom"
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "top":
      self = .top
    case "center":
      self = .center
    case "bottom":
      self = .bottom
    default:
      return nil
    }
  }
}

@objc public enum DESemaphoreLeadingTrim: Int, RawRepresentable, Codable {
  case none, capHeight

  public typealias RawValue = String

  public var rawValue: RawValue {
    switch self {
    case .none:
      return "none"
    case .capHeight:
      return "capHeight"
    }
  }

  public init?(rawValue: String) {
    switch rawValue {
    case "none":
      self = .none
    case "capHeight":
      self = .capHeight
    default:
      return nil
    }
  }
}

@objc public class DESemaphoreTextLayer: DESemaphoreLayer {
  @objc public var value: String
  @objc public var baseline: NullableFloat?
  @objc public var textColor: DESemaphoreColor?
  @objc public var fontPostscriptName: String?
  @objc public var fontFamily: String?
  @objc public var fontSize: NullableFloat?
  @objc public var fontWeight: NullableInt?
  @objc public var lineSpacing: NullableFloat?
  @objc public var paragraphSpacing: NullableFloat?
  @objc public var characterSpacing: NullableFloat?
  @objc public var attributeRuns: [DESemaphoreAttributeRun]?
  @objc public var textAlignmentHorizontal: DESemaphoreTextAlignmentHorizontal // defaults to .left
  @objc public var textAlignmentVertical: DESemaphoreTextAlignmentVertical // defaults to .top
  @objc public var leadingTrim: DESemaphoreLeadingTrim // defaults to .none

  private enum CodingKeys: CodingKey {
    case value,
      baseline,
      textColor,
      fontPostscriptName,
      fontFamily,
      fontSize,
      fontWeight,
      lineSpacing,
      paragraphSpacing,
      characterSpacing,
      attributeRuns,
      textAlignmentHorizontal,
      textAlignmentVertical,
      textAlignment, // backwards compatibility -- not trying to increment Swift version
      leadingTrim
  }

  public required init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    value = try container.decode(String.self, forKey: .value)

    baseline = try? container.decodeIfPresent(NullableFloat.self, forKey: .baseline)
    textColor = try? container.decode(DESemaphoreColor.self, forKey: .textColor)
    fontPostscriptName = try? container.decode(String.self, forKey: .fontPostscriptName)
    fontFamily = try? container.decode(String.self, forKey: .fontFamily)
    fontSize = try? container.decode(NullableFloat.self, forKey: .fontSize)
    fontWeight = try? container.decode(NullableInt.self, forKey: .fontWeight)
    lineSpacing = try? container.decode(NullableFloat.self, forKey: .lineSpacing)
    paragraphSpacing = try? container.decode(NullableFloat.self, forKey: .paragraphSpacing)
    characterSpacing = try? container.decode(NullableFloat.self, forKey: .characterSpacing)
    if var attributes = try? container.nestedUnkeyedContainer(forKey: .attributeRuns) {
      attributeRuns = []
      while !attributes.isAtEnd {
        let attribute = try attributes.decode(DESemaphoreAttributeRun.self)
        attributeRuns?.append(attribute)
      }
    }

    if let horizontal = try? container.decode(
      DESemaphoreTextAlignmentHorizontal.self,
      forKey: .textAlignmentHorizontal)
    {
      textAlignmentHorizontal = horizontal
    } else if let horizontal = try? container.decode(
      DESemaphoreTextAlignmentHorizontal.self,
      forKey: .textAlignment)
    {
      textAlignmentHorizontal = horizontal
    } else {
      textAlignmentHorizontal = .left
    }

    if let vertical = try? container.decode(
      DESemaphoreTextAlignmentVertical.self,
      forKey: .textAlignmentVertical)
    {
      textAlignmentVertical = vertical
    } else {
      textAlignmentVertical = .top
    }

    if let leadingTrim_ = try? container.decode(
      DESemaphoreLeadingTrim.self,
      forKey: .leadingTrim)
    {

      leadingTrim = leadingTrim_
    } else {
      leadingTrim = .none
    }
    try super.init(from: decoder)
  }

  override public func encode(to encoder: Encoder) throws {
    try super.encode(to: encoder)
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(value, forKey: .value)
    try container.encodeIfPresent(baseline, forKey: .baseline)
    try container.encodeIfPresent(textColor, forKey: .textColor)
    try container.encodeIfPresent(fontPostscriptName, forKey: .fontPostscriptName)
    try container.encodeIfPresent(fontFamily, forKey: .fontFamily)
    try container.encodeIfPresent(fontSize, forKey: .fontSize)
    try container.encodeIfPresent(fontWeight, forKey: .fontWeight)
    try container.encodeIfPresent(lineSpacing, forKey: .lineSpacing)
    try container.encodeIfPresent(paragraphSpacing, forKey: .paragraphSpacing)
    try container.encodeIfPresent(characterSpacing, forKey: .characterSpacing)
    if let attributeRuns {
      var attrRunsContainer = container.nestedUnkeyedContainer(forKey: .attributeRuns)
      for attr in attributeRuns {
        try attrRunsContainer.encode(attr)
      }
    }
    try container.encode(textAlignmentHorizontal, forKey: .textAlignmentHorizontal)
    try container.encode(textAlignmentHorizontal, forKey: .textAlignment)
    try container.encode(textAlignmentVertical, forKey: .textAlignmentVertical)
    try container.encode(leadingTrim, forKey: .leadingTrim)
  }

  @objc public func setFillTextColor(_ color: DESemaphoreColor?) {
    textColor = color
    attributeRuns?.forEach { $0.textColor = color }
  }
}

@objc public class DESemaphoreImage: NSObject, Codable {
  @objc public var data: String?
  @objc public var url: String?
  @objc public var width: Float
  @objc public var height: Float
  @objc public var density: NullableFloat?

  @objc public func toDict() -> [String: Any] {
    let encoder = JSONEncoder()

    do {
      let data = try encoder.encode(self)
      return try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] ?? [String: Any]()
    } catch {
      print("toDict failed to serialize: \(error)\nReturning empty dictionary")
      return [String: Any]()
    }
  }
}

@objc public class DESemaphoreLayerMetadata: NSObject, Codable {
  @objc var id: String?
  @objc public var layout: DESemaphoreLayerMetadataLayout?
  @objc var slice: DESemaphoreRect?
  var shapegroup: Bool?
  @objc public var glyph: DESemaphoreGlyph?
  var component: DESemaphoreComponent?
  @objc public var sketch: DESemaphoreSketch?
}

@objc public class DESemaphoreLayerMetadataLayout: NSObject, Codable {
  @objc public var isEnabled: NullableBool?
  @objc public var alignmentX: String?
  @objc public var alignmentY: String?
  @objc public var anchorX: String?
  @objc public var anchorY: String?
  @objc public var bottom: NullableFloat?
  @objc public var direction: String?
  @objc public var height: String?
  var isBounds: Bool?
  @objc public var left: NullableFloat?
  @objc public var margin: [NullableFloat]?
  @objc public var padding: [NullableFloat]?
  @objc public var position: String? // relative, absolute
  @objc public var right: NullableFloat?
  @objc public var spaceBetweenX: NullableBool?
  @objc public var spaceBetweenY: NullableBool?
  @objc public var spacingX: NullableFloat?
  @objc public var spacingY: NullableFloat?
  @objc public var stack: String?
  @objc public var top: NullableFloat?
  @objc public var width: String?
  @objc var boundsOpacity: NullableFloat?
}

@objc public class DESemaphoreGlyph: NSObject, Codable {
  @objc var type: String?
  @objc var set: String?
  @objc var name: String?
  @objc var size: NullableFloat?
  @objc var density: NullableFloat?
  @objc var style: String?
  @objc var url: String?
  @objc public var image: NullableInt? // index corresponding to images array in doc
  @objc public var fill: DESemaphoreFill?
}

struct DESemaphoreComponent: Codable {
  var category: NullableInt?
  var platform: String
  var element: String
  var variant: String
  var size: String
  var option: String
  var state: String
  var version: String?
}

@objc public class DESemaphoreSketch: NSObject, Codable {
  @objc public dynamic var textBehaviour: DESemaphoreTextBehavior = DESemaphoreTextBehavior.unknown // is this default?
  @objc var cornerRadiusString: String?
  var blur: DESemaphoreBlur?
}

@objc public class DESemaphoreGradient: NSObject, Codable {
  @objc public var type: String // linear, radial
  @objc public var startPosition: DESemaphorePoint
  @objc public var startColor: DESemaphoreColor
  @objc public var endPosition: DESemaphorePoint
  @objc public var endColor: DESemaphoreColor
  @objc public var stops: [DESemaphoreGradientStop]?
  @objc public var radialRatio: Float = 1.0

  required public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    type = try container.decode(String.self, forKey: .type)
    startPosition = try container.decode(DESemaphorePoint.self, forKey: .startPosition)
    startColor = try container.decode(DESemaphoreColor.self, forKey: .startColor)
    endPosition = try container.decode(DESemaphorePoint.self, forKey: .endPosition)
    endColor = try container.decode(DESemaphoreColor.self, forKey: .endColor)
    stops = try container.decodeIfPresent([DESemaphoreGradientStop].self, forKey: .stops)
    radialRatio = try container.decodeIfPresent(Float.self, forKey: .radialRatio) ?? 1.0
  }
}

@objc public class DESemaphoreFill: NSObject, Codable {
  @objc public var type: String? // color, gradient, image
  @objc public var color: DESemaphoreColor?
  @objc public var gradient: DESemaphoreGradient?
  @objc public var image: NullableInt? // corresponds to index in the images array
  @objc public var behavior: String? // fit, fill, stretch, tile
  @objc public var scalingFactor: NullableFloat? // Used only for tile behavior
  @objc public var cropFrame: DESemaphoreRect? // Used only for crop behavior
  @objc public var cropRotation: NullableFloat? // Used only for crop behavior
  @objc public var opacity: NullableFloat?
  @objc public var blendMode: String?
}

@objc public class DESemaphoreShadow: NSObject, Codable {
  @objc public var color: DESemaphoreColor
  @objc public var offset: DESemaphorePoint?
  @objc public var blur: NullableFloat?
  @objc var spread: NullableFloat?
}

@objc public class DESemaphoreEffect: NSObject, Codable {
  @objc public var type: String
  @objc public var visible: NullableBool?
  @objc public var radius: NullableFloat?
  @objc public var blurType: String?
  @objc public var maskImage: NullableInt?
  @objc public var color: DESemaphoreColor?
  @objc public var offset: DESemaphorePoint?
  @objc public var spread: NullableFloat?
  @objc public var blendMode: String?
  @objc public var showShadowBehindNode: NullableBool?
}

@objc public class DESemaphoreAttributeRun: NSObject, Codable {
  @objc var range: DESemaphoreRange
  @objc var textColor: DESemaphoreColor?
  @objc var fontPostscriptName: String
  @objc var fontSize: Float
  @objc var fontWeight: NullableInt?
  @objc var fontFamily: String?
  @objc var characterSpacing: NullableFloat?
  @objc var textTransform: String? // none, uppercase, lowercase
  @objc var underline: String? // none, single, double
  @objc var strikethrough: String? // none, single

  @objc public func toDict() -> [String: Any] {
    let encoder = JSONEncoder()

    do {
      let data = try encoder.encode(self)
      return try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] ?? [String: Any]()
    } catch {
      print("toDict failed to serialize: \(error)\nReturning empty dictionary")
      return [String: Any]()
    }
  }
}

@objc public class DESemaphoreGradientStop: NSObject, Codable {
  @objc public var position: Float
  @objc public var color: DESemaphoreColor

  enum CodingKeys: CodingKey {
    case position, color
  }

  public required init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    position = try container.decode(Float.self, forKey: .position)
    color = try container.decode(DESemaphoreColor.self, forKey: .color)
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(position, forKey: .position)
    try container.encode(color, forKey: .color)
  }
}

struct DESemaphoreBlur: Codable {
  var center: DESemaphorePoint
  var motionAngle: Float
  var radius: Float
  var type: Int
}

@objc public class DESemaphoreColor: NSObject, Codable {
  @objc public var r: Float
  @objc public var g: Float
  @objc public var b: Float
  @objc public var a: Float

  @objc public init(r: Float, g: Float, b: Float, a: Float) {
    self.r = r
    self.g = g
    self.b = b
    self.a = a
  }
}

// can't use CGPoint directly bc this property is nullable
@objc public class DESemaphorePoint: NSObject, Codable {
  @objc public var x: Float
  @objc public var y: Float

  init(x: Float, y: Float) {
    self.x = x
    self.y = y
  }

  @objc public func copy(offset: CGPoint) -> DESemaphorePoint {
    return DESemaphorePoint(x: self.x + Float(offset.x), y: self.y + Float(offset.y))
  }
}

@objc public class DESemaphorePathCommand: NSObject, Codable {
  @objc public var type: String // moveTo, lineTo, curveTo, closePath
  @objc public var point: DESemaphorePoint?
  @objc public var curveFrom: DESemaphorePoint?
  @objc public var curveTo: DESemaphorePoint?

  private enum CodingKeys: CodingKey {
    case type, point, curveFrom, curveTo
  }
}

@objc public class DESemaphoreRange: NSObject, Codable {
  @objc var location: UInt
  @objc var length: UInt

  init(location: UInt, length: UInt) {
    self.location = location
    self.length = length
  }
}

enum DESemaphoreArtboardLayerPlatform: String, Codable {
  case fb_lite = "FB Lite"
  case material = "Material"
  case www = "WWW"
  case ios = "iOS"
}

@objc public enum DESemaphoreTextBehavior: Int, Codable {
  case auto = 0
  case fixed = 1
  case unknown = 2
}

enum DESemaphoreLayerMaskType: String, Codable {
  case alpha, luminance, outline
}

enum DESemaphoreLayoutAlignItems: String, Codable {
  case flex_start = "flex-start"
  case flex_end = "flex-end"
  case
    center,
    stretch
}

enum DESemaphoreLayoutJustifyContent: String, Codable {
  case flex_start = "flex-start"
  case center
  case flex_end = "flex-end"
  case space_between = "space-between"
  case space_around = "space-around"
}

enum DESemaphoreLayoutFlexWrap: String, Codable {
  case
    wrap,
    nowrap
}

enum DESemaphoreLayoutFlexDirection: String, Codable {
  case
    column,
    grid,
    row
}

// objc does not need this (now) since it can check the subclass instance
enum DESemaphoreLayerType: String, Codable, CodingKey {
  case
    artboard,
    ellipse,
    group,
    rectangle,
    shape,
    text
}
