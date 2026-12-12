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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

@class DEResourceInfo;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEAssetOperationsToastBlock)(NSString *message, BOOL isSuccess);

/// Coordinates asset export operations for the Asset Manager.
@interface DEAssetOperationsCoordinator : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithToastBlock:(DEAssetOperationsToastBlock)toastBlock NS_DESIGNATED_INITIALIZER;

#pragma mark - Export Operations

/// Exports assets to the filesystem. Presents appropriate panel based on count:
/// - Single asset: NSSavePanel with suggested filename
/// - Multiple assets: NSOpenPanel for directory selection
- (void)exportAssets:(NSArray<DEResourceInfo *> *)assets fromWindow:(NSWindow *)window;

@end

NS_ASSUME_NONNULL_END
