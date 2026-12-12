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

#ifndef DE_DEPatchObserver_h
#define DE_DEPatchObserver_h

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

/**
 + A patch observer can be attached to a patch view for a given ID.
 + and can be used for short term events. This system isn't designed
 + to be used for longer term observation due to performance constraints.
 + */
@protocol DEPatchObserver <NSObject>

/// Called when the mouse enters this patch view
- (void)patch:(DEIdentifier)patch isHovered:(BOOL)hovered;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEPatchObserver_h
