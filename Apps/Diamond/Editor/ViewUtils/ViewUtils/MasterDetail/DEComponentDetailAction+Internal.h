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

#import <ViewUtils/DEComponentDetailAction.h>

@class DEComponentDetailSection;

NS_ASSUME_NONNULL_BEGIN

/**
 Allows us to fill in read-only info for the action
 */
@interface DEComponentDetailAction ()

@property (nonatomic, readwrite, weak) DEComponentDetailSection *section;
@property (nonatomic, readwrite, assign) NSUInteger rowIndex;
@property (nonatomic, readwrite, weak) id representedObject;

@end

NS_ASSUME_NONNULL_END
