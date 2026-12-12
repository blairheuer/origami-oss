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

#import "DESystemInfoViewController.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>

static const NSUInteger kDERowContainerViewHeight = 28;
static const NSUInteger kDEPaddingLeft = 12;
static const NSUInteger kDEPaddingRight = 7;
static const NSUInteger kDETitleWidth = 130;
static const NSUInteger kDERootViewHeight = 300;
static const NSUInteger kDERootViewWidth = 242;

@implementation DESystemInfoViewController {
  NSString *_name;
  NSString *_author;
  NSString *_version;

  DYContainer *_root;
  DYLabel *_nameField;
  DYLabel *_authorField;
  DYLabel *_versionField;
  DYNode *_nameFieldNode;
  DYNode *_authorFieldNode;
  DYNode *_versionFieldNode;
  DYView *_containerView;
}

- (void)loadView
{
  self.view = [[DYView alloc] initWithFrame:{.size = {kDERootViewWidth, kDERootViewHeight}}];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  self.title = NSLocalizedString(@"System Info", nil);

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentTop;
  [self.view addSubview:_containerView];

  // name view
  {
    DYContainer *nameViewContainer = [self _createRowContainer];
    [_root addChild:nameViewContainer];

    // name title
    auto nameTitleNode = [DYNode
      newWithView:[[DYLabel alloc]
                    initWithAttributedString:[[NSAttributedString alloc]
                                               initWithString:NSLocalizedString(@"Name", @"Description for title")
                                                   attributes:@ {
                                                     NSFontAttributeName :
                                                       [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                                     NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                   }]]];
    nameTitleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [nameViewContainer addChild:nameTitleNode];

    // name field
    _name = _name.length == 0 ? @"" : _name;
    _nameField = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:_name
                                                                                           attributes:_fieldAttrs()]];
    _nameFieldNode = [DYNode newWithView:_nameField];
    [nameViewContainer addChild:_nameFieldNode];
  }

  // author view
  {
    DYContainer *authorViewContainer = [self _createRowContainer];
    [_root addChild:authorViewContainer];

    // author title
    auto authorTitleNode = [DYNode
      newWithView:[[DYLabel alloc]
                    initWithAttributedString:[[NSAttributedString alloc]
                                               initWithString:NSLocalizedString(@"Author", @"Description for title")
                                                   attributes:@ {
                                                     NSFontAttributeName :
                                                       [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                                     NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                   }]]];
    authorTitleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [authorViewContainer addChild:authorTitleNode];

    // author field
    _author = _author.length == 0 ? @"" : _author;
    _authorField = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:_author
                                                                                             attributes:_fieldAttrs()]];
    _authorFieldNode = [DYNode newWithView:_authorField];
    [authorViewContainer addChild:_authorFieldNode];
  }

  // version view
  {
    DYContainer *versionViewContainer = [self _createRowContainer];
    [_root addChild:versionViewContainer];

    // version title
    auto versionTitleNode = [DYNode
      newWithView:[[DYLabel alloc]
                    initWithAttributedString:[[NSAttributedString alloc]
                                               initWithString:NSLocalizedString(@"Version", @"Description for title")
                                                   attributes:@ {
                                                     NSFontAttributeName :
                                                       [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                                     NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                   }]]];
    versionTitleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [versionViewContainer addChild:versionTitleNode];

    // version field
    _version = _version.length == 0 ? @"" : _version;
    _versionField = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc] initWithString:_version attributes:_fieldAttrs()]];
    _versionFieldNode = [DYNode newWithView:_versionField];
    [versionViewContainer addChild:_versionFieldNode];
  }
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  const CGRect bounds = self.view.bounds;
  _root.size = [DYSize W:[DYDimension Fixed:bounds.size.width] H:[DYDimension Fixed:kDERootViewHeight]];
  [self updatePreferredContentSize];

  // we need to adjust the width of the fields so that they truncate according to the view size
  const CGFloat width = bounds.size.width - kDETitleWidth;
  [self _adjustFieldNodesToWidth:width];
}

- (void)updatePreferredContentSize
{
  self.preferredContentSize = self.view.bounds.size;
}

- (void)setSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
  [self _setName:systemInfoModel.detailsModel.name];
  [self _setAuthor:systemInfoModel.detailsModel.author];
  [self _setVersion:[systemInfoModel.detailsModel.version toString]];
}

#pragma mark - Private methods

- (void)_adjustFieldNodesToWidth:(CGFloat)width
{
  _nameFieldNode.size = [DYSize W:[DYDimension Fixed:width] H:DYDimension.Auto];
  _authorFieldNode.size = [DYSize W:[DYDimension Fixed:width] H:DYDimension.Auto];
  _versionFieldNode.size = [DYSize W:[DYDimension Fixed:width] H:DYDimension.Auto];
}

- (DYContainer *)_createRowContainer
{
  auto *container = [DYContainer newWithView:[DYView new]];
  container.direction = DYContainerDirectionHorizontal;
  container.alignment = DYAlignmentCenter;
  container.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDERowContainerViewHeight]];
  container.horizontalSpacing = [DYSpacing Between];
  container.paddings = [DYEdgeInsets T:0 R:kDEPaddingRight B:0 L:kDEPaddingLeft];
  container.alignment = DYAlignmentCenter;

  return container;
}

- (void)_setName:(NSString *)name
{
  _name = name;
  [_nameField setAttributedString:[[NSAttributedString alloc] initWithString:_name attributes:_fieldAttrs()]];
}

- (void)_setAuthor:(NSString *)author
{
  _author = author;
  [_authorField setAttributedString:[[NSAttributedString alloc] initWithString:_author attributes:_fieldAttrs()]];
}

- (void)_setVersion:(NSString *)version
{
  _version = version;
  [_versionField setAttributedString:[[NSAttributedString alloc] initWithString:_version attributes:_fieldAttrs()]];
}

static NSDictionary<NSAttributedStringKey, id> *_fieldAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    paragraphStyle.alignment = NSTextAlignmentRight;
    attrs = @ {
      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
      NSForegroundColorAttributeName : [NSColor deTextPrimary],
      NSParagraphStyleAttributeName : paragraphStyle,
    };
  });
  return attrs;
}

#pragma mark - DECollapsibleViewControllerProtocol

- (NSString *)collapsibleIdentifier
{
  return [[self class] splitViewItemIdentifier];
}

+ (NSString *)splitViewItemIdentifier
{
  return @"system-info";
}

- (void)applyContentInsets:(NSEdgeInsets)contentInsets
  forCollapsibleViewController:(nonnull DECollapsibleViewController *)collapsibleViewController
{
}

- (DEView<DECollapsibleViewControllerHeaderViewProtocol> *)collapsibleHeaderView
{
  return nil;
}

- (BOOL)isCollapsingEnabled
{
  return YES;
}

- (void)configureForCollapsibility:(DECollapsibleViewController *)collapsibleViewController
{
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(outlineViewFrameChanged:)
                                               name:NSViewFrameDidChangeNotification
                                             object:_containerView];
}

- (void)outlineViewFrameChanged:(NSNotification *)notification
{
  if (notification.object == _containerView) {
    [self.view setNeedsLayout:YES];
  }
}

@end
