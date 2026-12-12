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

@class DEEditorFocus;
@class DEModelController;
@class DEPatchLibrary;
@class DEPortValuesManager;
@class DEWirelessBroadcastState;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPatchEditorInsertionContext : NSObject

@property (nonatomic, readonly, strong) DEEditorFocus *focus;
@property (nonatomic, readonly, strong) DEModelController *modelController;
@property (nonatomic, readonly, strong) DEPatchLibrary *patchLibrary;
@property (nonatomic, readonly, strong) DEPortValuesManager *portValuesManager;
@property (nonatomic, readonly, strong) DEWirelessBroadcastState *wirelessBroadcastState;
@property (nonatomic, readonly) BOOL preventInsertionBetweenExistingConnection;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFocus:(DEEditorFocus *)focus
                            modelController:(DEModelController *)modelController
                               patchLibrary:(DEPatchLibrary *)patchLibrary
                          portValuesManager:(DEPortValuesManager *)portValuesManager
                     wirelessBroadcastState:(DEWirelessBroadcastState *)wirelessBroadcastState
  preventInsertionBetweenExistingConnection:(BOOL)preventInsertionBetweenExistingConnection NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
