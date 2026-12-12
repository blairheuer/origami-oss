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

#import "DVPlayerMenu.h"

#import <initializer_list>

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DVPlayerMenu

+ (UIAlertController *)menuWithDelegate:(id<DVPlayerMenuDelegate>)delegate
                            isMirroring:(BOOL)isMirroring
                               canScale:(BOOL)canScale
                               canShare:(BOOL)canShare
{
  NSString *title = nil;
  NSString *message = NSLocalizedString(@"You can change the way to open this menu or turn it off in Settings.", nil);
  if (isMirroring) {
    title = NSLocalizedString(@"Mirroring from Origami Studio", nil);
    message = NSLocalizedString(@"Disconnect device to exit.", nil);
  }
  UIAlertController *const menu = [UIAlertController alertControllerWithTitle:title
                                                                      message:message
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
  menu.view.accessibilityIdentifier = @"PrototypeOptionsMenu";
  auto __weak weakDelegate = delegate;
  if (!isMirroring) {
    [menu addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"Restart Prototype", nil)
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
                                             [weakDelegate playerMenuDidChooseRestart];
                                           }]];
  }
  if (canScale) {
    [menu addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"Change Scale", nil)
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
                                             [weakDelegate playerMenuDidChooseChangeScale];
                                           }]];
  }
  if (!isMirroring && canShare) {
    [menu addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"Share Prototype", nil)
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
                                             [weakDelegate playerMenuDidChooseShare];
                                           }]];
  }
  if (!isMirroring) {
    [menu addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"Exit Prototype", nil)
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
                                             [weakDelegate playerMenuDidChooseExit];
                                           }]];
  }
  [menu addAction:[UIAlertAction actionWithTitle:menu.actions.count ? NSLocalizedString(@"Cancel", nil)
                                                                    : NSLocalizedString(@"OK", nil)
                                           style:UIAlertActionStyleCancel
                                         handler:nil]];
  return menu;
}

+ (UIAlertController *)scaleMenuWithCurrentStyle:(DVRendererDisplayStyle)currentStyle
                                         handler:(void (^)(DVRendererDisplayStyle style))handler
{
  NSString *const message = [NSString
    stringWithFormat:NSLocalizedString(@"Change Scale from %1$@ to...", nil), [self titleForDisplayStyle:currentStyle]];
  UIAlertController *const menu = [UIAlertController alertControllerWithTitle:nil
                                                                      message:message
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
  for (const DVRendererDisplayStyle style :
       {DVRendererDisplayStyleDeviceNative, DVRendererDisplayStyleAspectFit, DVRendererDisplayStyleActualSize}) {
    if (style == currentStyle) {
      continue;
    }
    [menu addAction:[UIAlertAction actionWithTitle:[self titleForDisplayStyle:style]
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
                                             handler(style);
                                           }]];
  }
  [menu addAction:[UIAlertAction actionWithTitle:NSLocalizedString(@"Cancel", nil)
                                           style:UIAlertActionStyleCancel
                                         handler:nil]];
  return menu;
}

+ (NSString *)titleForDisplayStyle:(DVRendererDisplayStyle)style
{
  switch (style) {
    case DVRendererDisplayStyleDeviceNative:
      return NSLocalizedString(@"Native", nil);
    case DVRendererDisplayStyleActualSize:
      return NSLocalizedString(@"Actual Size", nil);
    case DVRendererDisplayStyleAspectFit:
      return NSLocalizedString(@"Fit Screen", nil);
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DVRendererDisplayStyle, style);
  }
}

@end

NS_ASSUME_NONNULL_END
