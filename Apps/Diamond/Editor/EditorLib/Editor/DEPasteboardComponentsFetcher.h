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

#import <AppKit/AppKit.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

// fetch components from composition or ExternalComponent for copy pasteboard
@protocol DEPasteboardComponentsFetcher <NSObject>

@property (nullable, nonatomic, readonly, strong) DEPatchContainer *container;
@property (nullable, nonatomic, readonly, strong) NSDictionary<NSString *, DEComponent *> *documentComponents;
@property (nullable, nonatomic, readonly, strong) NSDictionary<NSString *, DEExternalComponent *> *externalComponents;

- (nullable DEComponent *)documentComponentWithID:(DEIdentifier)documentComponentId;

@end

NS_ASSUME_NONNULL_END
