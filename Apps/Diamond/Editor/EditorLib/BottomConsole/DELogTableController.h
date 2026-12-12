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

#import <Cocoa/Cocoa.h>

#import <EditorLib/DEBottomHUDSurface.h>
#import <Utils/DDefines.h>

@class DEModelController;
@class DEPatchIndexPathModel;
@protocol DELogTableControllerDelegate;

NS_ASSUME_NONNULL_BEGIN

/// What a log table shows from the document's log history.
typedef NS_ENUM(NSUInteger, DELogTableKind) {
  /// What JavaScript patches print and the errors any patch reports: time, patch, message, and the line it came from.
  DELogTableKindConsole,
  /// The values Log patches record: time, patch, loop index, value.
  DELogTableKindValues,
  /// Presses and releases in the Viewer: time, layer, event, position, and the patches that respond.
  DELogTableKindInteractions,
};

/**
 A table of what the running prototype logged, read from the document's log history, the same entries MCP logs returns.
 Columns sort, a checklist above the second column shows or hides each patch or layer, and the filter searches the rows.
 */
@interface DELogTableController : NSViewController <DEBottomHUDSurface>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

- (instancetype)initWithKind:(DELogTableKind)kind NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak, nullable) DEModelController *modelController;
@property (nonatomic, weak, nullable) id<DELogTableControllerDelegate> delegate;

/// Shows what the log history recorded since the last call.
- (void)reload;

@end

@protocol DELogTableControllerDelegate <NSObject>
- (void)logTableController:(DELogTableController *)controller didTapPatchAtPath:(DEPatchIndexPathModel *)patchPath;
@end

NS_ASSUME_NONNULL_END
