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

#import "DEComponentNameDialogView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

@interface DEComponentNameDialogView () <NSTextFieldDelegate>
@end

@implementation DEComponentNameDialogView {
  __weak id<DEComponentNameDialogViewDelegate> _delegate;
  DYLabel *_titleLabel;
  DYLabel *_descriptionLabel;
  DYLabel *_errorText;
  DYTextField *_nameField;
  DYPushButton *_confirmButton;
}

- (instancetype)initWithDelegate:(id<DEComponentNameDialogViewDelegate>)delegate
{
  // Init with the preferred minsize frame instead
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _delegate = delegate;

  // background of the popover
  self.rootView.backgroundColor = [NSColor deWashLightest];
  self.root.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  self.root.paddings = [DYEdgeInsets Same:20.];
  self.root.direction = DYContainerDirectionVertical;

  _titleLabel =
    [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                initWithString:@""
                                                    attributes:@{
                                                      NSFontAttributeName : [NSFont fbeComponentCreationTitleFont],
                                                    }]];
  DYNode *_titleLabelNode = [DYNode newWithView:_titleLabel];
  _titleLabelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [self.root addChild:_titleLabelNode];

  _descriptionLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:@""
                                   attributes:@{
                                     NSFontAttributeName : [NSFont fbeComponentCreationDefaultTextFont],
                                   }]];
  DYContainer *_descriptionLabelNode = [DYContainer newWithView:_descriptionLabel];
  _descriptionLabelNode.size = [DYSize W:[DYDimension Fixed:435] H:DYDimension.Auto];
  _descriptionLabelNode.paddings = [DYEdgeInsets Top:16];
  [self.root addChild:_descriptionLabelNode];

  DYLabel *const inputText = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Name:", @"Label for Name")
                                   attributes:@{
                                     NSFontAttributeName : [NSFont fbeComponentCreationDefaultTextFont],
                                   }]];
  DYContainer *_inputTextLabel = [DYContainer newWithView:inputText];
  _inputTextLabel.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  _inputTextLabel.paddings = [DYEdgeInsets Top:8.];
  [self.root addChild:_inputTextLabel];

  _nameField = [DYTextField new];
  _nameField.font = [NSFont fbeComponentCreationDefaultTextFont];
  _nameField.maximumNumberOfLines = 1;
  _nameField.lineBreakMode = NSLineBreakByTruncatingTail;
  _nameField.delegate = self;
  DYNode *nameFieldNode = [DYNode newWithView:_nameField];
  nameFieldNode.size = [DYSize W:[DYDimension Fixed:435] H:[DYDimension Fixed:20]];
  [self.root addChild:nameFieldNode];

  _errorText = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  DYContainer *errorTextNode = [DYContainer newWithView:_errorText];
  errorTextNode.size = [DYSize W:[DYDimension Fixed:435] H:[DYDimension Fixed:20]];
  errorTextNode.paddings = [DYEdgeInsets Top:8.];
  [self.root addChild:errorTextNode];

  DYView *const buttonsGroup = [DYView new];
  DYContainer *buttonsContainer = [DYContainer newWithView:buttonsGroup];
  buttonsContainer.direction = DYContainerDirectionHorizontal;
  buttonsContainer.horizontalSpacing = DYSpacing.Between;
  buttonsContainer.size = [DYSize W:[DYDimension Fixed:435] H:DYDimension.Auto];
  buttonsContainer.paddings = [DYEdgeInsets Top:8.];
  [self.root addChild:buttonsContainer];

  // help button and learn more label
  DYView *const buttonsGroupLeft = [DYView new];
  DYContainer *buttonsLeft = [DYContainer newWithView:buttonsGroupLeft];
  buttonsLeft.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  buttonsLeft.direction = DYContainerDirectionHorizontal;
  buttonsLeft.alignment = DYAlignmentLeft;
  [buttonsContainer addChild:buttonsLeft];

  auto helpButton = [DYPushButton new];
  [helpButton setTitle:NSLocalizedString(@"", @"")];
  helpButton.bezelStyle = NSBezelStyleHelpButton;
  helpButton.target = _delegate;
  helpButton.action = @selector(clickedHelpButton);
  DYContainer *_helpButton = [DYContainer newWithView:helpButton];
  _helpButton.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [buttonsLeft addChild:_helpButton];

  DYLabel *learnMore = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Learn More", @"Label to get help.")
                                   attributes:@{
                                     NSFontAttributeName : [NSFont fbeComponentCreationDefaultTextFont],
                                   }]];
  DYContainer *learnMoreNode = [DYContainer newWithView:learnMore];
  learnMoreNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [buttonsLeft addChild:learnMoreNode];

  // cancel and unlink button
  DYView *const buttonsGroupRight = [DYView new];
  DYContainer *buttonsRight = [DYContainer newWithView:buttonsGroupRight];
  buttonsRight.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  buttonsRight.direction = DYContainerDirectionHorizontal;
  buttonsRight.alignment = DYAlignmentRight;
  [buttonsContainer addChild:buttonsRight];

  DYPushButton *cancelButton = [DYPushButton new];
  [cancelButton setTitle:NSLocalizedString(@"Cancel", @"Cancel button title.")];
  [cancelButton setBezelStyle:NSBezelStyleRounded];
  [cancelButton setFont:[NSFont fbeComponentCreationDefaultTextFont]];
  cancelButton.target = _delegate;
  cancelButton.action = @selector(cancelledCreation);
  DYNode *_cancelButton = [DYNode newWithView:cancelButton];
  _cancelButton.size = [DYSize W:[DYDimension Fixed:72] H:[DYDimension Fixed:30]];
  [buttonsRight addChild:_cancelButton];

  _confirmButton = [DYPushButton new];
  [_confirmButton setTitle:NSLocalizedString(@"Create", @"Create button title.")];
  [_confirmButton setBezelStyle:NSBezelStyleRounded];
  _confirmButton.target = self;
  _confirmButton.action = @selector(addedAction:);
  [_confirmButton setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameAqua]];
  _confirmButton.keyEquivalent = @"\r";
  DYNode *_confirmButtonNode = [DYNode newWithView:_confirmButton];
  _confirmButtonNode.size = [DYSize W:[DYDimension Fixed:72] H:[DYDimension Fixed:30]];
  [buttonsRight addChild:_confirmButtonNode];

  return self;
}

- (void)setButtonTitle:(NSString *)string
{
  _confirmButton.title = string;
}

- (void)refreshConfirmButton
{
  NSString *currentText = _nameField.stringValue;
  BOOL isEmpty =
    [currentText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length == 0;
  BOOL isValid = [_delegate isNameValid:currentText];

  if (!isValid || isEmpty) {
    if (!isValid) {
      NSString *text;
      text =
        [NSString stringWithFormat:@"The name \"%@\" is already in use. Please choose a different name.", currentText];
      [_errorText setAttributedString:[[NSAttributedString alloc]
                                        initWithString:text
                                            attributes:@{
                                              NSFontAttributeName : [NSFont fbeComponentCreationErrorTextFont],
                                              NSForegroundColorAttributeName : [NSColor deCoreRed],
                                            }]];
    }
    _confirmButton.enabled = NO;
  } else {
    [_errorText setAttributedString:[[NSAttributedString alloc] initWithString:@"" attributes:@{}]];
    _confirmButton.enabled = YES;
  }
}

- (void)controlTextDidChange:(NSNotification *)obj
{
  [self refreshConfirmButton];
}

- (void)cancelOperation:(id)sender
{
  [_delegate cancelledCreation];
}

- (void)addedAction:(id)sender
{
  [_delegate addedComponent:_nameField.stringValue];
}

- (void)setNameTextField:(NSString *)string
{
  [_nameField
    setAttributedStringValue:[[NSAttributedString alloc]
                               initWithString:string
                                   attributes:@{NSFontAttributeName : [NSFont fbeComponentCreationDefaultTextFont]}]];
}

- (void)setTitleField:(NSString *)string
{
  [_titleLabel setAttributedString:[[NSAttributedString alloc]
                                     initWithString:string
                                         attributes:@{NSFontAttributeName : [NSFont fbeComponentCreationTitleFont]}]];
}

- (void)setDescriptionField:(NSString *)string
{
  [_descriptionLabel
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:string
                              attributes:@{NSFontAttributeName : [NSFont fbeComponentCreationDefaultTextFont]}]];
}

#pragma mark -  DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return availableSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
