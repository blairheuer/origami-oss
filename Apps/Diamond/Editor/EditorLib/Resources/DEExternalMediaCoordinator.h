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

#import <Model/DEResourceType.h>

/// Helper protocol to handle picking/transitioning external media into Studio
@protocol DEExternalMediaCoordinator <NSObject>

/// @note pickedURL will be nil if cancelled
- (void)showMediaPickerForType:(DEResourceType)type
                        window:(NSWindow *)window
                    completion:(void (^)(NSURL *pickedURL))completion;

/// Returns an array of valid UTI types Studio will accept for pasting.
- (NSArray *)validPastedDataContentTypes;

/// Returns the assumed origin scale for image pasting.
- (CGFloat)assumedOriginScaleForImagePasting;

@end
