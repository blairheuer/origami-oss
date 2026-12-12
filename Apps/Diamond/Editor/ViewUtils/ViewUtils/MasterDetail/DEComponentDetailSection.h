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

@class DEComponentDetailAction;

// Defined here so the DEComponentDetailViewController can know the one row
// that is not a port, and not a section.
static const NSUInteger kComponentDetailSectionRowItemIdentifier = NSUIntegerMax;

NS_ASSUME_NONNULL_BEGIN

/**
 Model to represent a section in the component view controller
 */
@interface DEComponentDetailSection : NSObject

/**
 A unique identifier for deleting in this section - this will be used to identify the section during deletion

 @return An identifier value. This must be overridden - the default implementation will assert
 */
@property (nonatomic, readonly) NSString *deleteActionIdentifier;

/**
 Title to display for the default items in this section.

 @return A name. This must be overridden - the default implementation will assert
 */

- (NSString *)defaultItemName;

/**
 A unique identifier for this section - this will be used to identify the section during partial reloads

 @return An identifier value. This must be overridden - the default implementation will assert
*/
- (NSString *)sectionIdentifier;

/**
 The title to display for this section

 @return The string value to display as the title of this section
 */
- (NSString *)sectionTitle;

/**
 Override this to return an action that will show up on the right hand side of row when hovering.
 The default implementation just returns nil

 @return An action for this section
 */
- (nullable DEComponentDetailAction *)actionForSection;

/**
 Return how many rows are in this section. Default is 0

 @return The number of rows this section will display. The methods below will be called for each row
 */
- (NSUInteger)numberOfRowsInSection;

/**
 Return the title to display for a given row in a section.

 @param index The index of the item
 @return The title to display for the item
 */
- (nonnull NSString *)titleForRowAtIndex:(NSUInteger)index;

/**
 Returns the object associated with this row. This can be nil!
 If this is not nil and the row has actions then the action itself will be passed this object so you
 can work out the correct thing to do when the action is invoked

 @param index The index of the item
 @return An object to associate with this item index, or nil if no object needs to be associated
 */
- (nullable id)representedObjectForRowAtIndex:(NSUInteger)index;

/**
 Returns a unique identifier for the given index. Most model objects have their own identifiers
 so by reusing them we can track delta updates

 @param index The index of the item
 @return An identifier to represent this object
 */
- (NSUInteger)identifierForRowAtIndex:(NSUInteger)index;

/**
 Returns an action for the given row. This action will be displayed on the right hand side of the row when hovering.
 The default implementation returns nil.

 @param index The index of the item
 @return An array of actions to display for this row when hovering over it
 */
- (nullable DEComponentDetailAction *)actionForRowAtIndex:(NSUInteger)index;

/**
 Returns an alt action for the given row. This action can be tied to right clicking, to be managed by the outline view delegate.
 The default implementation returns nil.

 @param index The index of the item
 @return An array of actions to display for this row when hovering over it
 */
- (nullable DEComponentDetailAction *)altActionForRowAtIndex:(NSUInteger)index;

@end

NS_ASSUME_NONNULL_END
