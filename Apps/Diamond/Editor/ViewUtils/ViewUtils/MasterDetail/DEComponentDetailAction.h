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

NS_ASSUME_NONNULL_BEGIN

@class DEComponentDetailSection;

/**
 A model object to represent an action on either a row or a section header in the component view controller.
 */
@interface DEComponentDetailAction : NSObject

/**
 Creates a new action with an icon displayed as the content

 @param identifier A unique string to identify this action
 @param style The style of the action - whether it shows a border or just the content
 @param icon The icon to display for this action, it will be tinted accordingly based on selection state
 @param showOnlyOnHover If false, the icon will always show.
 @return A new action instance. The readonly fields will be populated automatically so when this
 action is invoked they can be used to determine what to call in response to the action
 */
+ (instancetype)actionWithIdentifier:(NSString *)identifier
                                icon:(nullable NSImage *)icon
                     showOnlyOnHover:(BOOL)showOnlyOnHover;

@property (nonatomic, readonly, strong) NSImage *icon;
@property (nonatomic, readonly, strong) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL showOnlyOnHover;

/**
 Will be set automatically - allowing you to know what section this action applies to
 */
@property (nonatomic, readonly, weak) DEComponentDetailSection *section;

/**
 Will be set automatically. If this action is for a section header then this will be NSNotFound
 */
@property (nonatomic, readonly, assign) NSUInteger rowIndex;

/**
 The represented object for the given row (or nil if -isSectionAction returns true)
 */
@property (nonatomic, readonly, weak) id representedObject;

/**
 Convenience checker to know if this action is for a section or a row inside of the section
 */
@property (nonatomic, readonly) BOOL isSectionAction;

@end

NS_ASSUME_NONNULL_END
