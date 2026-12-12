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

#import "DEPatchEditorData+Utils.h"

#import <Model/DComponentReference+Utils.h>
#import <Model/DECanvasEditorData+Utils.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorDataBuilder.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataLibraryInfo+Utils.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DEEditorData.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorData (Utils)

+ (instancetype)fromDictionaryRepresentation:(NSDictionary *)editorDataDictionary
{
  auto *builder = [DEPatchEditorDataBuilder new];
  builder = [builder withPosition:DEPointFromJSONArray(editorDataDictionary[@"position"])];
  builder = [builder withHidden:[editorDataDictionary[@"hidden"] boolValue]];
  if (NSArray<NSNumber *> *const dw = editorDataDictionary[@"deleteWith"]; dw.count) {
    builder = [builder withDeleteWith:[NSSet setWithArray:dw]];
  }
  builder = [builder withLayerId:[editorDataDictionary[@"layerID"] deIdentifierValue]];
  // Note: Keys differ from property names for historical reasons.
  if (auto selectedDeviceKey = DESafeString(editorDataDictionary[@"selectedDevice"])) {
    auto *const selectedDevice =
      [[DESelectedDevice alloc] initWithKey:selectedDeviceKey
                                 screenSize:DESizeFromJSONArray(editorDataDictionary[@"selectedScreenSize"])
                                screenScale:[DESafeNumber(editorDataDictionary[@"selectedScreenScale"]) floatValue]
                                   platform:DESafeString(editorDataDictionary[@"selectedPlatform"])
                                 deviceType:DESafeString(editorDataDictionary[@"selectedType"])
                           deviceIdentifier:DESafeString(editorDataDictionary[@"selectedDeviceIdentifier"])];
    builder = [builder withSelectedDevice:selectedDevice];

    if (auto selectedDeviceColor = DESafeString(editorDataDictionary[@"selectedDeviceColor"])) {
      builder = [builder withSelectedDeviceColor:selectedDeviceColor];
    }
  }

  if (NSDictionary<NSString *, NSNumber *> *const inputCount = DESafeDictionary(editorDataDictionary[@"inputCount"])) {
    builder = [builder withInputCountMin:[inputCount[@"min"] longLongValue]];
    builder = [builder withInputCountMax:[inputCount[@"max"] longLongValue]];
  }
  if (NSNumber *const fixedInputCount = DESafeNumber(editorDataDictionary[@"fixedInputCount"])) {
    builder = [builder withFixedInputCount:[fixedInputCount longLongValue]];
  }
  if (NSDictionary<NSString *, NSNumber *> *const outputCount =
        DESafeDictionary(editorDataDictionary[@"outputCount"])) {
    builder = [builder withOutputCountMin:[outputCount[@"min"] longLongValue]];
    builder = [builder withOutputCountMax:[outputCount[@"max"] longLongValue]];
  }
  if (NSString *const unlinked = DESafeString(editorDataDictionary[@"unlinkedPrototype"]); unlinked.length) {
    builder = [builder withUnlinkedPrototype:unlinked];
  }
  if (NSArray<NSDictionary *> *const unlinked = DESafeArray(editorDataDictionary[@"unlinkedComponentReferences"]);
      unlinked.count) {
    NSArray<DComponentReference *> *const unlinkedComponentReferences =
      [unlinked map:^DComponentReference *_Nullable(NSDictionary *json) {
        return [DComponentReference fromDictionaryRepresentation:json];
      }];
    if (unlinkedComponentReferences.count) {
      builder = [builder withUnlinkedComponentReferences:unlinkedComponentReferences];
    }
  }
  builder = [builder
    withLibraryInfo:[DEPatchEditorDataLibraryInfo
                      patchEditorLibraryInfoFromDictionaryRepresentation:editorDataDictionary[@"libraryInfo"]]];
  builder =
    [builder withVariableScope:(DEPatchEditorDataVariableScope)[editorDataDictionary[@"variableScope"] integerValue]];
  if (NSArray<NSNumber *> *const elg = DESafeArray(editorDataDictionary[@"expandedLayerGroups"]); elg.count) {
    builder = [builder withExpandedLayerGroups:[NSSet setWithArray:elg]];
  }
  if (NSArray<NSNumber *> *const eds = DESafeArray(editorDataDictionary[@"expandedDataSections"]); eds.count) {
    builder = [builder withExpandedDataSections:[NSSet setWithArray:eds]];
  }
  if (NSArray<NSString *> *dco = DESafeArray(editorDataDictionary[@"documentComponentOrdering"]); dco.count) {
    builder = [builder withDocumentComponentOrdering:[NSOrderedSet orderedSetWithArray:dco]];
  }
  builder =
    [builder withCanvasEditorData:[[DECanvasEditorData alloc]
                                    initWithDictionaryRepresentation:editorDataDictionary[@"canvasEditorData"]]];
  if (NSArray<NSNumber *> *const lockedLayers = DESafeArray(editorDataDictionary[@"lockedLayers"]);
      lockedLayers.count) {
    builder = [builder withLockedLayers:[NSSet setWithArray:lockedLayers]];
  }
  builder = [builder withJavascriptAPIVersion:[editorDataDictionary[@"javascriptAPIVersion"] longLongValue]];
  if (NSString *const javascriptExpression = DESafeString(editorDataDictionary[@"javascriptExpression"]);
      javascriptExpression.length) {
    builder = [builder withJavascriptExpression:javascriptExpression];
  }
  if (JSONObj *const promptJSON = DESafeDictionary(editorDataDictionary[@"javascriptPrompt"])) {
    NSString *const unsubmittedPrompt = DESafeString(promptJSON[@"unsubmittedPrompt"]) ?: @"";
    NSString *const originalPrompt = DESafeString(promptJSON[@"originalPrompt"]) ?: @"";
    NSArray<NSString *> *const edits = DESafeArray(promptJSON[@"edits"]) ?: @[];
    NSNumber *const rating = DESafeNumber(promptJSON[@"lastRating"]) ?: @0;
    NSNumber *const codeEditorExpanded = DESafeNumber(promptJSON[@"codeEditorExpanded"]) ?: @NO;
    DEPatchEditorDataJavascriptPrompt *const prompt =
      [[DEPatchEditorDataJavascriptPrompt alloc] initWithUnsubmittedPrompt:unsubmittedPrompt
                                                            originalPrompt:originalPrompt
                                                           additionalEdits:edits
                                                                lastRating:rating.unsignedIntegerValue
                                                        codeEditorExpanded:codeEditorExpanded.boolValue];
    builder = [builder withJavascriptPrompt:prompt];
  }
  if (JSONObj *const shaderPromptJSON = DESafeDictionary(editorDataDictionary[@"shaderPrompt"])) {
    NSString *const unsubmittedPrompt = DESafeString(shaderPromptJSON[@"unsubmittedPrompt"]) ?: @"";
    NSString *const originalPrompt = DESafeString(shaderPromptJSON[@"originalPrompt"]) ?: @"";
    NSArray<NSString *> *const edits = DESafeArray(shaderPromptJSON[@"edits"]) ?: @[];
    NSNumber *const rating = DESafeNumber(shaderPromptJSON[@"lastRating"]) ?: @0;
    NSNumber *const codeEditorExpanded = DESafeNumber(shaderPromptJSON[@"codeEditorExpanded"]) ?: @NO;
    DEPatchEditorDataShaderPrompt *const prompt =
      [[DEPatchEditorDataShaderPrompt alloc] initWithUnsubmittedPrompt:unsubmittedPrompt
                                                        originalPrompt:originalPrompt
                                                       additionalEdits:edits
                                                            lastRating:rating.unsignedIntegerValue
                                                    codeEditorExpanded:codeEditorExpanded.boolValue];
    builder = [builder withShaderPrompt:prompt];
  }

  if (NSString *const componentId = DESafeString(editorDataDictionary[@"componentId"]); componentId.length) {
    builder = [builder withComponentId:componentId];
  }
  if (NSDictionary *const rDic = DESafeDictionary(editorDataDictionary[@"rasterizedHierarchy"])) {
    if (NSString *const base64Raster = DESafeString(rDic[@"data"])) {
      NSData *const data = [[NSData alloc] initWithBase64EncodedString:base64Raster options:0];
      NSArray<NSNumber *> *const resArr = DESafeArray(rDic[@"resourcesIdentifiers"]);
      NSSet<NSNumber *> *const resourcesIds = resArr.count > 0 ? [NSSet setWithArray:resArr] : [NSSet set];
      const NSInteger version = [DESafeNumber(rDic[@"version"]) integerValue];
      builder = [builder withRasterizedHierarchy:[[DERasterizedInfo alloc] initWithData:data
                                                                   resourcesIdentifiers:resourcesIds
                                                                                version:version]];
    }
  }
  builder = [builder withNeedsAutoLayout:[editorDataDictionary[@"needsAutoLayout"] boolValue]];
  if (auto *const scriptingMetadata = DESafeDictionary(editorDataDictionary[@"scriptingMetadata"]);
      scriptingMetadata.count) {
    builder = [builder withScriptingMetadata:scriptingMetadata];
  }

  builder = [builder withIsGenerated:[editorDataDictionary[@"isGenerated"] boolValue]];
  if (NSString *const generationSource = DESafeString(editorDataDictionary[@"generationSource"])) {
    builder = [builder withGenerationSource:generationSource];
  }
  if (NSString *const generationIdentifier = DESafeString(editorDataDictionary[@"generationIdentifier"])) {
    builder = [builder withGenerationIdentifier:generationIdentifier];
  }

  return [builder build];
}

- (NSDictionary *)dictionaryRepresentation
{
  NSMutableDictionary<NSString *, id> *const d = [NSMutableDictionary dictionary];

  if (self.position.x != 0.0 || self.position.y != 0.0) {
    d[@"position"] = DEJSONArrayFromPoint(self.position);
  }

  if (self.hidden) {
    d[@"hidden"] = @YES;
  }

  if (self.deleteWith.count > 0) {
    d[@"deleteWith"] = [self.deleteWith allObjects];
  }

  if (self.layerId != DEIdentifierInvalid) {
    d[@"layerID"] = @(self.layerId);
  }

  if (self.selectedDevice && self.selectedDevice.key.length > 0) {
    // Note: Keys differ from property names for historical reasons.
    d[@"selectedDevice"] = self.selectedDevice.key;
    d[@"selectedScreenSize"] = @[ @(self.selectedDevice.screenSize.width), @(self.selectedDevice.screenSize.height) ];
    d[@"selectedScreenScale"] = @(self.selectedDevice.screenScale);
    if (self.selectedDevice.platform.length > 0) {
      d[@"selectedPlatform"] = self.selectedDevice.platform;
    }
    if (self.selectedDevice.deviceType.length > 0) {
      d[@"selectedType"] = self.selectedDevice.deviceType;
    }
    if (self.selectedDevice.deviceIdentifier.length > 0) {
      d[@"selectedDeviceIdentifier"] = self.selectedDevice.deviceIdentifier;
    }
    d[@"selectedDeviceColor"] = self.selectedDeviceColor;
  }

  if (self.inputCountMin > 0 || self.inputCountMax > 0) {
    NSMutableDictionary *inputCount = [NSMutableDictionary dictionary];
    if (self.inputCountMin > 0) {
      inputCount[@"min"] = @(self.inputCountMin);
    }
    if (self.inputCountMax > 0) {
      inputCount[@"max"] = @(self.inputCountMax);
    }
    d[@"inputCount"] = inputCount;
  }

  if (self.fixedInputCount > 0) {
    d[@"fixedInputCount"] = @(self.fixedInputCount);
  }

  if (self.outputCountMin > 0 || self.outputCountMax > 0) {
    NSMutableDictionary *outputCount = [NSMutableDictionary dictionary];
    if (self.outputCountMin > 0) {
      outputCount[@"min"] = @(self.outputCountMin);
    }
    if (self.outputCountMax > 0) {
      outputCount[@"max"] = @(self.outputCountMax);
    }
    d[@"outputCount"] = outputCount;
  }

  if (self.unlinkedPrototype.length > 0) {
    d[@"unlinkedPrototype"] = self.unlinkedPrototype;
  }

  if (self.unlinkedComponentReferences.count > 0) {
    d[@"unlinkedComponentReferences"] = [self.unlinkedComponentReferences
      map:^NSDictionary<NSString *, NSString *> *_Nullable(DComponentReference *componentReference) {
        return [componentReference toDictionaryRepresentation];
      }];
  }

  if (NSDictionary *const libraryInfo = self.libraryInfo.dictionaryRepresentation; libraryInfo.count) {
    d[@"libraryInfo"] = libraryInfo;
  }

  if (self.variableScope != DEPatchEditorDataVariableScope::Local) {
    d[@"variableScope"] = @((NSInteger)self.variableScope);
  }

  if (self.expandedLayerGroups.count > 0) {
    d[@"expandedLayerGroups"] = [self.expandedLayerGroups allObjects];
  }

  if (self.expandedDataSections.count > 0) {
    d[@"expandedDataSections"] = [self.expandedDataSections allObjects];
  }

  if (self.documentComponentOrdering.count > 0) {
    d[@"documentComponentOrdering"] = [self.documentComponentOrdering array];
  }

  if (self.lockedLayers.count > 0) {
    d[@"lockedLayers"] = [self.lockedLayers allObjects];
  }

  if (self.javascriptAPIVersion) {
    d[@"javascriptAPIVersion"] = @(self.javascriptAPIVersion);
  }
  if (self.javascriptExpression.length) {
    d[@"javascriptExpression"] = self.javascriptExpression;
  }
  if (self.javascriptPrompt.originalPrompt.length > 0) {
    d[@"javascriptPrompt"] = @{
      @"unsubmittedPrompt" : self.javascriptPrompt.unsubmittedPrompt,
      @"originalPrompt" : self.javascriptPrompt.originalPrompt,
      @"edits" : self.javascriptPrompt.additionalEdits,
      @"lastRating" : @(self.javascriptPrompt.lastRating),
      @"codeEditorExpanded" : @(self.javascriptPrompt.codeEditorExpanded)
    };
  }
  if (self.shaderPrompt.originalPrompt.length > 0) {
    d[@"shaderPrompt"] = @{
      @"unsubmittedPrompt" : self.shaderPrompt.unsubmittedPrompt,
      @"originalPrompt" : self.shaderPrompt.originalPrompt,
      @"edits" : self.shaderPrompt.additionalEdits,
      @"lastRating" : @(self.shaderPrompt.lastRating),
      @"codeEditorExpanded" : @(self.shaderPrompt.codeEditorExpanded)
    };
  }

  if (self.componentId.length) {
    d[@"componentId"] = self.componentId;
  }

  if (self.canvasEditorData) {
    d[@"canvasEditorData"] = [self.canvasEditorData dictionaryRepresentation];
  }

  if (self.rasterizedHierarchy) {
    NSMutableDictionary<NSString *, id> *rDic = [NSMutableDictionary dictionary];
    NSString *base64Str = [self.rasterizedHierarchy.data base64EncodedStringWithOptions:0];
    if (base64Str) {
      rDic[@"data"] = base64Str;
      if (self.rasterizedHierarchy.resourcesIdentifiers.count > 0) {
        rDic[@"resourcesIdentifiers"] = [self.rasterizedHierarchy.resourcesIdentifiers allObjects];
      }
      rDic[@"version"] = @(self.rasterizedHierarchy.version);
      d[@"rasterizedHierarchy"] = rDic;
    }
  }

  if (self.needsAutoLayout) {
    d[@"needsAutoLayout"] = @YES;
  }

  if (self.scriptingMetadata) {
    d[@"scriptingMetadata"] = self.scriptingMetadata;
  }

  d[@"isGenerated"] = @(self.isGenerated);
  if (self.generationSource) {
    d[@"generationSource"] = self.generationSource;
  }
  if (self.generationIdentifier) {
    d[@"generationIdentifier"] = self.generationIdentifier;
  }

  return d;
}

+ (instancetype)emptyRootEditorData
{
  return [self fromDictionaryRepresentation:@{}];
}

@end

NS_ASSUME_NONNULL_END
