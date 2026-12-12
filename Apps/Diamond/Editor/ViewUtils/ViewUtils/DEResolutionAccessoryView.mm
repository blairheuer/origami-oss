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

#import "DEResolutionAccessoryView.h"

#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEFormDropdownField.h>

NS_ASSUME_NONNULL_BEGIN

// A placeholder scale in the drop down that we dynamically replace with the device scale.
#define kDeviceScalePlaceholder @0

@implementation DEResolutionAccessoryView

+ (NSArray<NSNumber *> *)_exportingScalesArray
{
  static NSArray<NSNumber *> *arr = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    arr = @[
      kDeviceScalePlaceholder,
      @0.5,
      @1,
      @1.5,
      @2,
      @3,
      @4,
      @5,
    ];
  });
  return arr;
}

+ (NSArray<NSString *> *)_exportingScalesTitleArray
{
  static NSArray<NSString *> *arr = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    arr = [[self.class _exportingScalesArray] map:^id(NSNumber *object) {
      if ([object isEqualToNumber:kDeviceScalePlaceholder]) {
        return NSLocalizedString(@"Device Scale",
                                 @"Title for menu item for exporting at the scale of the current device.");
      } else {
        return [NSString stringWithFormat:@"@%@x", object];
      }
    }];
  });
  return arr;
}

- (instancetype)initWithChangeBlock:(void (^)(CGFloat resolution, NSUInteger index))onChange
                  deviceScreenScale:(CGFloat)deviceScreenScale
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  /*

   Creates an accessory view with a label and a popup button
   +---+----+------------------+----+
   |   | 16 |                  | 12 |
   |   |    |  +------------+--++---+
   +---+----+-+|            |   |   |
   |Resolution||  @1x       |   |   |
   +---+----+-+|            |   |   |
   |   | 16 |  +------------+--++---+
   |   |    |                  | 12 |
   +---+----+------------------+----+

   */

  static const CGFloat kDropDownVerticalPadding = 12.;
  static const CGFloat kLabelVerticalPadding = 16.;
  static const CGFloat kControlHorizontalSpacing = 2.;

  DEFormDropdownField *resolutionDropdown = [[DEFormDropdownField alloc]
    initWithOptions:[self.class _exportingScalesTitleArray]
      selectedIndex:0 // Device scale
           onChange:^(NSString *_Nonnull title, NSUInteger index) {
             NSNumber *scaleNumber = [self.class _exportingScalesArray][index];

             // If this is the placeholder for the curretn device scale, use that.
             const CGFloat scale =
               [scaleNumber isEqualToNumber:kDeviceScalePlaceholder] ? deviceScreenScale : [scaleNumber doubleValue];

             onChange(scale, index);
           }];

  [resolutionDropdown sizeToFit];

  NSTextField *titleField =
    [NSTextField labelWithString:NSLocalizedString(@"Resolution:", @"Title for the scale of the exported image.")];
  titleField.drawsBackground = NO;
  titleField.font = [NSFont systemFontOfSize:13. weight:NSFontWeightRegular];
  titleField.textColor = [NSColor secondaryLabelColor];
  [titleField sizeToFit];
  titleField.frame = CGRectOffset(titleField.frame, 0, kLabelVerticalPadding);

  resolutionDropdown.frame = CGRectOffset(
    resolutionDropdown.frame, titleField.frame.size.width + kControlHorizontalSpacing, kDropDownVerticalPadding);

  self.frame = NSMakeRect(0,
                          0,
                          resolutionDropdown.frame.size.width + titleField.frame.size.width + kControlHorizontalSpacing,
                          resolutionDropdown.frame.size.height + (kDropDownVerticalPadding * 2.));

  [self addSubview:titleField];
  [self addSubview:resolutionDropdown];

  return self;
}

@end

NS_ASSUME_NONNULL_END
