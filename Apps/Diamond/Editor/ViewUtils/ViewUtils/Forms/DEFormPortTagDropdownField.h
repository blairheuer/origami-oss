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

#import <Model/DEIdentifier.h>
#import <Model/DETypeInfo.h>
#import <ViewUtils/DEFormDropdownField.h>

NS_ASSUME_NONNULL_BEGIN

struct DEPortTagUsage {
  BOOL isUsed = NO;
  NSString *usageTitle;
};

/**
 Special dropdown to show port tag names, but actually return a port tag integer.
 This takes in a block to validate menu items so we can disable already used port tags
 */
@interface DEFormPortTagDropdownField : DEFormDropdownField

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithTag:(DEIdentifier)tag
               tagIsEnabled:(nullable DEPortTagUsage (^)(DEIdentifier tag))isEnabled
            tagSupportsType:(DETypeInfo *)typeInfo
              onTagSelected:(void (^)(DEIdentifier tag, BOOL isCustom))onTagSelected NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithOptions:(NSArray<NSString *> *)options
                  selectedIndex:(NSInteger)selectedIndex
                       onChange:(DEFormDropdownFieldOnChange)onChange NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
