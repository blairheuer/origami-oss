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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifierMap.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceType.h>
#import <Model/DEValueType.h>
#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const defaultPatchTitle;

@class DEValue;

@protocol DEMainLookup;
@protocol DEPortValueReader;

@interface DEPatchInstance (Utils)
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *visibleInputs;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *visibleOutputs;

- (BOOL)layoutIsEnabledForContainerWithPortReader:(nonnull id<DEPortValueReader>)portValuesReader
                                       mainLookup:(id<DEMainLookup>)mainLookup;
- (BOOL)layoutPositionIsAbsoluteWithPortReader:(nonnull id<DEPortValueReader>)portValuesReader;

- (void)mapValuesFromPortTagToPortID:(NSDictionary<NSNumber *, DEValue *> *)tagToValue
                               addTo:(DIdentifierMutableDictionary<DEValue *> *)values;

/// Returns a dictionary created from the inputs array where the key is the port tag.
- (NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)inputsByTag;

/// Returns a dictionary created from the outputs array where the key is the port tag.
- (NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)outputsByTag;

/// Returns an array of inputs, if any, that match the provided type, we don't care about subtype.
- (NSArray<DEPortModel *> *)inputsByType:(DEValueType)type;

/// Returns an array of outputs, if any, that match the provided type, we don't care about subtype.
- (NSArray<DEPortModel *> *)outputsByType:(DEValueType)type;

/// Returns an array of untagged inputs if any.
- (NSArray<DEPortModel *> *)untaggedInputs;

- (BOOL)hasBeenRenamed;

- (BOOL)isEqualExceptForEditorData:(DEPatchInstance *)patch;
@end

@interface DEPatchContainer (Utils)
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *visibleInputs;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *visibleOutputs;

/// Determines the reference layer for insertion and finds the parent (if any) to determine if is a sublayer container.
- (BOOL)isReferenceLayerInsideASublayerContainer:(nonnull NSSet<NSNumber *> *)selectedLayerIDs;
/**
 Returns a best guess of how big this component is. If the size of the component cannot be determine it returns a default size of 300x300
 */
- (CGSize)estimatedComponentSizeWithStaticValues:(DIdentifierDictionary<DEValue *> *)staticPortValues;
- (void)mapValuesFromPortTagToPortID:(NSDictionary<NSNumber *, DEValue *> *)tagToValue
                               addTo:(DIdentifierMutableDictionary<DEValue *> *)values;

- (NSArray<DEConnectionModel *> *)remappedConnections:(DEIdentifierMap)identifierMap;

- (BOOL)isEqualExceptForEditorData:(DEPatchContainer *)patch;

@end

@interface DEBuiltin (Utils)
- (instancetype)copyByChangingAllIdentifiersRecursively;
@end

@interface DEBuiltinInstance (Utils)
- (instancetype)copyByChangingAllIdentifiersRecursively;
@end

NS_ASSUME_NONNULL_END
