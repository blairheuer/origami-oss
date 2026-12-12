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

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEEditorConnectionManager;
@class DEPatchContainer;
@class DEPatchLibrary;
@class DEPatchInstance;
@class DEPortBindingsState;

NS_ASSUME_NONNULL_BEGIN

/**
 Struct to hold output of our mock document with useful properties
 */
struct DEMockDocumentInfo {
  DEComposition *composition;
  DEPatchContainer *currentContainer;
  DEPortBindingsState *bindingsState;
  DEPatchInstance *firstSublayer;
};

/**
 Helper class to generate a mockument for tests involving bindings and states
 */
@interface DEMockDocumentTestUtils : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPatchLibrary:(DEPatchLibrary *)patchLibrary
                   connectionManager:(DEEditorConnectionManager *)connectionManager NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, strong) DEPatchLibrary *patchLibrary;
@property (nonatomic, readonly, strong) DEEditorConnectionManager *connectionManager;

#pragma mark - Builders

- (DEMockDocumentInfo)simplePatchModelWithNonBoundLayer;
- (DEMockDocumentInfo)simplePatchModelWithPortBound:(DEIdentifier)tag;
- (DEMockDocumentInfo)simplePatchModelWithPortBound:(DEIdentifier)tag component:(NSUInteger)component;

@end

NS_ASSUME_NONNULL_END
