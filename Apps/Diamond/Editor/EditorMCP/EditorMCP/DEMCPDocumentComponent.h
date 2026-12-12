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

#import <Utils/DDefines.h>

@class DEComponent;
@class DEComposition;

NS_ASSUME_NONNULL_BEGIN

/// A component an agent can read: a document component, or an external one (read-only).
D_FINAL_CLASS
@interface DEMCPDocumentComponent : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithComponent:(DEComponent *)component external:(BOOL)external NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, strong) DEComponent *component;
@property (nonatomic, readonly, assign) BOOL external;

/// The document components in the order of the component list, then the external components by name. Virtual Sublayers
/// are left out: they are part of the component that contains them.
+ (NSArray<DEMCPDocumentComponent *> *)componentsOfComposition:(DEComposition *)composition;

/// How many instances of each prototype the document has, across the root and every component.
+ (NSCountedSet<NSString *> *)instanceCountsOfComposition:(DEComposition *)composition;

/// The component with the given prototype, including the dependencies of external components.
+ (nullable DEMCPDocumentComponent *)componentWithPrototype:(NSString *)prototype
                                                composition:(DEComposition *)composition;

@end

NS_ASSUME_NONNULL_END
