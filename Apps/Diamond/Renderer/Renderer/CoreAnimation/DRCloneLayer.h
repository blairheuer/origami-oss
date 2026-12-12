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

#import <QuartzCore/QuartzCore.h>

#import <Renderer/DRCALayer.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
// NOLINTNEXTLINE(facebook-missing-designated-initializer-check): `-init` is the designated initializer and `+new` is supported.
@interface DRCloneLayer : DRCALayer

- (instancetype)init NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

- (void)setReferencedLayer:(nullable CALayer *)referencedLayer hidesReferencedLayer:(BOOL)hidesReferencedLayer;

@end

NS_ASSUME_NONNULL_END
