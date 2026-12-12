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

#import "DEAboutWindowView.h"

#import <cmath>

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEWelcomeWindowHeaderView.h>
#import <EditorUtils/NSBundle+OrigamiStudioURLScheme.h>
#import <HelpLinksCore/DEHelpLink.h>
#import <HelpLinksCore/DEHelpLinks.h>
#import <HelpLinksCore/DEHelpLinksProvider.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DBuildInfo.h>

static NSString *const kNonBreakingSpace = @"\u00A0";

@implementation DEAboutWindowView {
  DYContainer *_root;
  DYTextViewNode *_creditsTextViewNode;

  NSCursor *_emojiCursor;
}

static NSAttributedString *attributedStringWithNonBreakingNames(NSAttributedString *string)
{
  NSMutableAttributedString *mutableString = [string mutableCopy];

  NSError *error = nil;
  auto *const pattern = [NSRegularExpression regularExpressionWithPattern:@"(?<!,) (?=[a-zA-Z])"
                                                                  options:0
                                                                    error:&error];
  if (!error) {
    const NSRange range = NSMakeRange(0, mutableString.length);
    auto *const matches = [pattern matchesInString:mutableString.string options:0 range:range];
    for (NSTextCheckingResult *const match in matches) {
      const NSRange matchRange = match.range;
      auto *const attributes = [mutableString attributesAtIndex:matchRange.location effectiveRange:nil];
      auto *const replacement = [[NSAttributedString alloc] initWithString:kNonBreakingSpace attributes:attributes];

      [mutableString replaceCharactersInRange:matchRange withAttributedString:replacement];
    }
  } else {
    DECReportMustFix(@"Unable to create regex to put non-breaking spaces between names in about window.");
  }

  return [mutableString copy];
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.wantsMouseMovedEvents = YES;
  self.backgroundColor = [NSColor fbeAboutWindowBackgroundColor];

  auto *const rootView = [DYView new];
  [self addSubview:rootView];
  _root = [DYContainer newWithView:rootView];
  _root.size = [DYSize fromCGSize:frame.size];
  _root.direction = DYContainerDirectionVertical;

  // Header
  {
    auto *const headerView = [DYView new];
    auto *const headerNode = [DYContainer newWithView:headerView];
    [_root addChild:headerNode];
    headerNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:134]];
    headerNode.direction = DYContainerDirectionVertical;
    headerNode.alignment = DYAlignmentCenter;

    // Logo
    auto *const logoView = [[DEWelcomeWindowBouncyConfettiView alloc] initWithFrame:CGRectZero];
    logoView.containedView = [DYImageView imageViewWithImage:NSApp.applicationIconImage];
    auto *const logoImageNode = [DYNode newWithView:logoView];
    [headerNode addChild:logoImageNode];
    logoImageNode.size = [DYSize Same:[DYDimension Fixed:84]];
    logoImageNode.margins = [DYEdgeInsets Bottom:4];

    // Version
    auto *const versionView = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:[NSString stringWithFormat:@"%@ %@",
                                                                           NSLocalizedString(@"Version", nil),
                                                                           DBuildInfo.appVersionString]
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeAboutWindowVersionNumberFont],
                                       NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
                                       NSForegroundColorAttributeName : [NSColor fbeAboutWindowGrayTextColor],
                                     }]];
    versionView.enableSelection = YES;
    auto *const versionNode = [DYNode newWithView:versionView];
    [headerNode addChild:versionNode];
  }

  // Divider
  [_root addChild:[self dividerNode]];

  // Credits
  {
    auto *const creditsContainerView = [DYView new];
    creditsContainerView.backgroundColor = [NSColor deWashLightest];
    auto *const creditsContainerNode = [DYContainer newWithView:creditsContainerView];
    [_root addChild:creditsContainerNode];
    creditsContainerNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
    creditsContainerNode.paddings = [DYEdgeInsets H:40 V:24];

    NSURL *const creditsURL = [[NSBundle mainBundle] URLForResource:@"Credits" withExtension:@"rtf"];
    if (creditsURL) {
      auto *credits = [[NSAttributedString alloc] initWithURL:creditsURL options:@{ } documentAttributes:nil error:nil];
      if (credits) {
        // Replace spaces between first/last names with non-breaking spaces so names stay together.
        credits = attributedStringWithNonBreakingNames(credits);

        _creditsTextViewNode = [[DYTextViewNode alloc] init];
        [creditsContainerNode addChild:_creditsTextViewNode];
        _creditsTextViewNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
        auto *const creditsTextView = _creditsTextViewNode.textView;
        [self configureTextView:creditsTextView withAttributedString:credits];
        creditsTextView.usesAdaptiveColorMappingForDarkAppearance = YES;
      }
    }
  }

  // Divider
  [_root addChild:[self dividerNode]];

  // Footer
  {
    auto *const footerView = [DYView new];
    auto *const footerNode = [DYContainer newWithView:footerView];
    [_root addChild:footerNode];
    footerNode.direction = DYContainerDirectionVertical;
    footerNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:70]];
    footerNode.alignment = DYAlignmentCenter;

    // Copy right (word separated to avoid lint warning!)
    NSString *const copyrightString =
      NSLocalizedString(@"Copyright \u00A9 Meta Platforms, Inc. and affiliates.", @"Meta copyright notice");
    NSAttributedString *const copyrightAttributedString =
      [[NSAttributedString alloc] initWithString:copyrightString attributes:self.defaultAttributes];

    auto *const copyrightTextViewNode = [[DYTextViewNode alloc] init];
    [footerNode addChild:copyrightTextViewNode];
    copyrightTextViewNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:13]];
    [self configureTextView:copyrightTextViewNode.textView withAttributedString:copyrightAttributedString];

    NSString *const licenseURL = [NSBundle.mainBundle.origamiStudioURLScheme stringByAppendingString:@"://licenses"];

    // Links
    NSAttributedString *const viewLicensesString = [self urlString:NSLocalizedString(@"Third-party Licenses", nil)
                                                               url:licenseURL];

    NSAttributedString *const viewTermsString = [self urlString:NSLocalizedString(@"Terms of Use", nil)
                                                            url:@"https://www.facebook.com/terms"];

    NSAttributedString *const viewPrivacyString =
      [self urlString:NSLocalizedString(@"Privacy Policy", nil)
                  url:@"https://www.facebook.com/privacy/policy?entrypoint=origami_studio"];

    NSAttributedString *const divider = [[NSAttributedString alloc] initWithString:@" \u00b7 "
                                                                        attributes:self.defaultAttributes];

    NSMutableAttributedString *const text = [NSMutableAttributedString new];
    [text appendAttributedString:viewLicensesString];
    [text appendAttributedString:divider];
    [text appendAttributedString:viewTermsString];
    [text appendAttributedString:divider];
    [text appendAttributedString:viewPrivacyString];
    for (DEHelpLink *const link in DEHelpLinks.provider.aboutWindowLinks) {
      [text appendAttributedString:divider];
      [text appendAttributedString:[self urlString:link.title url:link.URL.absoluteString]];
    }

    auto *const linksTextViewNode = [[DYTextViewNode alloc] init];
    [footerNode addChild:linksTextViewNode];
    linksTextViewNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:13]];
    auto *const linksTextView = linksTextViewNode.textView;
    [self configureTextView:linksTextView withAttributedString:text];
    linksTextView.selectable = YES; // So links work
    [linksTextView setLinkTextAttributes:@{
      NSUnderlineStyleAttributeName : @(NSUnderlineStyleNone),
    }];
  }

  return self;
}

- (void)dealloc
{
  [_emojiCursor pop];
}

#pragma mark - Helpers

- (DYNode *)dividerNode
{
  DYView *const dividerView = [DYView new];
  dividerView.backgroundColor = [NSColor fbePatchPickerPopoverDivider];
  DYNode *const dividerNode = [DYNode newWithView:dividerView];
  dividerNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:1]];
  return dividerNode;
}

- (void)configureTextView:(NSTextView *)textView withAttributedString:(NSAttributedString *)attributedString
{
  textView.textStorage.attributedString = attributedString;
  textView.selectable = NO;
  textView.editable = NO;
  textView.drawsBackground = NO;
}

- (NSDictionary *)defaultAttributes
{
  NSFont *font = [NSFont fbeAboutWindowFooterTextFont];
  NSColor *color = [NSColor fbeAboutWindowGrayTextColor];
  static NSDictionary *dict = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraph = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
    paragraph.alignment = NSTextAlignmentCenter;
    dict = @ {
      NSForegroundColorAttributeName : color,
      NSFontAttributeName : font,
      NSParagraphStyleAttributeName : paragraph,
    };
  });
  return dict;
}

- (NSAttributedString *)urlString:(NSString *)title url:(NSString *)url
{
  NSMutableDictionary *mutableAttributes = [self.defaultAttributes mutableCopy];
  mutableAttributes[NSLinkAttributeName] = url;
  mutableAttributes[NSForegroundColorAttributeName] = [NSColor fbeAboutWindowLinkTextColor];
  mutableAttributes[NSUnderlineStyleAttributeName] = @(NSUnderlineStyleNone);
  return [[NSAttributedString alloc] initWithString:title attributes:mutableAttributes];
}

static NSCursor *_cursorForEmojiString(NSString *const emojiString)
{
  static const CGSize cursorSize = CGSizeMake(32, 32);
  auto *const emojiImage = [[NSImage alloc] initWithSize:cursorSize];

  // Emojis can be taller or wider than the specified font size, so use some math to
  // figure out how much to scale it down so that it will fit in the cursor image.
  CGFloat maxFontSize = cursorSize.height;
  {
    auto *const attributedString =
      [[NSAttributedString alloc] initWithString:emojiString
                                      attributes:@ {
                                        NSFontAttributeName : [NSFont systemFontOfSize:maxFontSize],
                                      }];
    // Create a text container, layout manager, and text storage to size attributed string.
    auto *const textContainer = [[NSTextContainer alloc] initWithSize:NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX)];
    textContainer.lineFragmentPadding = 0;
    auto *const layoutManager = [NSLayoutManager new];
    [layoutManager addTextContainer:textContainer];
    auto *const textStorage = [[NSTextStorage alloc] initWithAttributedString:attributedString];
    [textStorage addLayoutManager:layoutManager];
    [layoutManager ensureLayoutForTextContainer:textContainer];
    // Figure out the size and then figure out how much to scale down width and/or height to fit.
    auto size = [layoutManager usedRectForTextContainer:textContainer].size;
    CGFloat scale = 1;
    if (size.width > cursorSize.width) {
      scale *= cursorSize.width / size.width;
      size.width *= scale;
      size.height *= scale;
    }
    if (size.height > cursorSize.height) {
      scale *= cursorSize.height / size.height;
      size.width *= scale;
      size.height *= scale;
    }
    maxFontSize = std::floor(maxFontSize * scale);
  }

  [emojiImage lockFocus];
  [emojiString drawAtPoint:NSZeroPoint
            withAttributes:@ {
              NSFontAttributeName : [NSFont systemFontOfSize:maxFontSize],
            }];
  [emojiImage unlockFocus];
  return [[NSCursor alloc] initWithImage:emojiImage hotSpot:CGPointMake(cursorSize.width / 2, cursorSize.height / 2)];
}

static NSCursor *_Nullable _emojiCursorForName(NSString *const name)
{
  static NSDictionary<NSString *, NSCursor *> *nameToCursorMap;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableDictionary<NSString *, NSCursor *> *mutableNameToCursorMap = [NSMutableDictionary new];
    [@ {
      // NOTE: Add any name to emoji mappings here that you want to have
      // show up when people mouse over names. You can use the internal
      // escaped string for any emoji. Enjoy!
      @"Alec Wilson" : @"\u{1F3C0}", // Basketball
      @"Angela Delise" : @"\u{1F49C}", // Purple Heart
      @"Ben Suarez" : @"\u{1F9D1}\u{200D}\u{1F680}", // Astronaut
      @"Blair Heuer" : @"\u{1F926}\u{1F3FB}\u{200D}\u{2642}\u{FE0F}", // Facepalm
      @"Catarina DeMatos" : @"\u{1F638}", // Smiling Cat
      @"Courtney Caccavo" : @"\u{1F938}\u{200D}\u{2640}\u{FE0F}", // Cartwheel
      @"Kylie Diep" : @"\u{1F43C}", // Panda
      @"Jonathan Hammond" : @"\u{1F482}", // British guard
      @"Luke Haddock" : @"\u{1F978}", // Disguised Face
      @"Matt Boncek" : @"\u{1F984}", // Unicorn
      @"Matthew Mang" : @"\u{1F9D1}\u{200D}\u{1F3A8}", // Artist
      @"Miaoqing Tan" : @"\u{1F3B8}", // Electric guitar
      @"Rob Wood" : @"\u{1F428}", // Koala
      @"Taj Whitesell" : @"\u{1F63B}", // Smiling Cat with Heart Eyes
      @"Yunge Li" : @"\u{1F437}", // Pig
    } enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull nameString,
                                          NSString *_Nonnull emoji,
                                          BOOL *_Nonnull stop) {
      // Adjust the name the same way we adjust it in the credits with non-breaking spaces,
      // but keep it as a string because we don't want to compare attributes.
      nameString = attributedStringWithNonBreakingNames([[NSAttributedString alloc] initWithString:nameString]).string;
      // Store the name mapped to desired emoji cursor.
      mutableNameToCursorMap[nameString] = _cursorForEmojiString(emoji);
    }];
    nameToCursorMap = [mutableNameToCursorMap copy];
  });
  return nameToCursorMap[name];
}

static NSRange nameRangeForCharacterIndex(NSAttributedString *const attributedString, const NSUInteger charIndex)
{
  // Create a character set of non-whitespace characters, but ignoring non-breaking spaces.
  // But also ignore commas.
  NSMutableCharacterSet *nameCharacterSet = [NSMutableCharacterSet whitespaceAndNewlineCharacterSet];
  [nameCharacterSet removeCharactersInString:kNonBreakingSpace];
  [nameCharacterSet invert];
  [nameCharacterSet removeCharactersInString:@","];

  // Advance from character backwards and forwards to find range of name.
  NSUInteger nameStart = charIndex;
  while (nameStart > 0 &&
         [nameCharacterSet characterIsMember:[attributedString.string characterAtIndex:nameStart - 1]]) {
    --nameStart;
  }
  NSUInteger nameEnd = charIndex;
  while (nameEnd < attributedString.length &&
         [nameCharacterSet characterIsMember:[attributedString.string characterAtIndex:nameEnd]]) {
    ++nameEnd;
  }
  return NSMakeRange(nameStart, nameEnd - nameStart);
}

- (void)mouseEntered:(NSEvent *)event
{
  [self _updateEmojiCursorWithEvent:event];
}

- (void)mouseMoved:(NSEvent *)event
{
  [self _updateEmojiCursorWithEvent:event];
}

- (void)_updateEmojiCursorWithEvent:(NSEvent *)event
{
  NSCursor *emojiCursor = nil;

  if (NSTextView *const textView = _creditsTextViewNode.textView) {
    NSAttributedString *const attributedString = textView.attributedString;

    // Get the mouse location in the text view's coordinate system
    const NSPoint mouseLocation = [textView convertPoint:[event locationInWindow] fromView:nil];

    // Get the character index at the mouse location.
    if (auto *textContainer = textView.textContainer) {
      CGFloat dist = 0;
      const NSUInteger charIndex = [textView.layoutManager characterIndexForPoint:mouseLocation
                                                                  inTextContainer:textContainer
                                         fractionOfDistanceBetweenInsertionPoints:&dist];

      // Determine which name is at that character index.
      const NSRange nameRange = nameRangeForCharacterIndex(attributedString, charIndex);

      // Look up if we have any special emoji cursors set for this name.
      if (nameRange.length) {
        auto *const possibleName = [attributedString attributedSubstringFromRange:nameRange].string;
        emojiCursor = _emojiCursorForName(possibleName);
      }
    }
  }

  if (emojiCursor != nil) {
    // We have an emoji cursor, so if it is different, then set it.
    if (_emojiCursor != emojiCursor) {
      [_emojiCursor pop];
      _emojiCursor = emojiCursor;
      [_emojiCursor push];
    }
  } else if (_emojiCursor != nil) {
    // No emoji cursor, so make sure that we clear any set cursor.
    [_emojiCursor pop];
    _emojiCursor = nil;
  }
}

- (void)mouseExited:(NSEvent *)event
{
  // Make sure we are not showing this when we leave the window.
  [_emojiCursor pop];
}

@end
