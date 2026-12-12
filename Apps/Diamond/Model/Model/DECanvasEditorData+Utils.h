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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DECanvasEditorData.h>
#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponent;
@class DEValue;

@interface DECanvasEditorData (Utils)

- (instancetype)initWithDictionaryRepresentation:(NSDictionary<NSString *, id> *)d;

- (NSDictionary<NSString *, id> *)dictionaryRepresentation;

/// Creates a new canvas metadata for a component given an offset and the values
/// with that information it tries to figure out the appropriate size.
/// this can return nil if the main component is not a layer one.
/// @param component a main component.
/// @param offset the preferred starting position for the component.
/// @param values a dictionary with the values of the inner layers of the component.
+ (nullable instancetype)newCanvasMetadataForComponent:(DEComponent *)component
                                              atOffset:(const CGPoint &)offset
                                            withValues:(DIdentifierDictionary<DEValue *> *const)values;

- (instancetype)canvasMetadataWithResizableSize:(CGSize)resizableSize;

@end
NS_ASSUME_NONNULL_END
