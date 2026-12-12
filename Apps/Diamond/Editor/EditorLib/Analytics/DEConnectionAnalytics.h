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

@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DEPortBindingCreationSource) {
  DEPortBindingCreationSourceClickedPortName,
  DEPortBindingCreationSourceDraggedConnection,
};

typedef NS_ENUM(NSUInteger, DEConnectionCreationSource) {
  DEConnectionCreationSourceDrag,
  DEConnectionCreationSourceShiftClicked,
  DEConnectionCreationSourceDraggedPatchOnExistingConnection,
};

/**
 Helper class to send analytics events for creating connections and bindings
 */
@interface DEConnectionAnalytics : NSObject

+ (void)trackCreationOfBindingOnPort:(DEPortModel *)port
                        selectedPort:(DEIdentifier)selectedPort
                           wholePort:(BOOL)wholePort
                              source:(DEPortBindingCreationSource)source;

+ (void)trackCreationOfConnectionWithSource:(DEConnectionCreationSource)source;

@end

NS_ASSUME_NONNULL_END
