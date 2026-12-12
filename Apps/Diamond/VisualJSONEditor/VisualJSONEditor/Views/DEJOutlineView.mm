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

#import "DEJOutlineView.h"

#import <Utils/DESafeAccess.h>

#import "DEJNode.h"
#import "DEJOutlineViewController.h"

#define DEJOUTLINEVIEW_DISABLE_ANIMATIONS(action)                                                                      \
  [NSAnimationContext beginGrouping];                                                                                  \
  [[NSAnimationContext currentContext] setDuration:0.0];                                                               \
  action;                                                                                                              \
  [NSAnimationContext endGrouping];

@implementation DEJOutlineView

- (BOOL)isFlipped
{
  return YES;
}

- (void)expandItem:(id)item expandChildren:(BOOL)expandChildren
{
  // If the item was fast-collapsed, use fast expand to restore its children
  DEJOutlineViewController *vc = [self outlineViewController];
  DEJNode *node = DESafeCastToClass(item, DEJNode);
  if (node != nil && vc != nil && [vc.manuallyCollapsedNodes containsObject:node]) {
    [vc fastExpandItem:node];
    return;
  }

  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super expandItem:item expandChildren:expandChildren]);
}

- (void)expandItem:(id)item
{
  // If the item was fast-collapsed, use fast expand to restore its children
  DEJOutlineViewController *vc = [self outlineViewController];
  DEJNode *node = DESafeCastToClass(item, DEJNode);
  if (node != nil && vc != nil && [vc.manuallyCollapsedNodes containsObject:node]) {
    [vc fastExpandItem:node];
    return;
  }

  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super expandItem:item]);
}

- (void)collapseItem:(id)item collapseChildren:(BOOL)collapseChildren
{
  DEJOutlineViewController *vc = [self outlineViewController];
  if (vc != nil) {
    DEJNode *node = DESafeCastToClass(item, DEJNode);
    // Check if item is already "fast collapsed" - if so, NSOutlineView's internal state is out of sync.
    // The user clicked thinking the item was collapsed (visually it is), so they want to EXPAND.
    if (node != nil && [vc.manuallyCollapsedNodes containsObject:node]) {
      [vc fastExpandItem:node];
      return;
    }

    // Normal fast collapse
    [vc fastCollapseItem:item];
    return;
  }

  // Fallback to standard collapse (should not happen in normal usage)
  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super collapseItem:item collapseChildren:NO]);
}

- (void)collapseItem:(id)item
{
  DEJOutlineViewController *vc = [self outlineViewController];
  if (vc != nil) {
    DEJNode *node = DESafeCastToClass(item, DEJNode);
    // Check if item is already "fast collapsed" - if so, user wants to EXPAND
    if (node != nil && [vc.manuallyCollapsedNodes containsObject:node]) {
      [vc fastExpandItem:node];
      return;
    }

    // Normal fast collapse
    [vc fastCollapseItem:item];
    return;
  }

  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super collapseItem:item]);
}

#pragma mark - Standard (Non-Fast) Methods for Bulk Operations

- (void)standardExpandItem:(id)item expandChildren:(BOOL)expandChildren
{
  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super expandItem:item expandChildren:expandChildren]);
}

- (void)standardCollapseItem:(id)item collapseChildren:(BOOL)collapseChildren
{
  DEJOUTLINEVIEW_DISABLE_ANIMATIONS([super collapseItem:item collapseChildren:collapseChildren]);
}

#pragma mark - Clipboard Actions

// NSOutlineView/NSTableView intercept copy:/cut:/paste: and don't forward them up the responder chain.
// We override these to forward to our delegate (the view controller) which handles the clipboard operations.

- (DEJOutlineViewController *)outlineViewController
{
  // The delegate is our DEJOutlineViewController
  if ([self.delegate isKindOfClass:[DEJOutlineViewController class]]) {
    return (DEJOutlineViewController *)self.delegate;
  }
  return nil;
}

- (IBAction)copy:(id)sender
{
  [[self outlineViewController] copy:sender];
}

- (IBAction)cut:(id)sender
{
  [[self outlineViewController] cut:sender];
}

- (IBAction)paste:(id)sender
{
  [[self outlineViewController] paste:sender];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  SEL action = menuItem.action;

  // Forward clipboard validation to our view controller
  if (action == @selector(copy:) || action == @selector(cut:) || action == @selector(paste:)) {
    DEJOutlineViewController *vc = [self outlineViewController];
    if (vc != nil) {
      return [vc validateMenuItem:menuItem];
    }
  }

  return [super validateMenuItem:menuItem];
}

@end
