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
#import <ViewUtils/DEDetailsRowEnumDefines.h>

@class DEComponentDetailSection;
@class DEComponentDetailsRowItem;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEComponentDetailsRowItem : NSObject <NSCopying>

@property (nonatomic, readonly) NSUInteger identifier;
@property (nonatomic, readonly) DEDetailsRowType rowType;
@property (nonatomic, readonly) BOOL flattenChildren;
@property (nullable, nonatomic, readonly, copy) DEComponentDetailSection *section;
@property (nullable, nonatomic, readonly, copy) id item;
@property (nonatomic, readonly) NSUInteger itemIndexInSection;
@property (nullable, nonatomic, readonly, copy) NSArray<DEComponentDetailsRowItem *> *rows;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(NSUInteger)identifier
                           rowType:(DEDetailsRowType)rowType
                   flattenChildren:(BOOL)flattenChildren
                           section:(nullable DEComponentDetailSection *)section
                              item:(nullable id)item
                itemIndexInSection:(NSUInteger)itemIndexInSection
                              rows:(nullable NSArray<DEComponentDetailsRowItem *> *)rows NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
