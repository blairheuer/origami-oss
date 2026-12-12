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

#pragma once

#import <TargetConditionals.h>

#if TARGET_OS_IPHONE

// iOS Specific
#import <UIKit/UIKit.h>
#define DRResponder UIResponder
#define DRColor UIColor
#define DRZeroRect CGRectZero
#define DRView UIView
#define DRFont UIFont
#define DImage UIImage
#define DEEdgeInsets UIEdgeInsets
#define DEEdgeInsetsZero UIEdgeInsetsZero
#define DEEdgeInsetsInsetRect UIEdgeInsetsInsetRect
#define DERect CGRect
#else

// macOS Specific
#import <Cocoa/Cocoa.h>
#define DRResponder NSResponder
#define DRColor NSColor
#define DRZeroRect NSZeroRect
#define DRView NSView
#define DRFont NSFont
#define DImage NSImage
#define DEEdgeInsets NSEdgeInsets
#define DEEdgeInsetsZero NSEdgeInsetsZero
#define DERect NSRect

// I suppose this doesn't exist on Mac because of the flipped coordinates
static inline NSRect DEEdgeInsetsInsetRect(NSRect r, DEEdgeInsets insets)
{
  r.origin.x += insets.left;
  r.origin.y += insets.top;
  r.size.width -= insets.left + insets.right;
  r.size.height -= insets.top + insets.bottom;
  return r;
}

#endif // TARGET_OS_IPHONE
