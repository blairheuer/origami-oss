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

#import <EditorLib/DEPatchPickerSectionSelectionState.h>

#import "DEPatchPickerSectionControllerUIPickerInterface.h"

NS_ASSUME_NONNULL_BEGIN

/**
 Sections can conform to this protocol to provide custom UI.
 TODO: For now, this is the only supported patch picker section type.
 Eventually DEPatchPickerSectionControllerProvidesItems will also be supported.
 */
@protocol DEPatchPickerSectionControllerProvidesUI <NSObject>

- (NSImage *)sectionIcon;

/**
 Similar to -initializeWithPickerInterface which will also be called for custom UI sections, but this specific variant
 provides an interface to trigger events in the patch picker and to vend insertion information from the picker section.
 */
- (void)initializeWithPickerUIInterface:(id<DEPatchPickerSectionControllerUIPickerInterface>)uiInterface;

/**
 The picker is split into 3 sections and a custom section is able to provide UI for all of them
 or it can just provide some of them (e.g. content + footer, but no header)
 */

/**
 This view should use layout and be adaptable width, since certain persistent UI may render next to it
 */
- (nullable DYView *)customHeaderView;

/**
 This view will be used to size the content of the picker. If nil is returned here then this will have height of 0.
 This view should be sized to fit the width of the constrained size, but the height can be anything from 0 -> size.height
 */
- (nullable DYView *)customContentViewWithConstrainedSize:(CGSize)size;

/**
 This view should use layout and be adaptable width, since certain persistent UI may render next to it
 */
- (nullable DYView *)customFooterView;

#pragma mark - View Lifecycle

- (void)sectionWillAppear;
- (void)sectionDidAppear;
- (void)sectionWillDisappear;
- (void)sectionDidDisappear;

@end

NS_ASSUME_NONNULL_END
