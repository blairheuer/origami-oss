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

#import <EditorLib/DEEditor.h>

@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@interface DEEditor (Mutations)

/**
 Sets the size component of the size ports and constrains other values if necessary.
 It also breaks constraining if size is set to one of the special values
 */
- (void)setSizeValues:(NSDictionary<NSNumber *, DEValue *> *)values component:(NSUInteger)component;

@end

NS_ASSUME_NONNULL_END
