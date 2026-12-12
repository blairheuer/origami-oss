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
#import <Utils/DDefines.h>

@interface DEPortEditorData : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

- (nullable instancetype)initWithDictionaryRepresentation:(NSDictionary *)editorDataDictionary;

+ (instancetype)defaultEditorData;

+ (instancetype)editorDataWithHidden:(BOOL)hidden
                            hiddenValue:(BOOL)valueHidden
                            enumOptions:(NSArray<NSString *> *)enumOptions
                                  about:(NSString *)about
                               category:(NSString *)category
                              isVariant:(BOOL)isVariant
                  passthroughForPortTag:(NSUInteger)passthroughForPortTag
                           hasReference:(BOOL)hasReference
                       referencePortTag:(NSUInteger)referencePortTag
                 aspectRatioConstrained:(BOOL)aspectRatioConstrained
                             hiddenName:(BOOL)hiddenName
                    globalVariableProxy:(BOOL)globalVariableProxy
                virtualSublayerAutoProp:(BOOL)virtualSublayerAutoProp
  doNotCopyValueAcrossDeletedConnection:(BOOL)doNotCopyValueAcrossDeletedConnection;

+ (instancetype)hidePort;
+ (instancetype)hideValue;

@property (nonatomic, readonly, assign) BOOL hiddenValue;
@property (nonatomic, readonly, assign) BOOL hidden;
@property (nonatomic, readonly, copy) NSArray<NSString *> *enumOptions;
@property (nonatomic, readonly, assign) BOOL isVariant;
@property (nonatomic, readonly, copy) NSString *about;
@property (nonatomic, readonly, copy) NSString *category;
@property (nonatomic, readonly, assign) NSUInteger passthroughForPortTag;
// Some ports might just be "placeholders" for a more complex structure. For example text ports might contain an array of many attributes.
@property (nonatomic, readonly, assign) BOOL hasReference;
@property (nonatomic, readonly, assign) NSUInteger referencePortTag;
@property (nonatomic, readonly, getter=isAspectRatioConstrained, assign) BOOL aspectRatioConstrained;
@property (nonatomic, readonly, assign) BOOL hiddenName;
// Flag input ports that are acting like a global wireless receiver.  These are used in the case where global wireless receivers and their associated broadcasters are not in the same container so we need to get the value for the receiver from outside the container.
@property (nonatomic, readonly, assign) BOOL globalVariableProxy;
// Flag noting that this port is an auto-prop created to handle virtual output ports. Note that this could be on
// an input or output port as inputs are also created when creating an output without a corresponding input.
@property (nonatomic, readonly, assign) BOOL virtualSublayerAutoProp;
// Flag to force this port to not copy the value across deleted connections. This is used by
// -[DEValue valueToCopyAcrossRemovedConnectionToPort:inPatchGraph:] to special case certain
// ports to avoid persisting values. For example, this is used to avoid copying settings JSONs
// from Scroll Settings to the Settings port on the Scroll patch.
@property (nonatomic, readonly, assign) BOOL doNotCopyValueAcrossDeletedConnection;

- (BOOL)isEqualToEditorData:(DEPortEditorData *)ed;

- (NSDictionary *)dictionaryRepresentation;

#pragma mark - Mutations

- (instancetype)withHidden:(BOOL)hidden;
- (instancetype)withHiddenValue:(BOOL)hiddenValue;
- (instancetype)withEnumOptions:(NSArray<NSString *> *)enumOptions;
- (instancetype)withCategory:(NSString *)category;
- (instancetype)withIsVariant:(BOOL)isVariant;
- (instancetype)withAbout:(NSString *)about;
- (instancetype)withReferenceRemoved;
- (instancetype)withAspectRatioConstrained:(BOOL)aspectRatioConstrained;
- (instancetype)withGlobalVariableProxy:(BOOL)globalVariableProxy;
- (instancetype)withVirtualSublayerAutoProp:(BOOL)virtualSublayerAutoProp;
- (instancetype)withDoNotCopyValueAcrossDeletedConnection:(BOOL)doNotCopyValueAcrossDeletedConnection;

@end
