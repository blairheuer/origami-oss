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

#import <map>
#import <memory>
#import <optional>
#import <string>
#include <utility>
#import <vector>

#import <Foundation/Foundation.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEIdentifier.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <diamond/foundation/ComponentReference.h>
#import <diamond/foundation/editor_data.h>
#import <diamond/foundation/port_loop_behavior_generated.h>
#import <diamond/foundation/prototypes.h>
#import <diamond/foundation/render_layer_enums.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/value.h>

@class DEComposition;
@class DEDeviceInfo;
@class DELayer;
@class DEPatchContainer;
@class DEPatchLibrary;
@class DESystemInfoModel;
@class DEValue;

class DTComposition;
class DTMainComponent;
class DTBasicLayerComponent;
class DTSystem;

enum class DTPositionType : uint8_t {
  RELATIVE = 0,
  ABSOLUTE = 1,
  MIN = RELATIVE,
  MAX = ABSOLUTE,
};

struct DTPosition {
  DTPosition(DTPositionType pType, CGFloat pX, CGFloat pY)
    : type(pType)
    , x(pX)
    , y(pY)
  {
  }

  DTPosition()
    : type(DTPositionType::ABSOLUTE)
    , x(0.0)
    , y(0.0)
  {
  }

  bool isRelative() const
  {
    return (type == DTPositionType::RELATIVE);
  }

  DTPositionType type;
  CGFloat x;
  CGFloat y;
};

DTPosition DTRelative(CGFloat x, CGFloat y);
DTPosition DTAbsolute(CGFloat x, CGFloat y);

enum class DTSizeDimensionType : uint8_t {
  FIXED = 1,
  AUTO,
  GROW,
  PERCENTAGE,
  MIN = FIXED,
  MAX = GROW,
};

struct DTSizeDimension {
  DTSizeDimension(DTSizeDimensionType pType, CGFloat pValue)
    : value(pValue)
    , type(pType)
  {
  }

  DTSizeDimension(CGFloat pValue)
    : value(pValue)
    , type(DTSizeDimensionType::FIXED)
  {
  }

  CGFloat value;
  DTSizeDimensionType type;
};

DTSizeDimension DTGrow(CGFloat v);
DTSizeDimension DTAuto(CGFloat v);
DTSizeDimension DTPercentage(CGFloat v);

struct DTSize {
  DTSize()
    : width(DTSizeDimension(0.0))
    , height(DTSizeDimension(0.0))
  {
  }

  DTSize(DTSizeDimension w, DTSizeDimension h)
    : width(w)
    , height(h)
  {
  }

  DTSize(DTSizeDimension w, CGFloat h)
    : width(w)
    , height(DTSizeDimension(h))
  {
  }

  DTSize(CGFloat w, DTSizeDimension h)
    : width(DTSizeDimension(w))
    , height(h)
  {
  }

  DTSize(CGFloat w, CGFloat h)
    : width(DTSizeDimension(w))
    , height(DTSizeDimension(h))
  {
  }

  CGSize cgSize() const
  {
    return CGSizeMake(width.value, height.value);
  }

  DTSizeDimension width, height;
};

struct DTLayerInfo {
  std::optional<DTPosition> position = std::nullopt;
  std::optional<DTSize> size = std::nullopt;
  std::optional<CGPoint> anchor = std::nullopt;
};

struct DTTransform {
  std::optional<CGFloat> rotation = std::nullopt;
  std::optional<CGFloat> scale = std::nullopt;
  std::optional<CGPoint> pivot = std::nullopt;
};

enum class DTAlign : uint8_t {
  TopLeft = 1,
  TopCenter,
  TopRight,
  RightMiddle,
  BottomRight,
  BottomCenter,
  BottomLeft,
  LeftMiddle,
  Center,
  MIN = TopLeft,
  MAX = Center,
};

struct DTLayoutInfo {
  bool enable = false;
  std::optional<diamond::engine::FlexDirection> direction = std::nullopt;
  std::optional<DTAlign> alignment = std::nullopt;
  std::optional<diamond::engine::SpacingVec2> spacing = std::nullopt;
  std::optional<diamond::engine::FloatVec4> padding = std::nullopt;
};

struct DTCanvasMetadata {
  diamond::engine::ID identifier = diamond::engine::IDInvalid;
  CGPoint position = CGPointZero;
  CGSize size = CGSizeZero;
};

struct DTDevice {
  std::string key = "generic.test.device";
  std::string displayName = "Test Device";
  std::string platform = "agnostic";
  CGSize screenSize = {375., 667.};
  CGFloat screenScale = 2.0;
};

DEDeviceInfo *DeviceInfoFromDTDevice(const DTDevice &d);

struct DTConnectionLocation {
  diamond::engine::ID patch = diamond::engine::IDInvalid;
  std::string port;
  diamond::engine::ID tag = diamond::engine::IDInvalid;
  std::optional<NSUInteger> index = std::nullopt;
  std::optional<NSUInteger> componentIndex = std::nullopt;
};

// This is used when binding to just the x component of a position, or similar
struct DTConnectionToValueComponent {
  NSUInteger componentIndex;
  diamond::engine::Type vecType;
};

struct DTConnection {
  DTConnectionLocation from;
  DTConnectionLocation to;
};

enum class DTCommonPorts : uint8_t {
  POSITION = 1,
  ENABLE,
  SIZE,
  ANCHOR,
  TEXT,
  POSITION_TYPE,
  MIN = POSITION,
  MAX = POSITION_TYPE,
};

struct DTPort {
  std::string name = "input";
  diamond::engine::ID tag = diamond::engine::IDInvalid;
  diamond::engine::Type type = diamond::engine::Type::FLOAT;
  diamond::engine::Subtype subtype = diamond::engine::SubtypeGeneric;
  diamond::engine::ID groupPatchID = diamond::engine::
    IDInvalid; // The ID of the component subpatch which represents this connection. Either a group.input or group.output
  diamond::engine::PortLoopBehavior behavior = diamond::engine::PortLoopBehavior::InputLoop;
};

class _DTPortInternal {
public:
  _DTPortInternal(const DTPort p, diamond::engine::ID identifier = diamond::engine::IDInvalid)
  {
    if (identifier == diamond::engine::IDInvalid) {
      identifier_ = DEIdentifierCreate();
    } else {
      identifier_ = identifier;
    }
    port_ = p;
  }

  const DTPort &port() const
  {
    return port_;
  }

  diamond::engine::ID identifier() const
  {
    return identifier_;
  }

private:
  diamond::engine::ID identifier_ = diamond::engine::IDInvalid;
  DTPort port_ = {};
};

class DTPatch {
public:
  DTPatch(diamond::engine::ID identifier = diamond::engine::IDInvalid)
  {
    if (identifier == diamond::engine::IDInvalid) {
      identifier_ = DEIdentifierCreate();
      autoGenIdentifier_ = true;
    } else {
      identifier_ = identifier;
    }
  }

  virtual ~DTPatch() = default;

  void setInput(const std::string &inputName, const diamond::engine::Value &value);
  void setInput(diamond::engine::ID tag, const diamond::engine::Value &value);
  void setInputByIndex(NSUInteger index, const diamond::engine::Value &value);

  bool idHasBeenGenerated() const
  {
    return autoGenIdentifier_;
  }

  diamond::engine::ID identifier() const
  {
    return identifier_;
  }

  virtual NSString *prototype() const
  {
    return @"";
  }

  [[nodiscard]] const std::string name() const
  {
    return name_;
  }

  const std::map<std::string, diamond::engine::Value> &pendingInputsByName() const
  {
    return pendingInputsByName_;
  }

  const std::map<diamond::engine::PortTag, diamond::engine::Value> &pendingInputsByTag() const
  {
    return pendingInputsByTag_;
  }

  const std::map<NSUInteger, diamond::engine::Value> &pendingInputsByIndex() const
  {
    return pendingInputsByIndex_;
  }

protected:
  std::map<std::string, diamond::engine::Value> pendingInputsByName_;
  std::map<diamond::engine::PortTag, diamond::engine::Value> pendingInputsByTag_;
  std::map<NSUInteger, diamond::engine::Value> pendingInputsByIndex_;
  diamond::engine::ID identifier_ = diamond::engine::IDInvalid;
  std::string name_;
  bool autoGenIdentifier_ = false;
};

class DTLayer : public DTPatch {
public:
  DTLayer(diamond::engine::ID identifier = diamond::engine::IDInvalid, const std::string name = "")
    : DTPatch(identifier)
  {
    name_ = name;
  };

  std::vector<std::shared_ptr<DTLayer>> flattenedPatchList() const;

  DELayer *hierarchyModel() const;

  const DTLayoutInfo &layoutInfo() const
  {
    return layoutInfo_;
  }

  const DTLayerInfo &layerInfo() const
  {
    return layerInfo_;
  }

  const DTTransform &transform() const
  {
    return transform_;
  }

  const std::vector<std::shared_ptr<DTLayer>> &sublayers() const
  {
    return sublayers_;
  }

  const std::vector<std::shared_ptr<DTLayer>> &masks() const
  {
    return masks_;
  }

protected:
  std::vector<std::shared_ptr<DTLayer>> masks_;
  std::vector<std::shared_ptr<DTLayer>> sublayers_;

  DTLayoutInfo layoutInfo_ = {};
  DTLayerInfo layerInfo_ = {};
  DTTransform transform_ = {};
};

class DTGenericLayer : public DTLayer {
public:
  DTGenericLayer(NSString *prototype, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTLayer(identifier)
    , prototype_(prototype) { };

  DTGenericLayer &input(const std::string &inputName, const diamond::engine::Value &value);
  DTGenericLayer &input(diamond::engine::ID tag, const diamond::engine::Value &value);

  template <typename T> DTGenericLayer &child(const T &t)
  {
    sublayers_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  NSString *prototype() const override
  {
    return prototype_;
  }

private:
  NSString *prototype_;
};

class DTSplitter : public DTPatch {
public:
  DTSplitter(const diamond::engine::Type type,
             const std::string name = "",
             diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTPatch(identifier)
    , type_(type)
  {
    name_ = name;
  };

  const diamond::engine::Type type() const
  {
    return type_;
  }

  DTSplitter &input(const diamond::engine::Value &value)
  {
    // No need to specify tag, since splitters have only one input port.
    setInput(DESplitterPortTagInput, value);
    return *this;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeSplitter;
  }

private:
  diamond::engine::Type type_;
};

class DTBinding : public DTPatch {
public:
  DTBinding(DTConnectionLocation location, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTPatch(identifier)
    , location_(std::move(location)) { };

  const DEIdentifier layerIdentifier() const
  {
    return location_.patch;
  };

  const DTConnectionLocation &location() const
  {
    return location_;
  }

  DTBinding &input(const diamond::engine::Value &value)
  {
    // No need to specify tag, since bindings have only one input port.
    setInput(DESplitterPortTagInput, value);
    return *this;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeLayerBinding;
  }

private:
  DTConnectionLocation location_;
};

class DTBuiltinPatch : public DTPatch {
public:
  DTBuiltinPatch(const diamond::engine::Type type,
                 const std::string name,
                 const std::string prototype,
                 diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTPatch(identifier)
    , type_(type)
    , prototype_(diamond::toNSString(prototype))
  {
    name_ = name;
  };

  const diamond::engine::Type type() const
  {
    return type_;
  };

  NSString *prototype() const override
  {
    return prototype_;
  }

  DTBuiltinPatch &input(const std::string &inputName, const diamond::engine::Value &value);
  DTBuiltinPatch &input(diamond::engine::ID tag, const diamond::engine::Value &value);
  DTBuiltinPatch &inputByIndex(NSUInteger index, const diamond::engine::Value &value);

private:
  diamond::engine::Type type_;
  NSString *prototype_;
};

class DTWirelessBroadcasterPatch : public DTPatch {
public:
  DTWirelessBroadcasterPatch(const diamond::engine::Type type,
                             const std::string name,
                             diamond::engine::ID identifier = diamond::engine::IDInvalid,
                             DEPatchEditorDataVariableScope scope = DEPatchEditorDataVariableScope::Local)
    : DTPatch(identifier)
    , type_(type)
    , scope_(scope)
  {
    name_ = name;
  };

  const diamond::engine::Type type(void) const
  {
    return type_;
  }

  const diamond::engine::PatchEditorDataVariableScope scope(void) const
  {
    return scope_;
  }

  DTWirelessBroadcasterPatch &input(const diamond::engine::Value &value)
  {
    // No need to specify tag, since broadcasters have only one input port.
    setInput(DESplitterPortTagInput, value);
    return *this;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeWirelessBroadcaster;
  }

private:
  diamond::engine::Type type_;
  diamond::engine::PatchEditorDataVariableScope scope_;
};

class DTWirelessReceiverPatch : public DTPatch {
public:
  DTWirelessReceiverPatch(const diamond::engine::Type type,
                          const std::string name,
                          diamond::engine::ID identifier = diamond::engine::IDInvalid,
                          DEPatchEditorDataVariableScope scope = DEPatchEditorDataVariableScope::Local)
    : DTPatch(identifier)
    , type_(type)
    , scope_(scope)
  {
    name_ = name;
  };

  const diamond::engine::Type type(void) const
  {
    return type_;
  }

  const diamond::engine::PatchEditorDataVariableScope scope(void) const
  {
    return scope_;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeWirelessReceiver;
  }

private:
  diamond::engine::Type type_;
  diamond::engine::PatchEditorDataVariableScope scope_;
};

class DTRectangle : public DTLayer {
public:
  DTRectangle(diamond::engine::ID identifier = diamond::engine::IDInvalid, const std::string name = "")
    : DTLayer(identifier, name) { };

  DTRectangle &position(const DTPosition &p);
  DTRectangle &size(const DTSize &s);
  DTRectangle &anchor(const CGPoint &a);
  DTRectangle &transform(const DTTransform &t);
  DTRectangle &input(const std::string &inputName, const diamond::engine::Value &value);
  DTRectangle &input(diamond::engine::ID tag, const diamond::engine::Value &value);

  template <typename T> DTRectangle &mask(const T &t)
  {
    masks_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeRectangleLayer;
  }
};

class DTGroup : public DTLayer {
public:
  DTGroup(diamond::engine::ID identifier = diamond::engine::IDInvalid, const std::string name = "")
    : DTLayer(identifier, name) { };

  DTGroup &position(const DTPosition &p);
  DTGroup &size(const DTSize &s);
  DTGroup &anchor(const CGPoint &a);
  DTGroup &transform(const DTTransform &t);
  DTGroup &layout(const DTLayoutInfo &l);
  DTGroup &input(const std::string &inputName, const diamond::engine::Value &value);
  DTGroup &input(diamond::engine::ID tag, const diamond::engine::Value &value);

  template <typename T> DTGroup &child(const T &t)
  {
    sublayers_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  template <typename T> DTGroup &mask(const T &t)
  {
    masks_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeLayerGroup;
  }
};

/**
 DTSublayerContainer represents a Sublayer Contianer layer as well as the Virtual Sublayer
 layer component instance that is contained within it. This layer will automatically create the
 main component for the Virtual Sublayer as well. You can adjust the ports on that main component
 via the virtualInput() and virtualOutput() methods. Otherwise, methods on this layer affect the
 Sublayer Container itself.
 */
class DTSublayerContainer : public DTGroup {
public:
  DTSublayerContainer(diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTGroup(identifier) { };

  DTSublayerContainer &virtualInput(const DTPort &i, std::optional<diamond::engine::Value> defaultValue = std::nullopt);
  DTSublayerContainer &virtualInput(const DTCommonPorts i,
                                    std::optional<diamond::engine::Value> defaultValue = std::nullopt);
  DTSublayerContainer &virtualOutput(const DTPort &o,
                                     std::optional<diamond::engine::Value> defaultValue = std::nullopt);

  template <typename T> DTSublayerContainer &child(const T &t)
  {
    assert(0); // Do not allow adding children to sublayer containers on outside.
    return *this;
  }

  [[nodiscard]] NSString *prototype() const override
  {
    return DEPatchPrototypeSublayerContainer;
  }

  friend DTBasicLayerComponent;

private:
  std::vector<std::pair<DTPort, std::optional<diamond::engine::Value>>> virtualInputs_;
  std::vector<std::pair<DTPort, std::optional<diamond::engine::Value>>> virtualOutputs_;
};

class DTText : public DTLayer {
public:
  DTText(diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTLayer(identifier) { };

  DTText &position(const DTPosition &p);
  DTText &size(const DTSize &s);
  DTText &anchor(const CGPoint &a);
  DTText &transform(const DTTransform &t);
  DTText &text(const std::string &str);
  DTText &attributes(const std::string &att);
  DTText &input(const std::string &inputName, const diamond::engine::Value &value);
  DTText &input(diamond::engine::ID tag, const diamond::engine::Value &value);

  NSString *prototype() const override
  {
    return DEPatchPrototypeTextLayer;
  }

  const std::string &attributes() const
  {
    return attributes_;
  }

  const std::string &text() const
  {
    return text_;
  }

private:
  std::string attributes_;
  std::string text_;
};

class DTScreen : public DTLayer {
public:
  DTScreen(diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTLayer(identifier) { };

  DTScreen &input(const std::string &inputName, const diamond::engine::Value &value);

  DTScreen &layout(const DTLayoutInfo &l)
  {
    layoutInfo_ = l;
    return *this;
  }

  DTScreen &canvas(const DTCanvasMetadata &m)
  {
    canvasMetadata_ = m;
    return *this;
  }

  template <typename T> DTScreen &child(const T &t)
  {
    sublayers_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  template <typename T> DTScreen &mask(const T &t)
  {
    masks_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  DTCanvasMetadata canvasMetadata() const
  {
    return canvasMetadata_;
  }

  NSString *prototype() const override
  {
    return DEPatchPrototypeScreeniOS;
  }

private:
  DTCanvasMetadata canvasMetadata_;
};

class DTPatchComponentInstance : public DTPatch {
public:
  DTPatchComponentInstance(std::string name, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTPatch(identifier)
  {
    name_ = name;
  };

  DTPatchComponentInstance &fromSystem(std::string systemIdentifier);

  [[nodiscard]] NSString *prototype() const override;
  void overridePrototypePrefix(std::string prototypePrefix);

private:
  std::string prototypePrefix_ = diamond::engine::prototypes::DOCUMENT_COMPONENT_PREFIX;
  bool fromSystem_ = false;
};

class DTLayerComponentInstance : public DTLayer {
public:
  DTLayerComponentInstance(std::string name, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTLayer(identifier)
  {
    name_ = name;
  };

  DTLayerComponentInstance &position(const DTPosition &p);
  DTLayerComponentInstance &size(const DTSize &s);
  DTLayerComponentInstance &anchor(const CGPoint &a);
  DTLayerComponentInstance &transform(const DTTransform &t);
  DTLayerComponentInstance &layout(const DTLayoutInfo &l);
  DTLayerComponentInstance &input(const std::string &inputName, const diamond::engine::Value &value);
  DTLayerComponentInstance &input(diamond::engine::ID tag, const diamond::engine::Value &value);

  DTLayerComponentInstance &fromSystem(std::string systemIdentifier);

  // An Instance component can only have children if the main component has a sublayer container.
  template <typename T> DTLayerComponentInstance &child(const T &t)
  {
    sublayers_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  template <typename T> DTLayerComponentInstance &mask(const T &t)
  {
    masks_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  DTPatch *const operator[](diamond::engine::ID) const;

  [[nodiscard]] NSString *prototype() const override;
  void overridePrototypePrefix(std::string prototypePrefix);

private:
  std::string prototypePrefix_ = diamond::engine::prototypes::DOCUMENT_COMPONENT_PREFIX;
  bool fromSystem_ = false;
};

class DTMainComponent {
public:
  DTMainComponent(std::string key, diamond::engine::ID identifier = diamond::engine::IDInvalid)
  {
    if (identifier == diamond::engine::IDInvalid) {
      identifier_ = DEIdentifierCreate();
      autoGenIdentifier_ = true;
    } else {
      identifier_ = identifier;
    }
    name_ = key;
  }

  virtual ~DTMainComponent() = default;

  DTMainComponent &input(const DTPort &i, std::optional<diamond::engine::Value> defaultValue = std::nullopt);
  DTMainComponent &input(const DTCommonPorts i, std::optional<diamond::engine::Value> defaultValue = std::nullopt);
  DTMainComponent &output(const DTPort &o, std::optional<diamond::engine::Value> defaultValue = std::nullopt);
  DTMainComponent &connect(const DTConnection &c);

  DTMainComponent &metadata(const DTPosition &p, const DTSize &s);

  DTMainComponent &componentReference(DComponentReference *const componentReference);
  DComponentReference *componentReference(void) const;

  DTMainComponent &fromSystem(std::string systemIdentifier);

  template <typename T> DTMainComponent &child(const T &t)
  {
    subpatches_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  DTPatch *const operator[](diamond::engine::ID) const;
  bool operator==(const DTMainComponent &other);

  [[nodiscard]] diamond::engine::ID identifier() const;
  [[nodiscard]] bool idHasBeenGenerated() const;
  [[nodiscard]] bool hasLayers() const;

  DEComponentAndValues *deMainComponent(DEPatchLibrary *const l,
                                        NSDictionary<NSString *, DEComponentAndValues *> *const mainComponents,
                                        const CGSize &screenSize,
                                        const BOOL shouldGenerateComponentReferences,
                                        DComponentReferenceSourceUUID *const systemSourceUUID,
                                        NSMutableDictionary<NSString *, id<DEPatchMain>> *externalComponentsUsed,
                                        NSError **error) const;

  [[nodiscard]] const std::vector<DTMainComponent> &childComponents(void) const;
  void addChildComponent(const DTMainComponent &childComponent);

  [[nodiscard]] bool isSystemComponent() const;
  [[nodiscard]] const std::string &name() const;
  [[nodiscard]] const std::vector<std::shared_ptr<DTPatch>> &subpatches() const;
  [[nodiscard]] const std::vector<DTConnection> &connections() const;
  [[nodiscard]] const std::vector<_DTPortInternal> &inputs() const;
  [[nodiscard]] const std::vector<_DTPortInternal> &outputs() const;

  [[nodiscard]] virtual NSString *prototype() const;
  void overridePrototypePrefix(std::string prototypePrefix);

  friend DTSystem;

protected:
  diamond::engine::ID identifier_ = diamond::engine::IDInvalid;
  DComponentReference *componentReference_ = nil;
  std::vector<std::shared_ptr<DTPatch>> subpatches_;

private:
  bool autoGenIdentifier_ = false;

  std::vector<_DTPortInternal> inputs_;
  std::unordered_map<diamond::engine::PortTag, diamond::engine::Value> inputDefaultValues_;
  std::vector<_DTPortInternal> outputs_;
  std::unordered_map<diamond::engine::PortTag, diamond::engine::Value> outputDefaultValues_;
  std::vector<DTConnection> connections_;
  DTPosition metadataPosition_;
  DTSize metadataSize_;
  std::string name_;
  std::string prototypePrefix_ = diamond::engine::prototypes::DOCUMENT_COMPONENT_PREFIX;
  bool fromSystem_ = false;
  std::vector<DTMainComponent> childComponents_;
};

class DTBasicLayerComponent : public DTMainComponent {
public:
  DTBasicLayerComponent(std::string key,
                        diamond::engine::ID identifier = diamond::engine::IDInvalid,
                        diamond::engine::ID groupID = diamond::engine::IDInvalid);

  DTBasicLayerComponent &size(const DTSize &s);
  DTBasicLayerComponent &layout(const DTLayoutInfo &l);
  DTBasicLayerComponent &componentReference(DComponentReference *const componentReference);

  template <typename T> DTBasicLayerComponent &sublayer(const T &t)
  {
    group->child(t);
    return *this;
  }

  template <typename T> DTBasicLayerComponent &mask(const T &t)
  {
    group->mask(t);
    return *this;
  }

  template <typename T> DTBasicLayerComponent &child(const T &t)
  {
    subpatches_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  DTBasicLayerComponent &sublayerContainer(void);
  DTBasicLayerComponent &sublayerContainer(const DTSublayerContainer &p);

  // this is public for easy access to modify any prop on the main group.
  std::shared_ptr<DTGroup> group;
};

class DTVirtualSublayerComponent : public DTMainComponent {
public:
  DTVirtualSublayerComponent(std::string key, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTMainComponent(key, identifier)
  {
    overridePrototypePrefix(diamond::engine::prototypes::VIRTUAL_SUBLAYER_PREFIX);
  }
};

class DTVirtualSublayerComponentInstance : public DTLayerComponentInstance {
public:
  DTVirtualSublayerComponentInstance(std::string name, diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : DTLayerComponentInstance(name, identifier)
  {
    overridePrototypePrefix(diamond::engine::prototypes::VIRTUAL_SUBLAYER_PREFIX);
  }
};

struct DTCompositionAndValues {
  DEComposition *composition = nil;
  DIdentifierDictionary<DEValue *> *values = nil;
};

class DTSystem {
public:
  DTSystem(std::string systemIdentifier)
    : systemIdentifier_(std::move(systemIdentifier))
  {
  }

  DTSystem &systemSourceUUID(DComponentReferenceSourceUUID *const systemSourceUUID);
  DComponentReferenceSourceUUID *systemSourceUUID(void) const;

  DTSystem &publicComponent(const DTMainComponent &c);

  const std::string &systemIdentifier() const
  {
    return systemIdentifier_;
  }

  DESystemInfoModel *deSystemInfoModel() const;
  NSArray<DEExternalComponent *> *
  deComponents(DEPatchLibrary *const l, const BOOL shouldGenerateComponentReferences, NSError **error) const;

private:
  std::string systemIdentifier_;
  DComponentReferenceSourceUUID *systemSourceUUID_ = nil;
  std::vector<DTMainComponent> publicComponents_;
};

class DTComposition {
public:
  DTComposition(diamond::engine::ID identifier = diamond::engine::IDInvalid)
    : componentReferenceSourceUUID_(diamond::engine::ComponentReference::SourceUUID::generate())
  {
    if (identifier == diamond::engine::IDInvalid) {
      identifier_ = DEIdentifierCreate();
    } else {
      identifier_ = identifier;
    }
  };

  DTComposition &device(const DTDevice &d);
  DTDevice device() const;

  DTComposition &connect(const DTConnection &c);
  DTComposition &mainComponent(const DTMainComponent &c);

  DTComposition &componentSourceUUID(diamond::engine::ComponentReference::SourceUUID uuid);
  const diamond::engine::ComponentReference::SourceUUID &componentSourceUUID(void) const;

  template <typename T> DTComposition &child(const T &t)
  {
    subpatches_.emplace_back(std::make_shared<T>(t));
    return *this;
  }

  DTCompositionAndValues buildCompositionAndValues(DEPatchLibrary *const l,
                                                   const BOOL shouldGenerateComponentReferences = YES,
                                                   NSError **error = nil);

  BOOL equalsComposition(DEComposition *const c, NSDictionary<NSNumber *, DEValue *> *const portValues = nil);

private:
  DEComposition *deCompositionAndValues(DEPatchLibrary *const l,
                                        const BOOL shouldGenerateComponentReferences,
                                        DIdentifierMutableDictionary<DEValue *> *values,
                                        NSError **error) const;

  /**
   Compares a layerHierarchy tree vs a test hierarchy formed by a vector of DTPatch.

   @param layerHierarchy that we want to compare equality against.
   @param identifier the identifier of the top layer of the test hierarchy.
   @param subpatches a list of DTPatch with all the subpatches that would form the test hierarchy.
   @param totalSubpatches OUT parameter that fills a flattened list of all subpatches by visiting the sublayers on groups, etc.
   @param mapIDToPossiblePatchesID OUT parameter that fills the correspondance of layer identifiers in layerHierarchy vs test hierarchy.
   @return YES if layerHierarchy and the formed test hierarchy match.
   */
  BOOL checkLayerHierarchy_(DELayer *const layerHierarchy,
                            const diamond::engine::ID identifier,
                            const std::vector<std::shared_ptr<DTPatch>> &subpatches,
                            std::vector<std::shared_ptr<DTPatch>> &totalSubpatches,
                            std::map<diamond::engine::ID, std::set<diamond::engine::ID>> &mapIDToPossiblePatchesID);

  /**
   Compares that all patches from a container exist in the test DSL patches.

   @param subpatches the array of DEPatchModel to compare equality against.
   @param testSubpatches an already flattened list of all subpatches for the corresponding container in the test DSL.
   @param mapIDToPossiblePatchesID OUT parameter that fills the correspondance of layer identifiers in layerHierarchy vs test hierarchy.
   @param portValues an optional parameter, if specified this method will also try to match the values.
   @return YES if all patches have at least 1 match with the test DSL patches.
   */
  BOOL compareSubpatches_(NSArray<DEPatchInstance *> *const subpatches,
                          std::vector<std::shared_ptr<DTPatch>> testSubpatches,
                          std::map<diamond::engine::ID, std::set<diamond::engine::ID>> &mapIDToPossiblePatchesID,
                          NSDictionary<NSNumber *, DEValue *> *const portValues = nil);

  /**
   This method checks:
   1.- That layerHierarchies match.
   2.- Inputs & Outputs match.
   3.- Subpatches
   4.- Connections

   @param mainComponent DEPatchContainer representing a component to compare equality against.
   @param testComponent a DTMainComponent
   @param portValues an optional parameter, if specified this method will also try to match the values.
   @return YES if the main component matches the test component.
   */
  BOOL compareMainComponent_(DEPatchContainer *const mainComponent,
                             const DTMainComponent &testComponent,
                             NSDictionary<NSNumber *, DEValue *> *const portValues = nil);

  /**
   Given a test patch with test values will look in a list of possible patches to match the values.
   This could return an empty array.

   @param p test patch to compare against the list of patches.
   @param patches initial list of possible matches
   @param portValues the global port values to search for.
   @return a list of possible matches based on the values.
   */
  NSArray<DEPatchInstance *> *matchingPatchesWithValues_(DTPatch *const p,
                                                         NSArray<DEPatchInstance *> *const patches,
                                                         NSDictionary<NSNumber *, DEValue *> *const portValues);

  std::vector<DTMainComponent> mainComponents_;
  std::vector<std::shared_ptr<DTPatch>> subpatches_;
  std::vector<DTConnection> connections_;
  diamond::engine::ID identifier_ = diamond::engine::IDInvalid;
  DTDevice device_ = {};
  diamond::engine::ComponentReference::SourceUUID componentReferenceSourceUUID_;

  std::map<std::string, std::string> remapMainComponentPrototype_;
};

/// Generates an error with a message.
NSError *DTError(NSString *format, ...);
