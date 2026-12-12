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

#import <map>
#import <utility>

#import <Cocoa/Cocoa.h>
#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

@class DEPortValuesManager;

@protocol DEInspectorRow;
@protocol DEInspectorViewDataSource;

namespace diamond::inspector {
using IdentifierRowPair = std::pair<DEIdentifier, NSView<DEInspectorRow> *>;
using IdentifierRowMap = std::map<DEIdentifier, NSView<DEInspectorRow> *>;
} // namespace diamond::inspector

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorView : DEView

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithPortValuesManager:(DEPortValuesManager *)portValuesManager NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEInspectorViewDataSource> dataSource;

@property (nonatomic, readonly) NSScrollView *inspectorScrollView;

@property (nonatomic) BOOL titlebarExpanded;

- (void)setNeedsReload;

- (void)setNeedsReconfiguration;

- (const diamond::inspector::IdentifierRowMap &)rowsInSection:(NSUInteger)sectionIndex;

- (void)scrollRowToVisible:(const diamond::inspector::IdentifierRowPair &)pair;

// point should be in the coordinate system of the receiver
- (const diamond::inspector::IdentifierRowPair)rowAtPoint:(const CGPoint &)point;

- (const std::pair<DEIdentifier, NSUInteger>)updateDraggingConnectionWithPoint:(const CGPoint &)pointInWindow;

@end

@protocol DEInspectorViewDataSource <NSObject>

- (void)inspectorWillReloadData:(DEInspectorView *)inspector;

- (NSUInteger)numberOfSectionsInInspector:(DEInspectorView *)inspector;

- (NSUInteger)inspector:(DEInspectorView *)inspector numberOfRowsInSection:(NSUInteger)sectionIndex;

- (const diamond::inspector::IdentifierRowPair)inspector:(DEInspectorView *)inspector
                                          rowAtIndexPath:(NSIndexPath *)indexPath;

// if -customViewForInspector is not implemented (or it returns nil) then this will be called
- (NSString *)titleForInspector:(DEInspectorView *)inspector;

- (NSString *)inspector:(DEInspectorView *)inspector titleForSectionAtIndex:(NSUInteger)sectionIndex;

- (BOOL)inspector:(DEInspectorView *)inspector isExpandedForSectionAtIndex:(NSUInteger)sectionIndex;

- (void)inspectorDidReloadData:(DEInspectorView *)inspector;

- (void)inspectorWillReconfigure:(DEInspectorView *)inspector;

- (void)inspector:(DEInspectorView *)inspector reconfigureRowWithIdentifier:(DEIdentifier)identifier;

- (void)inspectorDidReconfigure:(DEInspectorView *)inspector;

// This allows for custom headers in the inspector
- (NSView<DESizable> *)customViewForInspector:(DEInspectorView *)inspector;

@end

NS_ASSUME_NONNULL_END
