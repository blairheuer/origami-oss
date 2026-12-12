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
#import <Model/DEResourceType.h>

@class DEPortModel;

@protocol DEMediaPreviewComponentResponder <NSObject>

- (NSArray *)validFileExtensionsForMediaPreviewOfType:(DEResourceType)type;

- (NSArray *)validPastedDataContentTypesForMediaPreview;

- (void)mediaPreviewRemovedMediaForPort:(DEPortModel *)port;

- (void)mediaPreviewWasUpdatedWithURL:(NSURL *)URL forPort:(DEIdentifier)port;

- (void)mediaPreviewWasUpdatedWithData:(NSData *)data
                                  type:(NSString *)type
                              fileName:(NSString *)fileName
                               forPort:(DEIdentifier)port;

- (void)mediaPreviewOfType:(DEResourceType)type wasDoubleClickedForPorts:(NSArray<NSNumber *> *)portIdentifiers;

@end
