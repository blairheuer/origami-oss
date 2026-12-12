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

#import <Model/DEWelcomeWindowSection.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWelcomeWindowSidebarItem;

D_FINAL_CLASS
@interface DEWelcomeWindowSidebarSectionItem : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *title;
@property (nullable, nonatomic, readonly, copy) NSString *buttonTitle;
@property (nonatomic, readonly, copy) NSArray<DEWelcomeWindowSidebarItem *> *items;
@property (nonatomic, readonly) DEWelcomeWindowSection section;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTitle:(NSString *)title
                  buttonTitle:(nullable NSString *)buttonTitle
                        items:(NSArray<DEWelcomeWindowSidebarItem *> *)items
                      section:(DEWelcomeWindowSection)section NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
