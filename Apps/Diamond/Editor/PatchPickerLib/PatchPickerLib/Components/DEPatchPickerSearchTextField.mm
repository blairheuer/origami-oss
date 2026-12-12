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

#import "DEPatchPickerSearchTextField.h"

#import <DYDesktop/DYTextField.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>

static NSString *const patchesPlaceholder =
  NSLocalizedString(@"Search patches\u2026", @"Placeholder text for patch picker search field.");
static NSString *const layersPlaceholder =
  NSLocalizedString(@"Search layers\u2026", @"Placeholder text for layer picker search field.");
static CGFloat const kSearchFieldHeight = 19.0;

@implementation DEPatchPickerSearchTextField

+ (instancetype)textField
{
  DEPatchPickerSearchTextField *instance = [DEPatchPickerSearchTextField textFieldWithString:@""];
  if (!instance) {
    return nil;
  }

  instance.placeholderString = @"";
  instance.focusRingType = NSFocusRingTypeNone;
  instance.font = [NSFont fbePatchPickerPopoverSearchFieldFont];
  instance.backgroundColor = [NSColor deWashLightest];
  instance.textColor = [NSColor deUIBlack85];
  instance.lineBreakMode = NSLineBreakByClipping;
  instance.enabled = YES;
  instance.editable = YES;
  instance.bordered = NO;
  instance.bezeled = NO;

  return instance;
}

- (BOOL)becomeFirstResponder
{
  if ([super becomeFirstResponder]) {
    if (NSTextView *textField = DESafeCastToClass(self.currentEditor, NSTextView)) {
      textField.insertionPointColor = [NSColor fbePatchPickerPopoverSearchInsertionColor];
    }

    NSRange selectionRange = self.currentEditor.selectedRange;
    self.currentEditor.selectedRange = NSMakeRange(selectionRange.length, 0);
    return YES;
  }
  return NO;
}

- (void)setPlaceholderForTab:(DEPatchPickerType)tab
{
  NSString *placeholder;
  switch (tab) {
    case DEPatchPickerTypePatch:
      placeholder = patchesPlaceholder;
      break;
    case DEPatchPickerTypeLayer:
      placeholder = layersPlaceholder;
      break;
    default:
      placeholder = @"";
      break;
  }
  self.placeholderAttributedString =
    [[NSAttributedString alloc] initWithString:placeholder
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deUIBlack30],
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverSearchFieldFont],
                                    }];
}

- (CGSize)autoSize:(CGSize)availableSize
{
  // Allow the search field to grow to fill available width while maintaining fixed height
  return CGSizeMake(availableSize.width, kSearchFieldHeight);
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
