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
#import <diamond/foundation/text_attributes.h>

extern const NSRange DEMaxRange;

typedef NS_ENUM(NSInteger, DETextAttributeAction) {
  DETextAttributeUpdateActionAdd,
  DETextAttributeUpdateActionRemove,
};

@class DEValue;

@interface DETextAttributesModel : NSObject

#pragma mark - Initializers

// Default initializer, creates a model with the cpp struct of text attributes
+ (instancetype)modelWithEngineTextAttributes:(diamond::engine::TextAttributes)engineTextAttributes;

// Creates a new TextAttributes using a dictionary Tag Identifiers => Values
+ (instancetype)modelWithTextAttributesValuesByPort:(NSDictionary<NSNumber *, DEValue *> *)textAttributesByPort;

// Creates a new instance of TextAttributes by adding a new value with a port tag identifier on a selected range.
- (instancetype)attributesByAddingTextAttribute:(DEValue *)value forTag:(DEIdentifier)tag onRange:(NSRange)range;

// Creates a new instance of TextAttributes by either adding or removing a range on one of the existing attributes.
- (instancetype)attributesByUpdatingRange:(NSRange)range withAction:(DETextAttributeAction)action;

// Pushes multiple attributes at once into the existing attributes and creates a new instance.
- (instancetype)attributesByAddingAttributesValuesByPort:(NSDictionary<NSNumber *, DEValue *> *)textAttributesByPort
                                                 onRange:(NSRange)range;

#pragma mark - Utilities

- (BOOL)isEqualToTextAttributesModel:(DETextAttributesModel *)other;

- (diamond::engine::TextAttributes)engineTextAttributes;

// Returns an unique array of values that correspond to an specific Tag attribute within a range.
- (NSArray<DEValue *> *)attributesValueForTag:(DEIdentifier)tag
                                      onRange:(NSRange)range
                              shouldClipRange:(BOOL)shouldClipRange;

@end
