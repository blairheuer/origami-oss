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

#import <Model/DEMainLookup.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Resolves a library item's own instance to its component main, so model classifications that need a main lookup
/// (`-canContainChildLayers:`) work on library items outside any document.
D_FINAL_CLASS
@interface DEMCPLibraryMainLookup : NSObject <DEMainLookup>

D_INIT_AND_NEW_UNAVAILABLE

/// `componentAndValues` is the item's main when it is a component, nil for built-ins.
- (instancetype)initWithComponentAndValues:(nullable DEComponentAndValues *)componentAndValues
  NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
