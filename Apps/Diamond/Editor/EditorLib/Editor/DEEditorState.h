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

@class DEEditorFocus;

D_FINAL_CLASS
@interface DEEditorState : NSObject <NSCopying>

@property (nonatomic, readonly) DEIdentifier currentContainerID;
@property (nonatomic, readonly, copy) DEEditorFocus *focus;
@property (nonatomic, readonly) DEIdentifier selectedRenderer;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithCurrentContainerID:(DEIdentifier)currentContainerID
                                     focus:(DEEditorFocus *)focus
                          selectedRenderer:(DEIdentifier)selectedRenderer NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
