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

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEPatchEditorData+Defines.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@class DComponentReference;
@class DECanvasEditorData;
@class DEPatchEditorData;
@class DEPatchEditorDataJavascriptPrompt;
@class DEPatchEditorDataLibraryInfo;
@class DEPatchEditorDataShaderPrompt;
@class DERasterizedInfo;
@class DESelectedDevice;

@interface DEPatchEditorDataBuilder : NSObject

+ (instancetype)patchEditorData;
+ (instancetype)patchEditorDataFromExistingPatchEditorData:(DEPatchEditorData *)existingPatchEditorData;

- (DEPatchEditorData *)build;
- (instancetype)withPosition:(DEPatchPosition)position;
- (instancetype)withHidden:(BOOL)hidden;
- (instancetype)withDeleteWith:(nullable NSSet<NSNumber *> *)deleteWith;
- (instancetype)withLayerId:(DEIdentifier)layerId;
- (instancetype)withInputCountMin:(NSInteger)inputCountMin;
- (instancetype)withInputCountMax:(NSInteger)inputCountMax;
- (instancetype)withOutputCountMin:(NSInteger)outputCountMin;
- (instancetype)withOutputCountMax:(NSInteger)outputCountMax;
- (instancetype)withUnlinkedPrototype:(nullable NSString *)unlinkedPrototype;
- (instancetype)withUnlinkedComponentReferences:(nullable NSArray<DComponentReference *> *)unlinkedComponentReferences;
- (instancetype)withLibraryInfo:(nullable DEPatchEditorDataLibraryInfo *)libraryInfo;
- (instancetype)withExpandedLayerGroups:(nullable NSSet<NSNumber *> *)expandedLayerGroups;
- (instancetype)withExpandedDataSections:(nullable NSSet<NSString *> *)expandedDataSections;
- (instancetype)withLockedLayers:(nullable NSSet<NSNumber *> *)lockedLayers;
- (instancetype)withDocumentComponentOrdering:(nullable NSOrderedSet<NSString *> *)documentComponentOrdering;
- (instancetype)withSelectedDevice:(nullable DESelectedDevice *)selectedDevice;
- (instancetype)withSelectedDeviceColor:(nullable NSString *)selectedDeviceColor;
- (instancetype)withJavascriptAPIVersion:(NSUInteger)javascriptAPIVersion;
- (instancetype)withJavascriptExpression:(nullable NSString *)javascriptExpression;
- (instancetype)withJavascriptPrompt:(nullable DEPatchEditorDataJavascriptPrompt *)javascriptPrompt;
- (instancetype)withShaderPrompt:(nullable DEPatchEditorDataShaderPrompt *)shaderPrompt;
- (instancetype)withComponentId:(nullable NSString *)componentId;
- (instancetype)withVariableScope:(DEPatchEditorDataVariableScope)variableScope;
- (instancetype)withCanvasEditorData:(nullable DECanvasEditorData *)canvasEditorData;
- (instancetype)withRasterizedHierarchy:(nullable DERasterizedInfo *)rasterizedHierarchy;
- (instancetype)withNeedsAutoLayout:(BOOL)needsAutoLayout;
- (instancetype)withScriptingMetadata:(nullable JSONObj *)scriptingMetadata;
- (instancetype)withIsGenerated:(BOOL)isGenerated;
- (instancetype)withGenerationSource:(nullable NSString *)generationSource;
- (instancetype)withGenerationIdentifier:(nullable NSString *)generationIdentifier;
- (instancetype)withFixedInputCount:(NSInteger)fixedInputCount;

@end

NS_ASSUME_NONNULL_END
