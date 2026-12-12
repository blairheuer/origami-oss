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
#import <Utils/DDefines.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@class DComponentReference;
@class DECanvasEditorData;
@class DEPatchEditorDataJavascriptPrompt;
@class DEPatchEditorDataLibraryInfo;
@class DEPatchEditorDataShaderPrompt;
@class DERasterizedInfo;
@class DESelectedDevice;

D_FINAL_CLASS
@interface DEPatchEditorData : NSObject <NSCopying>

@property (nonatomic, readonly) DEPatchPosition position;
@property (nonatomic, readonly) BOOL hidden;
@property (nullable, nonatomic, readonly, copy) NSSet<NSNumber *> *deleteWith;
@property (nonatomic, readonly) DEIdentifier layerId;
@property (nonatomic, readonly) NSInteger inputCountMin;
@property (nonatomic, readonly) NSInteger inputCountMax;
@property (nonatomic, readonly) NSInteger outputCountMin;
@property (nonatomic, readonly) NSInteger outputCountMax;
@property (nullable, nonatomic, readonly, copy) NSString *unlinkedPrototype;
@property (nullable, nonatomic, readonly, copy) NSArray<DComponentReference *> *unlinkedComponentReferences;
@property (nullable, nonatomic, readonly, copy) DEPatchEditorDataLibraryInfo *libraryInfo;
@property (nullable, nonatomic, readonly, copy) NSSet<NSNumber *> *expandedLayerGroups;
@property (nullable, nonatomic, readonly, copy) NSSet<NSString *> *expandedDataSections;
@property (nullable, nonatomic, readonly, copy) NSSet<NSNumber *> *lockedLayers;
@property (nullable, nonatomic, readonly, copy) NSOrderedSet<NSString *> *documentComponentOrdering;
@property (nullable, nonatomic, readonly, copy) DESelectedDevice *selectedDevice;
@property (nullable, nonatomic, readonly, copy) NSString *selectedDeviceColor;
@property (nonatomic, readonly) NSUInteger javascriptAPIVersion;
@property (nullable, nonatomic, readonly, copy) NSString *javascriptExpression;
@property (nullable, nonatomic, readonly, copy) DEPatchEditorDataJavascriptPrompt *javascriptPrompt;
@property (nullable, nonatomic, readonly, copy) DEPatchEditorDataShaderPrompt *shaderPrompt;
@property (nullable, nonatomic, readonly, copy) NSString *componentId;
@property (nonatomic, readonly) DEPatchEditorDataVariableScope variableScope;
@property (nullable, nonatomic, readonly, copy) DECanvasEditorData *canvasEditorData;
@property (nullable, nonatomic, readonly, copy) DERasterizedInfo *rasterizedHierarchy;
@property (nonatomic, readonly) BOOL needsAutoLayout;
@property (nullable, nonatomic, readonly, copy) JSONObj *scriptingMetadata;
@property (nonatomic, readonly) BOOL isGenerated;
@property (nullable, nonatomic, readonly, copy) NSString *generationSource;
@property (nullable, nonatomic, readonly, copy) NSString *generationIdentifier;
@property (nonatomic, readonly) NSInteger fixedInputCount;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPosition:(DEPatchPosition)position
                          hidden:(BOOL)hidden
                      deleteWith:(nullable NSSet<NSNumber *> *)deleteWith
                         layerId:(DEIdentifier)layerId
                   inputCountMin:(NSInteger)inputCountMin
                   inputCountMax:(NSInteger)inputCountMax
                  outputCountMin:(NSInteger)outputCountMin
                  outputCountMax:(NSInteger)outputCountMax
               unlinkedPrototype:(nullable NSString *)unlinkedPrototype
     unlinkedComponentReferences:(nullable NSArray<DComponentReference *> *)unlinkedComponentReferences
                     libraryInfo:(nullable DEPatchEditorDataLibraryInfo *)libraryInfo
             expandedLayerGroups:(nullable NSSet<NSNumber *> *)expandedLayerGroups
            expandedDataSections:(nullable NSSet<NSString *> *)expandedDataSections
                    lockedLayers:(nullable NSSet<NSNumber *> *)lockedLayers
       documentComponentOrdering:(nullable NSOrderedSet<NSString *> *)documentComponentOrdering
                  selectedDevice:(nullable DESelectedDevice *)selectedDevice
             selectedDeviceColor:(nullable NSString *)selectedDeviceColor
            javascriptAPIVersion:(NSUInteger)javascriptAPIVersion
            javascriptExpression:(nullable NSString *)javascriptExpression
                javascriptPrompt:(nullable DEPatchEditorDataJavascriptPrompt *)javascriptPrompt
                    shaderPrompt:(nullable DEPatchEditorDataShaderPrompt *)shaderPrompt
                     componentId:(nullable NSString *)componentId
                   variableScope:(DEPatchEditorDataVariableScope)variableScope
                canvasEditorData:(nullable DECanvasEditorData *)canvasEditorData
             rasterizedHierarchy:(nullable DERasterizedInfo *)rasterizedHierarchy
                 needsAutoLayout:(BOOL)needsAutoLayout
               scriptingMetadata:(nullable JSONObj *)scriptingMetadata
                     isGenerated:(BOOL)isGenerated
                generationSource:(nullable NSString *)generationSource
            generationIdentifier:(nullable NSString *)generationIdentifier
                 fixedInputCount:(NSInteger)fixedInputCount NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
