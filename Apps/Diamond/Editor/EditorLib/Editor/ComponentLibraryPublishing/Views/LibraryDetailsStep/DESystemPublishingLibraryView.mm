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

#import "DESystemPublishingLibraryView.h"

#import <optional>

#import <Common/DPlatformFileTypes.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEExternalMediaCoordinator.h>
#import <EditorLib/DESystemPublishingImagePickerFormRowView.h>
#import <EditorLib/DESystemPublishingTextFieldFormRowView.h>
#import <EditorLib/DESystemPublishingTextViewFormRowView.h>
#import <EditorLib/DESystemPublishingWizardConstants.h>
#import <EditorLib/DYSystemPublishingFormRowView.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Inspector/DECheckerboardLayer.h>
#import <Inspector/DEInspectorTextField.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DEInspectorMediaUtils.h>
#import <ViewUtils/DEScrollView.h>
#import <ViewUtils/DESystemPublishingFormTextView.h>
#import <ViewUtils/NSTextView+DEAdditions.h>

static const CGFloat kDEIconSize = 32.;
static const CGFloat kDYVersionWarningFieldTopMargin = 12;

@interface DESystemPublishingLibraryView () <DEImageViewDelegate, DESystemPublishingTextViewFormRowViewDelegate>
@end

@implementation DESystemPublishingLibraryView {
  __weak id<DEExternalMediaCoordinator> _mediaCoordinator;
  __weak id<DESystemPublishingLibraryViewDelegate> _delegate;

  DYScrollContainer *_scrollContainer;
  DEScrollView *_scrollView;

  DESystemInfoDetailsModel *_detailsModel;

  DESystemPublishingTextFieldFormRowView *_libraryNameRowView;
  DESystemPublishingTextFieldFormRowView *_authorNameRowView;
  DESystemPublishingTextViewFormRowView *_descriptionRowView;
  DESystemPublishingTextFieldFormRowView *_versionRowView;
  DESystemPublishingTextViewFormRowView *_releaseNotesRowView;
  DESystemPublishingImagePickerFormRowView *_iconRowView;
  DESystemPublishingImagePickerFormRowView *_thumbnailRowView;
  DYLabel *_versionWarningLabel;
  DYNode *_versionWarningLabelNode;
  BOOL _enableUploadToComponentStore;
}

- (instancetype)initWithModel:(DESystemInfoDetailsModel *)detailsModel
           andMediaCoordinator:(id<DEExternalMediaCoordinator>)mediaCoordinator
                   andDelegate:(id<DESystemPublishingLibraryViewDelegate>)delegate
  enableUploadToComponentStore:(BOOL)enableUploadToComponentStore
{
  self = [super initWithFrame:NSZeroRect];
  if (self == nil) {
    return nil;
  }

  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentTopLeft;

  _detailsModel = detailsModel;
  _mediaCoordinator = mediaCoordinator;
  _delegate = delegate;
  _enableUploadToComponentStore = enableUploadToComponentStore;

  self.backgroundColor = [NSColor deWashLightest];

  // Scrollview for scrolling vertically when needed.
  _scrollView = [[DEScrollView alloc] initWithFrame:CGRectZero];
  _scrollView.scrollEnabled = NO;
  _scrollView.hasVerticalScroller = YES;
  _scrollView.hasHorizontalScroller = NO;
  _scrollView.drawsBackground = NO;
  _scrollView.wantsLayer = YES;
  _scrollView.usesPredominantAxisScrolling = NO;
  _scrollView.allowsMagnification = NO;

  // Set up scroll view content container
  DYView *const scrollViewContentView = [DYView new];
  DYContainer *const scrollViewContentContainer = [DYContainer newWithView:scrollViewContentView];
  scrollViewContentContainer.direction = DYContainerDirectionVertical;
  scrollViewContentContainer.verticalSpacing = [DYSpacing Fixed:kDESystemPublishingWizardPadding];
  scrollViewContentContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  scrollViewContentContainer.paddings = [DYEdgeInsets Same:kDESystemPublishingWizardPadding];
  // Setup scroll view container node
  _scrollContainer = [DYScrollContainer newWithCustomScrollView:_scrollView withContent:scrollViewContentContainer];

  _scrollContainer.direction = DYContainerDirectionVertical;
  _scrollContainer.size = [DYSize Same:DYDimension.Grow];

  [self.root addChild:_scrollContainer];

  auto __weak weakSelf = self;

#pragma mark - Library Name field

  _libraryNameRowView = [[DESystemPublishingTextFieldFormRowView alloc]
    initTextFieldWithLabel:NSLocalizedString(@"Name", @"Label for Name field")
               currentText:detailsModel.name
               placeholder:NSLocalizedString(@"(Required) Name the library",
                                             @"Placeholder for System publishing Library name field")
           onDidEndEditing:nil
           onTextDidChange:^(NSString *newName) {
             if (auto strongSelf = weakSelf) {
               [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf didChangeSystemName:newName];
             }
           }];
  [scrollViewContentContainer addChild:[DYNode newWithView:_libraryNameRowView]];

#pragma mark - Library Author field

  _authorNameRowView = [[DESystemPublishingTextFieldFormRowView alloc]
    initTextFieldWithLabel:NSLocalizedString(@"Author", @"Label for Author field")
               currentText:detailsModel.author
               placeholder:NSLocalizedString(@"(Required) Write the author’s name",
                                             @"Placeholder for System publishing Library author field")
           onDidEndEditing:nil
           onTextDidChange:^(NSString *newAuthor) {
             if (auto strongSelf = weakSelf) {
               [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf
                                               didChangeSystemAuthorName:newAuthor];
             }
           }];
  [scrollViewContentContainer addChild:[DYNode newWithView:_authorNameRowView]];

#pragma mark - Library Description field

  std::optional<CGFloat> textViewMinHeight = enableUploadToComponentStore
    ? std::nullopt
    : std::optional<CGFloat>(kDYSystemPublishingFormRowTextViewViewHeightExternal);
  _descriptionRowView = [[DESystemPublishingTextViewFormRowView alloc]
    initTextViewWithDelegate:self
                       label:NSLocalizedString(@"Description", @"Label for Description field")
                 currentText:detailsModel.systemDescription
                 placeholder:NSLocalizedString(@"Write description here...",
                                               @"Placeholder for System publishing Library description field")
           textViewMinHeight:textViewMinHeight
                    onChange:^(NSString *newDescription) {
                      if (auto strongSelf = weakSelf) {
                        // Need to notify root to adjust height based on description
                        [strongSelf.root setNeedsLayout];
                        [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf
                                                       didChangeSystemDescription:newDescription];
                      }
                    }];

  [scrollViewContentContainer addChild:[DYNode newWithView:_descriptionRowView]];

#pragma mark - Library Version and Warning field
  // We need to add a new container for the version field and warning, so vertical spacing
  // on the parent is not applied between version and warning field
  DYContainer *const versionAndWarningViewNode = [DYContainer newWithView:[DYView new]];
  versionAndWarningViewNode.direction = DYContainerDirectionVertical;
  versionAndWarningViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  versionAndWarningViewNode.alignment = DYAlignmentTopLeft;
  [scrollViewContentContainer addChild:versionAndWarningViewNode];

  NSString *const version = [detailsModel.version toString];
  _versionRowView = [[DESystemPublishingTextFieldFormRowView alloc]
    initTextFieldWithLabel:NSLocalizedString(@"Version", @"Label for Version field")
    currentText:version
    placeholder:version
    onDidEndEditing:^(NSString *newVersion) {
      if (auto strongSelf = weakSelf) {
        [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf
                                 didEndEditingSystemVersionString:newVersion];
      }
    }
    onTextDidChange:^(NSString *newVersion) {
      if (auto strongSelf = weakSelf) {
        [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf didChangeSystemVersionString:newVersion];
      }
    }];

  [versionAndWarningViewNode addChild:[DYNode newWithView:_versionRowView]];

  _versionWarningLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _versionWarningLabelNode = [DYNode newWithView:_versionWarningLabel];
  _versionWarningLabelNode.size = [DYSize W:[DYDimension Fixed:kDYFieldWidth] H:DYDimension.Auto];
  _versionWarningLabelNode.margins =
    [DYEdgeInsets T:kDYVersionWarningFieldTopMargin
                  R:0
                  B:0
                  L:kDYSystemPublishingFormRowTitleWidth + kDYSystemPublishingFormRowViewTitleToFieldSpacerWidth];
  [versionAndWarningViewNode addChild:_versionWarningLabelNode];
  _versionWarningLabelNode.enable = NO;

#pragma mark - Library Version Release Notes field

  if (enableUploadToComponentStore) {
    _releaseNotesRowView = [[DESystemPublishingTextViewFormRowView alloc]
      initTextViewWithDelegate:self
                         label:NSLocalizedString(@"Release Notes", @"Label for Release Notes field")
                   currentText:detailsModel.releaseNotes
                   placeholder:NSLocalizedString(@"What is new in this version?",
                                                 @"Placeholder for System publishing Release Notes field")
             textViewMinHeight:std::nullopt
                      onChange:^(NSString *newReleaseNotes) {
                        if (auto strongSelf = weakSelf) {
                          // Need to notify root to adjust height based on description
                          [strongSelf.root setNeedsLayout];
                          [strongSelf->_delegate systemPublishingLibraryDetailsView:strongSelf
                                                        didChangeSystemReleaseNotes:newReleaseNotes];
                        }
                      }];
    [scrollViewContentContainer addChild:[DYNode newWithView:_releaseNotesRowView]];
  }

#pragma mark - Library Icon Picker field

  NSImage *iconImage = [[NSImage alloc] initWithContentsOfURL:detailsModel.iconURL];
  if (iconImage) {
    iconImage.size = CGSizeMake(kDEIconSize, kDEIconSize);
  } else {
    DEReportMustFixIfNil(iconImage, @"Expected nonnull image from contents of url: %@", detailsModel.iconURL);
    iconImage = [NSImage new];
  }
  _iconRowView = [[DESystemPublishingImagePickerFormRowView alloc]
    initImagePickerWithLabel:NSLocalizedString(@"Component Icon", @"Label for Icon picker")
                currentImage:iconImage
             recommendedSize:NSLocalizedString(@"64x64 Recommended", @"Icon Upload instructions")
               imageDelegate:self
                      target:self
                      action:@selector(_pressedIconButton:)];
  [scrollViewContentContainer addChild:[DYNode newWithView:_iconRowView]];

#pragma mark - Library Thumbnail Picker field

  if (enableUploadToComponentStore) {
    NSImage *thumbnailImage = [[NSImage alloc] initWithContentsOfURL:detailsModel.thumbnailURL];
    if (thumbnailImage) {
      [self setThumbnailImage:thumbnailImage];
    } else {
      DEReportMustFixIfNil(
        thumbnailImage, @"Expected nonnull image from contents of url: %@", detailsModel.thumbnailURL);
      thumbnailImage = [NSImage new];
    }

    _thumbnailRowView = [[DESystemPublishingImagePickerFormRowView alloc]
      initImagePickerWithLabel:NSLocalizedString(@"Thumbnail", @"Label for Thumbnail picker")
                  currentImage:thumbnailImage
               recommendedSize:NSLocalizedString(@"100x100 Recommended", @"Thumbnail Upload instructions")
                 imageDelegate:self
                        target:self
                        action:@selector(_pressedThumbnailButton:)];
    [scrollViewContentContainer addChild:[DYNode newWithView:_thumbnailRowView]];
  }

  return self;
}

static NSAttributedString *getVersionWarningString(NSString *text)
{
  NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.lineBreakMode = NSLineBreakByWordWrapping;
  NSDictionary<NSAttributedStringKey, id> *const attributes = @ {
    NSFontAttributeName : [NSFont systemFontOfSize:12. weight:NSFontWeightRegular],
    NSForegroundColorAttributeName : [NSColor deCoreRed],
    NSParagraphStyleAttributeName : paragraphStyle,
  };

  return [[NSAttributedString alloc] initWithString:text attributes:attributes];
}

- (void)updateWithDetails:(DESystemInfoDetailsModel *)detailsModel
{
  [_libraryNameRowView.textField setStringValue:detailsModel.name];
  [_authorNameRowView.textField setStringValue:detailsModel.author];
  [_descriptionRowView.textView setString:detailsModel.systemDescription ?: @""];
  [_versionRowView.textField setStringValue:[detailsModel.version toString]];
  [_releaseNotesRowView.textView setString:detailsModel.releaseNotes ?: @""];

  if (![_detailsModel.iconURL isEqual:detailsModel.iconURL]) {
    // Avoid recreating the image if the URLs are the same
    NSImage *iconImage = [[NSImage alloc] initWithContentsOfURL:detailsModel.iconURL];
    if (iconImage) {
      [self setIconImage:iconImage];
    }
  }

  if (![_detailsModel.thumbnailURL isEqual:detailsModel.thumbnailURL]) {
    // Similarly for the thumbnail. Avoid recreating
    NSImage *thumbnailImage = [[NSImage alloc] initWithContentsOfURL:detailsModel.thumbnailURL];
    if (thumbnailImage) {
      [self setThumbnailImage:thumbnailImage];
    }
  }

  _detailsModel = detailsModel;
}

- (void)setVersionText:(NSString *)version
{
  [_versionRowView.textField setStringValue:version];
}

- (void)toggleVersionWarningWithText:(nullable NSString *)warningText
{
  const BOOL shouldShowWarningViewAndText = (warningText != nil);
  NSString *const textFieldText = shouldShowWarningViewAndText ? warningText : @"";
  _versionWarningLabelNode.enable = shouldShowWarningViewAndText;
  [_versionWarningLabel setAttributedString:getVersionWarningString(textFieldText)];
}

- (void)setIconImage:(NSImage *)image
{
  image.size = CGSizeMake(kDEIconSize, kDEIconSize);
  [_iconRowView.imageView setImage:image];
}

- (void)setThumbnailImage:(NSImage *)image
{
  image.size = CGSizeMake(kDYSystemPublishingFormRowImagePickerViewSize, kDYSystemPublishingFormRowImagePickerViewSize);
  [_thumbnailRowView.imageView setImage:image];
}

#pragma mark - Button actions

- (void)_pressedIconButton:(id)sender
{
  auto __weak weakSelf = self;
  [_mediaCoordinator showMediaPickerForType:DEResourceTypeImage
                                     window:self.window
                                 completion:^(NSURL *url) {
                                   if (url) {
                                     [weakSelf _updateIconWithURL:url];
                                   }
                                 }];
}

- (void)_updateIconWithURL:(NSURL *)url
{
  NSImage *const image = [[NSImage alloc] initWithContentsOfURL:url];
  if (image) {
    [self setIconImage:image];
    [_delegate systemPublishingLibraryDetailsView:self didChangeSystemIconImageURL:url];
  }
}

- (void)_pressedThumbnailButton:(id)sender
{
  auto __weak weakSelf = self;
  [_mediaCoordinator showMediaPickerForType:DEResourceTypeImage
                                     window:self.window
                                 completion:^(NSURL *url) {
                                   if (url) {
                                     [weakSelf _updateThumbnailWithURL:url];
                                   }
                                 }];
}

- (void)_updateThumbnailWithURL:(NSURL *)url
{
  NSImage *const image = [[NSImage alloc] initWithContentsOfURL:url];
  if (image) {
    [self setThumbnailImage:image];
    [_delegate systemPublishingLibraryDetailsView:self didChangeSystemThumbnailImageURL:url];
  }
}

#pragma mark - DEImageViewDelegate

- (NSArray *)allowedFileExtensionsForImageView:(DEImageView *)imageView
{
  return [DPlatformFileTypes imageTypes];
}

- (NSArray *)allowedPastedDataContentTypesForImageView:(DEImageView *)imageView
{
  return @[];
}

- (void)imageViewDidDeleteResource:(DEImageView *)imageView
{
  if (imageView == _iconRowView.imageView) {
    [_delegate systemPublishingLibraryDetailsView:self didChangeSystemIconImageURL:nil];
  } else if (imageView == _thumbnailRowView.imageView) {
    [_delegate systemPublishingLibraryDetailsView:self didChangeSystemThumbnailImageURL:nil];
  }
}

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithURL:(NSURL *)url
      sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
  if (url) {
    if (imageView == _iconRowView.imageView) {
      [self _updateIconWithURL:url];
    } else if (imageView == _thumbnailRowView.imageView) {
      [self _updateThumbnailWithURL:url];
    }
  }
}

- (void)imageView:(DEImageView *)imageView
  updatedResourceWithData:(NSData *)data
                   ofType:(NSString *)type
       sourceResourceInfo:(nullable DEResourceInfo *)sourceResourceInfo
{
}

#pragma mark - DESystemPublishingTextViewFormRowViewDelegate

- (void)systemPublishingFormRowView:(DYSystemPublishingFormRowView *)formRowView
      textViewRequestedLinkAddition:(NSRange)range
{
  [self _addLink:nil];
}

- (NSMenu *)formTextView:(DYFormTextView *)formTextView
                    menu:(NSMenu *)menu
                forEvent:(NSEvent *)event
                 atIndex:(NSUInteger)charIndex
{
  // User "right-clicked" on the textview, which automatically shows a context menu.
  // This adds the "Add link" option to the menu.

  NSMenuItem *menuItem = [[NSMenuItem alloc] initWithTitle:@"Add Link..."
                                                    action:@selector(_addLink:)
                                             keyEquivalent:@"k"];
  menuItem.keyEquivalentModifierMask = NSEventModifierFlagCommand;
  [menu insertItem:menuItem atIndex:0];
  [menu insertItem:[NSMenuItem separatorItem] atIndex:1];
  return menu;
}

- (BOOL)formTextViewPerformActionForTab:(DYFormTextView *)formTextView
{
  // NOTE: By returning YES, this prevents the user from pressing tab.
  // Instead, pressing tab will jump to the next form field.

  if (_descriptionRowView.textView == formTextView) {
    [self.window makeFirstResponder:_versionRowView.textField];
  }

  return YES;
}

- (BOOL)formTextViewPerformActionForBackTab:(DYFormTextView *)formTextView
{
  // Similar to above, jump to the previous key view when SHIFT + TAB is pressed.

  if (_descriptionRowView.textView == formTextView) {
    [self.window makeFirstResponder:_authorNameRowView.textField];
  } else if (_releaseNotesRowView.textView == formTextView) {
    [self.window makeFirstResponder:_versionRowView.textField];
  }

  return YES;
}

#pragma mark - Add link functionality

- (void)_addLink:(NSMenuItem *)sender
{
  // @TODO: - Show a menu popup view.
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return availableSize;
}

@end
