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

#pragma once

#import <string>

#import <Foundation/Foundation.h>

#import <Model/DIdentifierMutableDictionary.h>
#import <diamond/core/map.h>
#import <diamond/foundation/value.h>

#pragma mark - Forward declaration

@class DEColorKitModel;
@class DEColorStyleModel;
@class DEColorUsageStyle;
@class DEComponentAndValues;
@class DEConnectionModel;
@class DEExternalComponent;
@class DEFileMetadata;
@class DELayer;
@class DEPatchModel;
@class DEPortModel;
@class DEResourceInfo;
@class DEStyledSystemInfo;
@class DETextStyleCategory;
@class DETextStyleConfigModel;
@class DETextStyleModel;
@class DETypeKitModel;
@class DEValue;
@class DEVariableValueItem;

namespace diamond::engine {
class ComponentReference;
struct ColorKit;
struct ColorStyle;
struct ColorUsageStyle;
struct ComponentAndValues;
struct Connection;
struct DesignSystem;
struct ExternalComponent;
struct MetadataFile;
struct ModelLayer;
struct Patch;
struct Port;
struct ResourceInfo;
struct TextStyle;
struct TextStyleCategory;
struct TextStyleConfig;
struct TypeKit;
struct VariableDataItem;
struct VariableValueItem;
}

#pragma mark - Method definition

namespace diamond {
// editor <-> engine in just diamond

engine::Connection wireConnectionFromConnectionModel(DEConnectionModel *connection);

engine::Port wirePortFromPortModel(DEPortModel *port);

engine::Patch wirePatchFromPatchModel(DEPatchModel *patch);

__kindof DEPatchModel *patchModelFromWirePatch(const engine::Patch &wirePatch);

DIdentifierDictionary<DEValue *> *valuesFromWireValues(const engine::DValueMap &values);

DEPortModel *portModelFromWirePort(const engine::Port &wirePort);

DEConnectionModel *connectionModelFromWireConnection(const engine::Connection &connection);

DELayer *layerHierarchyModelFromWireEditorLayerHierarchy(const engine::ModelLayer &layerHierarchy);
engine::ModelLayer wireModelLayerHierarchyFromLayerHierarchyModel(DELayer *layerHierarchy);

engine::DesignSystem wireDesignSystemFromStyledSystemInfo(DEStyledSystemInfo *styledSystem);

engine::TypeKit wireTypeKitFromTypeKitModel(DETypeKitModel *typeKit);
engine::TextStyleCategory wireTextStyleCategoryFromTextStyleCategory(DETextStyleCategory *category);
engine::TextStyle wireTextStyleFromTextStyleModel(DETextStyleModel *model);
engine::TextStyleConfig wireTextStyleConfigFromTextStyleConfigModel(DETextStyleConfigModel *model);

engine::ColorKit wireColorKitFromColorKitModel(DEColorKitModel *colorKit);
engine::ColorUsageStyle wireColorUsageStyleFromColorUsageStyle(DEColorUsageStyle *model);
engine::ColorStyle wireColorStyleFromColorStyleModel(DEColorStyleModel *model);
DEVariableValueItem *variableValueItemFromWireVariableValueItem(const engine::VariableValueItem &valueItem);

engine::MetadataFile wireMetadataFile(DEFileMetadata *metadata);

DEStyledSystemInfo *styledSystemInfoFromWireDesignSystem(const std::string &identifier,
                                                         const engine::DesignSystem &designSystem);
DEColorKitModel *colorKitModelFromWireColorKit(const engine::ColorKit &colorKit);
DEColorStyleModel *colorStyleModelFromWireColorStyle(const std::string &identifier,
                                                     const engine::ColorStyle &colorStyle);
DEColorUsageStyle *colorUsageStyleFromWireColorUsageStyle(const std::string &identifier,
                                                          const engine::ColorUsageStyle &colorStyle);

DETypeKitModel *typeKitModelFromWireTypeKit(const engine::TypeKit &typekit);
DETextStyleCategory *textStyleCategoryModelFromWireTextStyleCategory(const engine::TextStyleCategory &category);
DETextStyleModel *textStyleModelFromWireTextStyle(const engine::TextStyle &textStyle);
DETextStyleConfigModel *textStyleConfigFromWireTextStyleConfig(const std::string &platform,
                                                               const engine::TextStyleConfig &textStyle);

DEFileMetadata *metadataFileFromWireMetadata(const engine::MetadataFile &metadata,
                                             const std::string &identifier,
                                             const uint32_t fileVersion,
                                             const uint32_t compatibilityVersion);

engine::ComponentAndValues wireComponentAndValuesFromComponentAndValuesModel(DEComponentAndValues *component);
diamond::map<std::string, engine::ComponentAndValues> wireDocumentComponentsFromDocumentComponentsDictionary(
  NSDictionary<NSString *, DEComponentAndValues *> *documentComponents);

engine::ExternalComponent wireExternalComponentFromExternalComponent(DEExternalComponent *externalComponent);
diamond::map<std::string, engine::ExternalComponent> wireExternalComponentsFromExternalComponentsDictionary(
  NSDictionary<NSString *, DEExternalComponent *> *externalComponents);

NSDictionary<NSString *, DEExternalComponent *> *externalComponentsFromWireExternalComponents(
  const diamond::map<std::string, engine::ExternalComponent> &externalComponents, NSURL *resourceCachePath);
NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsFromWireDocumentComponents(
  const diamond::map<std::string, engine::ComponentAndValues> &documentComponents, NSURL *resourceCachePath);

DEResourceInfo *
resourceInfoFromWire(const engine::ResourceInfo &reference, NSString *documentType, NSURL *resourceCachePath);
NSArray<DEResourceInfo *> *resourceInfosFromWire(const std::vector<engine::ResourceInfo> &references,
                                                 NSString *documentType,
                                                 NSURL *resourceCachePath);
DIdentifierDictionary<DEResourceInfo *> *
resourceInfosFromWire(const folly::F14FastMap<engine::ID, engine::ResourceInfo> &references,
                      NSString *documentType,
                      NSURL *resourceCachePath);

engine::ResourceInfo wireResourceInfoFromResourceInfo(DEResourceInfo *resource);
folly::F14FastMap<engine::ID, engine::ResourceInfo>
wireResourceInfosfromResourceInfos(DIdentifierDictionary<DEResourceInfo *> *resources);
folly::F14FastMap<engine::ID, engine::ResourceInfo>
wireResourceInfosfromResourceInfos(NSArray<DEResourceInfo *> *resources);

struct DIdentifierDictionaryWriter {
  using value_type = std::pair<DEIdentifier, __strong id>;

  DIdentifierDictionaryWriter()
    : dict_([DIdentifierMutableDictionary new]) { };

  DIdentifierDictionaryWriter(DIdentifierMutableDictionary *output)
    : dict_(output) { };

  void push_back(const value_type &p)
  {
    dict_[p.first] = p.second;
  }

  void push_back(value_type &&p)
  {
    dict_[p.first] = p.second;
  }

  // For some reason std::map, iterators don't support (end - begin)
  template <typename Collection, typename T>
  DIdentifierDictionaryWriter(const Collection &c, T transform)
    : DIdentifierDictionaryWriter()
  {
    std::transform(c.begin(), c.end(), std::back_inserter(*this), transform);
  };

  operator DIdentifierDictionary *() const
  {
    return [dict_ immutableCopy];
  };

private:
  DIdentifierMutableDictionary *dict_;
};
} // namespace diamond
