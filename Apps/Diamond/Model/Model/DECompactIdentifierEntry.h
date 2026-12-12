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

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DECompactIdentifierKind) {
  DECompactIdentifierKindContainer,
  DECompactIdentifierKindPatch,
  DECompactIdentifierKindPort,
  DECompactIdentifierKindResource,
};

/// An identifier registered in a DECompactIdentifierRegistry, along with what it identifies.
D_FINAL_CLASS
@interface DECompactIdentifierEntry : NSObject <NSCopying>

@property (nonatomic, readonly) DEIdentifier identifier;
@property (nonatomic, readonly) DECompactIdentifierKind kind;
/// The patch owning a patch port; the container for patches and container ports; itself for the container and resources.
@property (nonatomic, readonly) DEIdentifier ownerIdentifier;

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)containerWithIdentifier:(DEIdentifier)identifier;
+ (instancetype)patchWithIdentifier:(DEIdentifier)identifier container:(DEIdentifier)containerIdentifier;
+ (instancetype)portWithIdentifier:(DEIdentifier)identifier owner:(DEIdentifier)ownerIdentifier;
+ (instancetype)resourceWithIdentifier:(DEIdentifier)identifier;

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                              kind:(DECompactIdentifierKind)kind
                   ownerIdentifier:(DEIdentifier)ownerIdentifier NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
