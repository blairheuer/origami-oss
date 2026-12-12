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

#import <Model/DEIdentifier.h>

@class DDocumentColors;
@class DEComposition;
@class DEEditorFocus;
@class DEValue;

@interface DECoalescedUndoInfo : NSObject

/**
 * Registers that a port/component are being coalesced.
 *
 * @param portID The port being modified.
 * @param component The component being modified. NSNotFound if entire port.
 */
- (void)registerPortID:(DEIdentifier)portID component:(NSUInteger)component;

/**
 * Checks if a port/component is being coalesced.
 *
 * @param portID The port being modified.
 * @param component The component being modified. NSNotFound if entire port.
 * @return Whether the port/component is being coalesced.
 */
- (BOOL)hasRegisteredPortID:(DEIdentifier)portID component:(NSUInteger)component;

@property (nonnull, nonatomic, readonly) NSMutableDictionary<NSNumber *, DEValue *> *portValuesToAdd;
@property (nonnull, nonatomic, readonly) NSMutableSet<NSNumber *> *portValuesToRemove;

@property (nullable, nonatomic, copy) DEComposition *composition;
@property (nullable, nonatomic, copy) DEEditorFocus *focus;
@property (nonatomic, assign) DEIdentifier selectedRenderer;

/// Document colors state for undo/redo of gradient operations.
@property (nullable, nonatomic, strong) DDocumentColors *documentColors;

@end
