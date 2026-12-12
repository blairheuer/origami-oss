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

#import <optional>

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@class DEDocument;
@class DEPixelcloudProject;

NS_ASSUME_NONNULL_BEGIN

// Class to persist per-document editor state to the local disk, so that we can restore
// editor state between loads without this information being encoded in the document.
D_FINAL_CLASS
@interface DEDocumentEditorState : NSObject

D_INIT_AND_NEW_UNAVAILABLE

#pragma mark - Lifecycle

// Create an instance that will load from/save to extended attributes on the document.
+ (instancetype)newWithDocument:(DEDocument *)document;

#pragma mark - State

// Whether the values were read from disk and should be used or whether they are defaults.
@property (nonatomic, readonly, assign) BOOL wasRestored;

// The ratio between the canvas and patch graph split view, when graph is showing
// a value of 0 indicates that canvas is collapsed. A value of 1 is illegal and should
// be represented by wasGraphShowing having a value of False. Next time the graph
// is shown, this ratio will be used.
// std::nullopt just means this property wasn't restored, probably because it didn't exist or it wasn't set.
@property (nonatomic, readwrite, assign) std::optional<CGFloat> canvasGraphRatio;

// If false, we were in full screen canvas. If true, restore back to canvasGraphRatio
@property (nonatomic, readwrite, assign) BOOL wasGraphShowing;

// The identifiers of expanded sections in the left section view controller.
@property (nonatomic, readwrite, copy) NSArray<NSString *> *expandedSectionIdentifiers;

// PX Specific Upload Properties
@property (nonatomic, readwrite, copy) NSArray<NSNumber *> *selectedArtboardsForPXUpload;
@property (nullable, nonatomic, readwrite, copy) NSString *uploadTitle;
@property (nullable, nonatomic, readwrite, copy) NSString *uploadDescription;
@property (nullable, nonatomic, readwrite, copy) NSArray<DEPixelcloudProject *> *uploadProjects;
@property (nullable, nonatomic, readwrite, copy) NSString *pixelcloudVersionNotes;
// NOTE: This property is not stored, but read from the document.
@property (nullable, nonatomic, readonly, copy) NSString *pixelcloudDefaultTitle;

// Determines whether to show the viewer window.
@property (nonatomic, readwrite, assign) BOOL viewerWindowShown;

#pragma mark - Load/Save

// Loads the editor state from extended attributes on the document.
- (void)restore;

// Saves the editor state to extended attributes on the document.
- (void)persist;

@end

NS_ASSUME_NONNULL_END
