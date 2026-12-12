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

#import <DYDesktop/DYContainerView.h>
#import <Model/DEPatchType.h>
#import <PatchPickerCore/DEPatchPickerType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchPickerToggleButtonComponent;

@protocol DEPatchPickerToggleButtonComponentDelegate <NSObject>

- (void)patchPickerToggleDidChange:(DEPatchPickerToggleButtonComponent *)toggleButton newTab:(DEPatchPickerType)newTab;

@end

@interface DEPatchPickerToggleButtonComponent : DYContainerView <DYAutoSizableView>

D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, weak) id<DEPatchPickerToggleButtonComponentDelegate> delegate;
@property (nonatomic, readwrite, assign) DEPatchPickerType tab;

- (instancetype)initWithTab:(DEPatchType)patchType;
- (instancetype)initWithPatchPickerType:(DEPatchPickerType)patchPickerType;
- (void)hideButtonForType:(DEPatchPickerType)patchPickerType;
- (void)showButtonForType:(DEPatchPickerType)patchPickerType;
- (void)setHidden:(BOOL)isHidden forButtonForType:(DEPatchPickerType)patchPickerType;
- (void)setSearchCountsForPatches:(NSUInteger)patchesCount layers:(NSUInteger)layersCount;

@end

NS_ASSUME_NONNULL_END
