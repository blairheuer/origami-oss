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

#import "DECodeEditorView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DECodeEditorLineNumberRuler.h>
#import <ViewUtils/DECodeEditorPluginInterface.h>
#import <ViewUtils/DECodeEditorSyntaxToken.h>
#import <ViewUtils/DECodeEditorSyntaxTokenGenerator.h>
#import <ViewUtils/DECodeEditorUpdateSource.h>

// Defines how far we need to move between 2 scroll events to see if
// we're going too fast to apply highlighting at that moment
static const CGFloat kTextScrollDistanceThreshold = 300.f;
// Defines how much padding we add vertically to the "visible text".
// A bigger value is more work, but means more text is prepared offscreen
// and you're less likely to see the colors pop in if we need to highlight that region.
static const CGFloat kSyntaxHighlightVisibleBoundsPadding = 100.f;

@interface DECodeEditorView () <DECodeEditorPluginInterface>
@end

@implementation DECodeEditorView {
  id<DECodeEditorLanguageService> _languageService;
  id<DECodeEditorTheme> _theme;
  NSArray<id<DECodeEditorSyntaxTokenGenerator>> *_syntaxTokenGenerators;
  NSRange _lastHighlightRange;
  CGFloat _lastScrollYOffset;
  NSArray<id<DECodeEditorPlugin>> *_plugins;
  BOOL _isPasting;
}

- (instancetype)initWithLanguage:(DECodeEditorLanguage)language theme:(id<DECodeEditorTheme>)theme
{
  return [self initWithLanguageService:DECodeEditorLanguageServiceForLanguage(language) theme:theme];
}

NS_INLINE NSFont *DECodeEditorDefaultFont()
{
  return [NSFont monospacedSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightMedium];
}

- (instancetype)initWithLanguageService:(id<DECodeEditorLanguageService>)languageService
                                  theme:(id<DECodeEditorTheme>)theme
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _theme = theme;
  [_theme setSuggestedFont:DECodeEditorDefaultFont()];
  _languageService = languageService;
  _syntaxTokenGenerators = [_languageService syntaxTokenGenerators];
  self.automaticQuoteSubstitutionEnabled = NO;
  self.automaticDashSubstitutionEnabled = NO;
  self.textContainer.heightTracksTextView = NO;
  self.textContainer.widthTracksTextView = YES;
  self.backgroundColor = _theme.backgroundColor;
  self.drawsBackground = YES;
  self.typingAttributes = _theme.typingAttributes;
  self.verticallyResizable = YES;
  self.richText = NO;
  return self;
}

- (void)viewDidMoveToWindow
{
  [super viewDidMoveToWindow];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(scrollViewDidScroll:)
                                               name:NSScrollViewDidLiveScrollNotification
                                             object:self.enclosingScrollView];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(scrollViewDidEndScroll:)
                                               name:NSScrollViewDidEndLiveScrollNotification
                                             object:self.enclosingScrollView];
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  // Set up our line number view if needed
  if (self.enclosingScrollView && !self.enclosingScrollView.verticalRulerView) {
    DECodeEditorLineNumberRuler *const lineNumberView =
      [[DECodeEditorLineNumberRuler alloc] initWithCodeEditorView:self theme:_theme];
    [lineNumberView setupInScrollView:self.enclosingScrollView];
  }
}

- (void)dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setNeedsDisplay:(BOOL)needsDisplay
{
  [super setNeedsDisplay:needsDisplay];
  [self setNeedsSyntaxHighlighting];
}

- (void)setString:(NSString *)string
{
  [super setString:string];
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsSyntaxHighlighting];
  });
  [self _notifyTextChangedWithSource:DECodeEditorUpdateSourceCodePath];
}

- (void)didChangeText
{
  [super didChangeText];
  [self setNeedsSyntaxHighlighting];
  [self _notifyTextChangedWithSource:_isPasting ? DECodeEditorUpdateSourcePaste : DECodeEditorUpdateSourceManualEdit];
  _isPasting = NO;
}

- (void)_notifyTextChangedWithSource:(DECodeEditorUpdateSource)updateSource
{
  [self _withPlugins:^(const id plugin, DECodeEditorView *const blockSelf) {
    [plugin codeEditorTextDidChange:blockSelf.textStorage.string updateSource:updateSource];
  }];
}

- (void)paste:(id)sender
{
  // We set a flag here to mark that this is not a manual edit
  _isPasting = YES;
  [super paste:sender];
  // didChangeText gets called for pasting before scrolling happens
  // so we trigger an update explicitly after pasting too
  [self setNeedsSyntaxHighlighting];
}

- (void)scrollViewDidScroll:(NSNotification *)notification
{
  const CGFloat currentOffset = [self.enclosingScrollView.contentView documentVisibleRect].origin.y;
  // If we're scrolling slow enough, we can update highlighting
  // as we scroll. If it's too fast, we wait
  if (abs(currentOffset - _lastScrollYOffset) < kTextScrollDistanceThreshold) {
    [self _updateHighlighting:self.textStorage.string force:NO];
  }
  _lastScrollYOffset = currentOffset;
}

- (void)scrollViewDidEndScroll:(NSNotification *)notification
{
  [self _updateHighlighting:self.textStorage.string force:NO];
}

- (void)_updateHighlighting:(NSString *)currentText force:(BOOL)force
{
  // First, find just the visible text. We only process the visible range + some Y padding so the colors don't pop in as much
  // in regions that we haven't ever processed before
  NSTextContainer *container = self.textContainer;
  if (!container) {
    return;
  }
  CGRect rect =
    CGRectInset([self.enclosingScrollView.contentView documentVisibleRect], 0, -kSyntaxHighlightVisibleBoundsPadding);
  NSRange glyphRange = [self.layoutManager glyphRangeForBoundingRect:rect inTextContainer:container];
  NSRange characterRange = [self.layoutManager characterRangeForGlyphRange:glyphRange actualGlyphRange:nil];
  // Short-circuit if we've highlighted this range already
  if (!force && characterRange.location == _lastHighlightRange.location &&
      characterRange.length == _lastHighlightRange.length) {
    return;
  }
  _lastHighlightRange = characterRange;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
    NSString *const substring = [currentText substringWithRange:characterRange];
    if (const auto strongSelf = weakSelf) {
      std::vector<DECodeEditorSyntaxToken> tokens = {};
      for (id<DECodeEditorSyntaxTokenGenerator> generator in strongSelf->_syntaxTokenGenerators) {
        // Only process our visible text for syntax tokens
        const auto newTokens = [generator generateTokensFromText:substring];
        tokens.insert(tokens.end(), newTokens.begin(), newTokens.end());
      }
      dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf _applyHighlightingWithTokens:tokens text:currentText inputRange:characterRange];
      });
    }
  });
}

NS_INLINE DECodeEditorAttributes *DEIncreaseFontSize(DECodeEditorAttributes *_Nullable previousAttributes,
                                                     CGFloat multiplier)
{
  NSFont *existing = previousAttributes[NSFontNameAttribute];
  if (!existing) {
    existing = DECodeEditorDefaultFont();
  }
  // This is kind of an arbitrary curve/equation that seemed visually appealing
  existing = [existing fontWithSize:existing.pointSize + (2 * powf(multiplier, 1.3f))];
  return @ {NSFontAttributeName : existing};
}

NS_INLINE DECodeEditorAttributes *DEMapSemanticTypeToTheme(DECodeEditorSyntaxTokenSemanticType type,
                                                           id<DECodeEditorTheme> theme,
                                                           DECodeEditorAttributes *_Nullable previousAttributes)
{
  switch (type) {
    case DECodeEditorSyntaxTokenSemanticTypeStandardContent:
      return theme.typingAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeKeyword:
      return theme.keywordAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeValue:
      return theme.valueAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeFunction:
      return theme.functionAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeBuiltinGlobal:
      return theme.builtinGlobalAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeComment:
      return theme.commentAttributes;
    case DECodeEditorSyntaxTokenSemanticTypeLargerFont:
      return DEIncreaseFontSize(previousAttributes, 1);
    case DECodeEditorSyntaxTokenSemanticTypeLargerFontX2:
      return DEIncreaseFontSize(previousAttributes, 2);
    case DECodeEditorSyntaxTokenSemanticTypeLargerFontX3:
      return DEIncreaseFontSize(previousAttributes, 3);
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECodeEditorSyntaxTokenSemanticType, type);
  }
}

NS_INLINE BOOL DERangeIsNextToRange(NSRange range, NSRange cursorRange)
{
  return (range.location + range.length == cursorRange.location);
}

- (void)insertNewline:(id)sender
{
  [super insertNewline:sender];
  // Reset our typing attributes
  self.typingAttributes = _theme.typingAttributes;
}

- (void)_applyHighlightingWithTokens:(std::vector<DECodeEditorSyntaxToken>)tokens
                                text:(NSString *)textWhenParsed
                          inputRange:(NSRange)inputRange
{
  // Since highlighting is delayed by a runloop tick we can get out of sync if the
  // text changes so in those cases we should no-op since we've likely queued up another
  // highlight pass when the text changed.
  if (inputRange.location + inputRange.length > textWhenParsed.length) {
    return;
  }
  const NSRange cursorRange = NSMakeRange(self.selectedRange.location, 0);
  // If our text has changed since this token collection, we can skip it
  NSString *const text = self.textStorage.string;
  if (![text isEqualToString:textWhenParsed]) {
    return;
  }
  // We need to add our inputRange.location as an offset
  const auto offsetRange = [&inputRange](NSRange r) -> NSRange {
    return NSMakeRange(r.location + inputRange.location, r.length);
  };
  // First, apply the default text style to the whole range
  [self.textStorage setAttributes:_theme.typingAttributes range:inputRange];
  // Apply any style tokens
  for (const auto &token : tokens) {
    // If we've scrolled then we can just cancel applying styles here
    if (inputRange.location != _lastHighlightRange.location) {
      return;
    }
    // Skip if we got an invalid range
    if (token.tokenRange.location == NSNotFound || token.tokenRange.length == 0) {
      continue;
    }
    if (token.types.empty()) {
      continue;
    }
    const NSRange tokenRange = offsetRange(token.tokenRange);
    // Special case just 1 semantic type so it's a faster path
    if (token.types.size() == 1) {
      DECodeEditorAttributes *const attributes = DEMapSemanticTypeToTheme(token.types.front(), _theme, nil);
      if (DERangeIsNextToRange(tokenRange, cursorRange)) {
        self.typingAttributes = attributes;
      }
      [self.textStorage addAttributes:attributes range:tokenRange];
    } else {
      // Ok here we need to build up all the types
      NSMutableDictionary<NSAttributedStringKey, id> *const mutableAttributes = [NSMutableDictionary new];
      for (const auto &type : token.types) {
        [mutableAttributes addEntriesFromDictionary:DEMapSemanticTypeToTheme(type, _theme, mutableAttributes)];
      }
      if (DERangeIsNextToRange(tokenRange, cursorRange)) {
        self.typingAttributes = mutableAttributes;
      }
      [self.textStorage addAttributes:mutableAttributes range:tokenRange];
    }
  }
}

#pragma mark - Addons

- (void)configurePlugins:(NSArray<id<DECodeEditorPlugin>> *)plugins
{
  _plugins = plugins;
  [self _withPlugins:^(const id plugin, DECodeEditorView *const blockSelf) {
    [plugin attachToEditorInterface:blockSelf];
  }];
}

- (void)_withPlugins:(void (^)(const id<DECodeEditorPlugin> plugin, DECodeEditorView *const blockSelf))iterator
{
  for (id<DECodeEditorPlugin> plugin in _plugins) {
    DESafeCallBlock(iterator, plugin, self);
  }
}

#pragma mark - DECodeEditorAddonInterface

- (void)setText:(NSString *)text
{
  [self setString:text];
}

- (void)setNeedsSyntaxHighlighting
{
  [self _updateHighlighting:self.textStorage.string force:YES];
}

@end
