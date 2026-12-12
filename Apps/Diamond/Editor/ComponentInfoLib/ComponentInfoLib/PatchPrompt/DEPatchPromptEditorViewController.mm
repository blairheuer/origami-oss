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

#import "DEPatchPromptEditorViewController.h"

#import <AIGenerationCore/DESystemPromptLibrary.h>
#import <AIGenerationProviderLib/DEAIGenerationRequestTarget.h>
#import <ComponentInfoLib/DEJavascriptPromptEditorContentProvider.h>
#import <ComponentInfoLib/DEPatchPromptEditorContentProvider.h>
#import <ComponentInfoLib/DEPatchPromptRequestOutcome.h>
#import <ComponentInfoLib/DEPatchPromptState.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPopupButton.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSMenu+DEAdditions.h>
#import <EditorLib/DEAIGenerationSettings.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEEditorStatusHostView.h>
#import <EditorLib/DESettingsWindowController.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSOperationQueue+DAdditions.h>
#import <Utils/NSTimer+DEWeakTarget.h>
#import <ViewUtils/DEBirdLoadingIndicator.h>
#import <ViewUtils/DECodeEditorDebouncedEditingPlugin.h>
#import <ViewUtils/DECodeEditorView.h>
#import <ViewUtils/DEScrollView.h>
#import <ViewUtils/DETextView.h>

#import "DEPatchPromptEditorAnalyticsSession.h"

static const CGFloat kDEPromptFieldVerticalInset = 8.f;
static const CGFloat kDEPromptFieldMinLines = 2;
static const CGFloat kDELinesBeforeScrolling = 8.f;
// We show less lines here since it can get pretty big with more lines
static const CGFloat kDELinesBeforeScrollingWithCodeEditor = 5.f;
static const CGFloat kDEToolbarHeight = 36.f;
static const CGFloat kDECodeEditorHeight = 212.f;
static const CGFloat kDEErrorPanelHeight = 80.f;
static const CGFloat kDEButtonHeight = 20.f;
static const CGFloat kDEButtonWidth = 36.f;
static const CGFloat kDEToolbarDropdownHeight = 22.f;
static const CGFloat kDEToolbarPromptDropdownWidth = 92.f;
static const CGFloat kDEToolbarModelDropdownWidth = 116.f;
static const CGFloat kDEPopoverTopPadding = 3.f;
static const CGFloat kDEPopoverBottomPadding = 5.f;

// Represents a toolbar with a pair of a lhs and a rhs container for aligning buttons
using _DEToolbar = DPair<DYContainer *, DPair<DYContainer *, DYContainer *> *>;
using _DEButton = DPair<DYPushButton *, DYNode *>;

typedef NS_ENUM(NSUInteger, DEPatchPromptEditorActionState) {
  DEPatchPromptEditorActionStateDisabled,
  DEPatchPromptEditorActionStateLoad,
  DEPatchPromptEditorActionStateCancelLoad,
  DEPatchPromptEditorActionStateRefresh,
};

@interface DEPatchPromptEditorViewController () <NSTextViewDelegate>
// We don't store this since it will be updated by external script updates so we
// grab it on demand as needed which will find it in the current container.
@property (nonatomic, readonly, strong) DEPatchInstance *patchInstance;
@end

@interface NSResponder (DEPreferencesActions)
- (IBAction)showPreferences:(id)sender;
@end

@implementation DEPatchPromptEditorViewController {
  // UI
  DECodeEditorView *_codeEditorView;
  DYContainer *_codeEditorContainer;
  // Inline error panel (e.g. shader compile errors). Hidden unless there's an error.
  DYContainer *_errorContainer;
  NSTextView *_errorTextView;
  BOOL _hasError;
  DETextView *_textView;
  DYNode *_textViewNode;
  _DEToolbar *_toolbar;
  _DEButton *_toggleCodeEditorButtonNode;
  DYPopupButton *_systemPromptDropdown;
  DYPopupButton *_modelDropdown;
  // This can be many states, either a generate or cancel or refresh button depending on
  // if we have a generated patch or not
  _DEButton *_actionButtonNode;
  _DEButton *_resetButton;
  DEBirdLoadingIndicator *_loadingIndicator;

  // View state
  CGSize _singleLineSize;
  CGFloat _promptFieldHeight;
  BOOL _editable;
  DEPatchPromptEditorActionState _actionState;
  BOOL _isCodeEditorExpanded;
  BOOL _isLoadingPrompt;

  // Content (the per-content-type behavior: Javascript, shader, …)
  id<DEPatchPromptEditorContentProvider> _contentProvider;

  // Model state
  NSString *_originalPrompt;
  // This should always be the prompt we show in the prompt field
  // It may be the same as _originalPrompt or it could be the last edit
  NSString *_lastPrompt;
  // The default/boilerplate source, used to detect customization and to reset.
  // nil when the content type has no resettable default.
  NSString *_defaultSourceTemplate;
  // We can cache this, since we are the ones who update this
  DEPatchPromptState *_cachedPromptState;
  // We don't cache the patch, just the identifier since script updates
  // will cause the instance to update underneath us
  DEIdentifier _patchIdentifier;

  // Analytics
  DEPatchPromptEditorAnalyticsSession *_analyticsSession;
  DEPatchPromptEditorRequestType _lastRequestType;
}
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

#pragma mark - Static Helpers

NS_INLINE NSDictionary<NSAttributedStringKey, id> *PromptFieldAttributes(BOOL placeholder)
{
  NSMutableParagraphStyle *const paragraphStyle = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
  if (placeholder) {
    paragraphStyle.lineBreakMode = NSLineBreakByWordWrapping;
  }
  return @ {
    NSFontAttributeName : [NSFont systemFontOfSize:NSFont.systemFontSize],
    NSForegroundColorAttributeName : placeholder ? NSColor.placeholderTextColor : NSColor.textColor,
    NSParagraphStyleAttributeName : paragraphStyle
  };
}

NS_INLINE _DEToolbar *MakeToolbar()
{
  DYContainer *const toolbarNode = [DYContainer newWithView:[DYView new]];
  toolbarNode.direction = DYContainerDirectionHorizontal;
  toolbarNode.alignment = DYAlignmentLeft;
  toolbarNode.horizontalSpacing = [DYSpacing Between];
  toolbarNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEToolbarHeight]];

  DYContainer *const lhsContainer = [DYContainer newWithView:[DYView new]];
  lhsContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  lhsContainer.direction = DYContainerDirectionHorizontal;
  lhsContainer.alignment = DYAlignmentLeft;
  lhsContainer.margins = [DYEdgeInsets Horizontal:4];
  [toolbarNode addChild:lhsContainer];

  DYContainer *const rhsContainer = [DYContainer newWithView:[DYView new]];
  rhsContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  rhsContainer.direction = DYContainerDirectionHorizontal;
  rhsContainer.alignment = DYAlignmentLeft;
  rhsContainer.margins = [DYEdgeInsets Horizontal:4];
  [toolbarNode addChild:rhsContainer];
  return [DPair newWithFirst:toolbarNode second:[DPair newWithFirst:lhsContainer second:rhsContainer]];
}

NS_INLINE NSImage *GetSymbol(NSString *name, NSString *description)
{
  return [NSImage imageWithSystemSymbolName:name accessibilityDescription:description] ?: [NSImage new];
}

NS_INLINE _DEButton *
MakeButton(NSImage *symbol, id target, SEL selector, NSString *_Nullable tooltip, BOOL isInline, BOOL isDisclosure)
{
  DYPushButton *const button = (isDisclosure || symbol == nil)
    ? [DYPushButton buttonWithTitle:@"" target:target action:selector]
    : [DYPushButton buttonWithImage:symbol target:target action:selector];
  if (isInline) {
    button.bezelStyle = NSBezelStyleInline;
    button.bordered = NO;
  } else {
    button.bezelStyle = NSBezelStylePush;
  }
  if (isDisclosure) {
    button.bezelStyle = NSBezelStylePushDisclosure;
    [button setButtonType:NSButtonTypePushOnPushOff];
  }
  if (tooltip.length > 0) {
    button.toolTip = tooltip;
  }
  button.font = [NSFont systemFontOfSize:NSFont.systemFontSize weight:NSFontWeightHeavy];
  DYNode *buttonNode = [[DYNode alloc] initWithView:button];
  buttonNode.size = [DYSize W:[DYDimension.Auto withMinValue:kDEButtonWidth] H:[DYDimension Fixed:kDEButtonHeight]];
  return [DPair newWithFirst:button second:buttonNode];
}

NS_INLINE DYNode *MakePopupButtonNode(DYPopupButton *button, CGFloat width)
{
  button.autoenablesItems = NO;
  button.controlSize = NSControlSizeSmall;
  button.pullsDown = YES;
  button.cell.lineBreakMode = NSLineBreakByTruncatingTail;
  DYNode *buttonNode = [[DYNode alloc] initWithView:button];
  buttonNode.size = [DYSize W:[DYDimension Fixed:width] H:[DYDimension Fixed:kDEToolbarDropdownHeight]];
  return buttonNode;
}

NS_INLINE NSString *TrimmedString(NSString *s)
{
  return [s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

NS_INLINE BOOL IsSamePrompt(NSString *p1, NSString *p2)
{
  p1 = TrimmedString(p1);
  p2 = TrimmedString(p2);
  // This catches cases where one of the inputs may be nil and the other may be an empty instance
  if (p1.length == 0 && p2.length == 0) {
    return YES;
  }
  return [p1 isEqualToString:p2];
}

NS_INLINE NSString *LastPrompt(DEPatchPromptState *const prompt)
{
  return prompt.additionalEdits.lastObject ?: prompt.originalPrompt;
}

NS_INLINE NSMenuItem *MakeMenuItem(NSString *title, id target, SEL action, id _Nullable representedObject)
{
  NSMenuItem *const item = [NSMenuItem new];
  item.title = title;
  item.target = target;
  item.action = action;
  item.representedObject = representedObject;
  return item;
}

#pragma mark - Analytics Helpers

NS_INLINE DEPatchPromptEditorState EditorStateForPrompt(NSString *prompt)
{
  return TrimmedString(prompt).length > 0 ? DEPatchPromptEditorStateEdit : DEPatchPromptEditorStateNew;
}

#pragma mark - DEPatchPromptEditorViewController

- (instancetype)initWithPatchInstance:(DEPatchInstance *)instance
                      contentProvider:(id<DEPatchPromptEditorContentProvider>)contentProvider
                             editable:(BOOL)editable
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _editable = editable;
  _patchIdentifier = instance.identifier;
  _contentProvider = contentProvider;
  // The 16 here is a little arbitrary but it gives us an initial layout until we confirm
  // what the height of a single line is with the right font and attributes
  _promptFieldHeight = (kDEPromptFieldMinLines * 16.f) + (kDEPromptFieldVerticalInset * 2);
  // Set our initial size
  _isCodeEditorExpanded = [contentProvider loadPromptStateForInstance:instance].codeEditorExpanded;
  self.preferredContentSize = [self popoverSizeForShowingCodeEditor:_isCodeEditorExpanded];
  return self;
}

- (instancetype)initWithJavaScriptPatchInstance:(DEPatchInstance *)instance
                                    libraryInfo:(DEPatchLibraryInfo *)libraryInfo
                                  openJSConsole:(void (^)(void))openJSConsole
                                       editable:(BOOL)editable
{
  return
    [self initWithPatchInstance:instance
                contentProvider:[[DEJavascriptPromptEditorContentProvider alloc] initWithOpenJSConsole:openJSConsole]
                       editable:editable];
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  DEReportMustFixIfNil(_editorInterface, @"Expected to have an editor interface before setup");
  // Give the content provider access to the editor before anything touches the model.
  [_contentProvider configureWithEditor:_editor editorInterface:_editorInterface];
  // Setup our analytics session (nil disables analytics for this content type).
  _analyticsSession = [_contentProvider makeAnalyticsSessionForInstance:self.patchInstance
                                                        editorInterface:_editorInterface];

  // We do this so the toolbar and prompt field look the same,
  // but we can't use windowBackgroundColor since the contrast with that
  // and textPlaceholderColor is not enough for proper accessibility.
  // The toolbar only contains buttons that contrast fine
  self.backgroundColor = NSColor.textBackgroundColor;
  self.root.identifier = NSStringFromClass(self.class);
  self.root.direction = DYContainerDirectionVertical;

  // Contains our prompt field + code editor (which can be collapsed)
  DYContainer *const editorContainer = [DYContainer newWithView:[DYView new]];
  editorContainer.direction = DYContainerDirectionVertical;
  editorContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  editorContainer.paddings = [DYEdgeInsets T:kDEPopoverTopPadding R:0 B:kDEPopoverBottomPadding L:0];
  [self.root addChild:editorContainer];

  // Prompt editor
  _textView = [[DETextView alloc] initWithFrame:CGRectZero];
  _textView.textContainer.heightTracksTextView = NO;
  _textView.textContainer.widthTracksTextView = YES;
  _textView.verticallyResizable = YES;
  _textView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _textView.textContainerInset = {10, kDEPromptFieldVerticalInset};
  _textView.richText = NO;
  _textView.typingAttributes = PromptFieldAttributes(NO);
  _textView.delegate = self;
  _textView.automaticDataDetectionEnabled = NO;
  _textView.automaticLinkDetectionEnabled = NO;
  _textView.automaticQuoteSubstitutionEnabled = NO;
  _textView.automaticTextCompletionEnabled = NO;
  _textView.automaticDashSubstitutionEnabled = NO;
  // Configure our scroll view and node
  NSScrollView *promptScrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  promptScrollView.hasVerticalScroller = YES;
  // This gets enabled after we grow to a certain fixed height
  promptScrollView.verticalScroller.enabled = NO;
  promptScrollView.hasHorizontalScroller = NO;
  promptScrollView.documentView = _textView;
  promptScrollView.drawsBackground = NO;
  _textViewNode = [DYNode newWithView:(id<DYViewProtocol>)promptScrollView];
  _textViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:_promptFieldHeight]];
  [editorContainer addChild:_textViewNode];

  // Toolbar between prompt and code editor
  _toolbar = MakeToolbar();
  [editorContainer addChild:_toolbar.first];

  // Code editor container
  _codeEditorContainer = [DYContainer newWithView:[DYView new]];
  _codeEditorContainer.direction = DYContainerDirectionVertical;
  _codeEditorContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDECodeEditorHeight]];
  [editorContainer addChild:_codeEditorContainer];
  // Code editor (the language/theme come from the content provider)
  _codeEditorView = [_contentProvider newCodeEditorView];
  _codeEditorView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  // Configure our debounced editing notification addon
  auto __weak weakSelf = self;
  DECodeEditorDebouncedEditingPlugin *const debouncePlugin =
    [[DECodeEditorDebouncedEditingPlugin alloc] initWithDebounceDelay:[_contentProvider manualEditingDebounceDelay]
                                                             onEdited:^(NSString *const text) {
                                                               [weakSelf _updateSourceFromManualEditing:text];
                                                             }];
  [_codeEditorView configurePlugins:@[ debouncePlugin ]];
  DEScrollView *scrollView = [[DEScrollView alloc] initWithFrame:CGRectZero];
  scrollView.drawsBackground = NO;
  scrollView.hasVerticalScroller = YES;
  scrollView.hasHorizontalScroller = NO;
  scrollView.documentView = _codeEditorView;
  DYNode *const codeEditorNode = [DYNode newWithView:(id<DYViewProtocol>)scrollView];
  codeEditorNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_codeEditorContainer addChild:codeEditorNode];
  _codeEditorContainer.enable = _isCodeEditorExpanded;

  // Inline error panel below the code editor (e.g. shader compile errors). Hidden
  // until -_setErrorMessage: reports one; never shown for content that has no
  // inline errors (the provider returns nil from -applySource:forInstance:).
  DYView *const errorBackground = [DYView new];
  errorBackground.wantsLayer = YES;
  errorBackground.layer.backgroundColor = [[NSColor colorWithRed:0.15 green:0.05 blue:0.05 alpha:1.0] CGColor];
  _errorContainer = [DYContainer newWithView:errorBackground];
  _errorContainer.direction = DYContainerDirectionVertical;
  _errorContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEErrorPanelHeight]];
  _errorTextView = [[NSTextView alloc] initWithFrame:CGRectZero];
  _errorTextView.editable = NO;
  _errorTextView.selectable = YES;
  _errorTextView.drawsBackground = NO;
  _errorTextView.textColor = [NSColor colorWithRed:1.0 green:0.4 blue:0.4 alpha:1.0];
  _errorTextView.font = [NSFont monospacedSystemFontOfSize:11.0 weight:NSFontWeightRegular];
  _errorTextView.textContainerInset = NSMakeSize(8.0, 4.0);
  NSScrollView *const errorScrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  errorScrollView.drawsBackground = NO;
  errorScrollView.hasVerticalScroller = YES;
  errorScrollView.hasHorizontalScroller = NO;
  errorScrollView.documentView = _errorTextView;
  DYNode *const errorNode = [DYNode newWithView:(id<DYViewProtocol>)errorScrollView];
  errorNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_errorContainer addChild:errorNode];
  _errorContainer.enable = NO;
  [editorContainer addChild:_errorContainer];

  _toggleCodeEditorButtonNode = MakeButton(GetSymbol(@"chevron.up", @"Expand icon"),
                                           self,
                                           @selector(_toggleCodeEditor:),
                                           NSLocalizedString(@"Show Code Editor", @"code editor toggle button"),
                                           NO,
                                           YES);

  // Buttons
  [_toolbar.second.first addChild:_toggleCodeEditorButtonNode.second];

  _systemPromptDropdown = [DYPopupButton new];
  _systemPromptDropdown.toolTip =
    NSLocalizedString(@"Select the system prompt used for generation", @"System prompt dropdown tooltip");
  DYNode *const systemPromptDropdownNode = MakePopupButtonNode(_systemPromptDropdown, kDEToolbarPromptDropdownWidth);
  [systemPromptDropdownNode setMargins:[DYEdgeInsets T:0 R:2 B:0 L:2]];
  [_toolbar.second.first addChild:systemPromptDropdownNode];

  _modelDropdown = [DYPopupButton new];
  _modelDropdown.toolTip = NSLocalizedString(@"Select the active AI generation model", @"AI model dropdown tooltip");
  DYNode *const modelDropdownNode = MakePopupButtonNode(_modelDropdown, kDEToolbarModelDropdownWidth);
  [modelDropdownNode setMargins:[DYEdgeInsets T:0 R:2 B:0 L:2]];
  [_toolbar.second.first addChild:modelDropdownNode];

  _DEButton *const moreButtonNode =
    MakeButton(GetSymbol(@"ellipsis", @"More Icon"),
               self,
               @selector(_moreClicked:),
               NSLocalizedString(@"Show More Options", @"More options dropdown tooltip"),
               YES,
               NO);
  [moreButtonNode.second setMargins:[DYEdgeInsets T:0 R:0 B:0 L:2]];
  [_toolbar.second.first addChild:moreButtonNode.second];

  _resetButton = MakeButton(GetSymbol(@"trash", @"Reset to default script"),
                            self,
                            @selector(_resetToDefaultScript:),
                            NSLocalizedString(@"Reset to default JavaScript", @"Reset script tooltip"),
                            YES,
                            NO);
  [_toolbar.second.second addChild:_resetButton.second];

  // Action button
  _actionButtonNode = MakeButton(
    nil, self, @selector(_actionButtonClicked:), NSLocalizedString(@"Refresh", @"Refresh tooltip label"), NO, NO);
  [_toolbar.second.second addChild:_actionButtonNode.second];
  [_actionButtonNode.second setMargins:[DYEdgeInsets T:0 R:6 B:0 L:5]];

  // Loading indicator
  _loadingIndicator = [DEBirdLoadingIndicator new];
  [_loadingIndicator animateToTintColor:NSColor.systemIndigoColor duration:0];
  [self.root addChild:_loadingIndicator.layoutNode];

  // Configure our buttons for the default state
  [self _configureCodeEditorExpanded:_isCodeEditorExpanded];
  [self _reloadToolbarDropdowns];

  // Load content via the content provider
  DEPatchInstance *const instance = self.patchInstance;
  [_codeEditorView setString:[_contentProvider loadCurrentSourceForInstance:instance] ?: @""];

  // Load the default source so we can compare to see if this has been modified
  _defaultSourceTemplate = [_contentProvider defaultSourceTemplate];

  // See if we have a prompt in our editor data
  DEPatchPromptState *const prompt = [_contentProvider loadPromptStateForInstance:instance];
  // We use this for analytics so make sure we set it here when we first load the prompt from editorData
  _cachedPromptState = prompt;
  NSString *const currentPrompt = prompt.originalPrompt;
  if ([self _hasCustomScript]) {
    _originalPrompt = currentPrompt;
    _lastPrompt = LastPrompt(prompt);
    _textView.string = _lastPrompt ?: @"";
    [_textView selectAll:self];
  }

  if (prompt.unsubmittedPrompt.length > 0) {
    _textView.string = prompt.unsubmittedPrompt;
  }

  [self _updatePlaceholderText];

  // We call this last since it can rely on state that we setup in this method
  [self _setActionState:[self _determineActionState] force:YES];

  // Finally, set our editable state of some controls up front
  _textView.editable = _editable;
  _codeEditorView.editable = _editable;
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  [self _reloadToolbarDropdowns];
  [_textView.window makeFirstResponder:_textView];
  [_analyticsSession logEditorOpened:EditorStateForPrompt(_originalPrompt) currentPrompt:_cachedPromptState];

  // Check for any results that completed while the popover was closed
  DEPatchInstance *const patchInstance = self.patchInstance;
  if (!patchInstance) {
    return;
  }
  DEPatchPromptRequestOutcome *const pendingOutcome = [_contentProvider consumePendingOutcomeForInstance:patchInstance];
  if (pendingOutcome) {
    [self _handleRequestOutcome:pendingOutcome];
  } else if ([_contentProvider hasActiveRequestForInstance:patchInstance]) {
    // There's an in-flight request — show loading and register as observer
    [self _setLoading:YES];
    auto __weak weakSelf = self;
    [_contentProvider observeRequestForInstance:patchInstance
                                     completion:^(DEPatchPromptRequestOutcome *outcome) {
                                       [weakSelf _handleRequestOutcome:outcome];
                                     }];
  }
}

- (void)viewWillDisappear
{
  [super viewWillDisappear];
  // Unsubscribe from the request manager without cancelling in-flight requests
  DEPatchInstance *const patchInstance = self.patchInstance;
  if (!patchInstance) {
    return;
  }
  [_contentProvider removeObserverForInstance:patchInstance];

  // Save our unsubmitted prompt state
  DEPatchPromptState *const saved =
    [[DEPatchPromptState alloc] initWithUnsubmittedPrompt:_textView.string
                                           originalPrompt:_cachedPromptState.originalPrompt ?: @""
                                          additionalEdits:_cachedPromptState.additionalEdits ?: @[]
                                               lastRating:_cachedPromptState.lastRating
                                       codeEditorExpanded:_isCodeEditorExpanded];
  [_contentProvider storePromptState:saved forInstance:patchInstance];
}

- (void)viewDidDisappear
{
  [super viewDidDisappear];
  [_analyticsSession logEditorClosed:EditorStateForPrompt(_originalPrompt) currentPrompt:_cachedPromptState];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  [self _updatePromptFieldSize];
}

- (DEPatchInstance *)patchInstance
{
  DEInsertionModel *const im = [_editor currentContainerInsertionModel];
  return [im.patch.patchGraph findPatchWithIdentifier:_patchIdentifier];
}

- (BOOL)_hasCustomScript
{
  if (!_defaultSourceTemplate) {
    return _codeEditorView.string.length > 0;
  }
  return ![_codeEditorView.string isEqualToString:_defaultSourceTemplate];
}

- (void)_updatePlaceholderText
{
  NSString *const message = [self _hasCustomScript]
    ? NSLocalizedString(@"Make edits to this patch with a prompt.", @"Javascript prompt field editing placeholder")
    : NSLocalizedString(@"What should this patch do? Describe its inputs and outputs.",
                        @"Javascript prompt field placeholder");
  _textView.de_placeholderString = [[NSAttributedString alloc] initWithString:message
                                                                   attributes:PromptFieldAttributes(YES)];
}

#pragma mark - Sizing and Layout

- (CGSize)popoverSizeForShowingCodeEditor:(BOOL)showingCodeEditor
{
  CGFloat height = kDEToolbarHeight + _promptFieldHeight + (kDEPopoverTopPadding + kDEPopoverBottomPadding);
  if (showingCodeEditor) {
    height += kDECodeEditorHeight;
  }
  if (_hasError) {
    height += kDEErrorPanelHeight;
  }
  const CGFloat width = (showingCodeEditor || _hasError) ? 500.f : 400.f;
  return {width, height};
}

- (void)_setErrorMessage:(nullable NSString *)message
{
  const BOOL hasError = message.length > 0;
  _errorTextView.string = message ?: @"";
  if (hasError == _hasError) {
    return;
  }
  _hasError = hasError;
  _errorContainer.enable = hasError;
  // Reveal the code editor when an error appears so the source and the errors are
  // visible together.
  if (hasError && !_isCodeEditorExpanded) {
    _isCodeEditorExpanded = YES;
    [self _configureCodeEditorExpanded:YES];
  }
  self.preferredContentSize = [self popoverSizeForShowingCodeEditor:_isCodeEditorExpanded];
  [self.root layoutIfNeeded];
}

- (void)_updatePromptFieldSize
{
  [self.root layoutIfNeeded];
  // Helper to measure strings
  NSString *const text = _textView.string;
  NSFont *font = _textView.font;
  NSTextContainer *const container = _textView.textContainer;
  // This is flagged as nullable but it should never be nil
  if (!container) {
    DEReportWarning(@"Invalid text container for measuring, skipping");
    return;
  }
  const CGRect layoutSize = [_textView.layoutManager boundingRectForGlyphRange:NSMakeRange(0, text.length)
                                                               inTextContainer:container];
  CGFloat width = layoutSize.size.width;
  const auto measureString = [&font, &width](NSString *string) {
    return [string boundingRectWithSize:{width, CGFLOAT_MAX}
                                options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                             attributes:@{NSFontAttributeName : font}]
      .size;
  };
  // Calculate the height so we can adjust the prompt field a little to fit extra
  // We cache this to know how many lines from the total height
  if (CGSizeEqualToSize(_singleLineSize, CGSizeZero)) {
    _singleLineSize = measureString(@"");
  }
  const CGSize multiLineSize = measureString(text);
  const CGFloat lineHeight = _singleLineSize.height;
  NSUInteger lines = multiLineSize.height / lineHeight;
  const CGFloat maxLines = _isCodeEditorExpanded ? kDELinesBeforeScrollingWithCodeEditor : kDELinesBeforeScrolling;
  _textView.enclosingScrollView.verticalScroller.enabled = lines > maxLines;
  // Here we clamp between our min lines and our max lines and multiply by line height
  _promptFieldHeight = MAX(kDEPromptFieldMinLines * lineHeight, MIN(maxLines * lineHeight, lines * lineHeight));
  // Add vertical padding here too to account for text inset
  _promptFieldHeight += (kDEPromptFieldVerticalInset * 2);
  _textViewNode.size = [DYSize W:_textViewNode.size.width H:[DYDimension Fixed:_promptFieldHeight]];
  self.preferredContentSize = [self popoverSizeForShowingCodeEditor:_isCodeEditorExpanded];
}

#pragma mark - Current UI State

- (DEPatchPromptEditorActionState)_determineActionState
{
  // Easiest case, if we're loading, show a cancel load button
  if (_isLoadingPrompt) {
    return DEPatchPromptEditorActionStateCancelLoad;
  }
  // If we don't have a last prompt, then if the text view string is not empty
  // we show the action button as creating a new patch (sparkle icon and default button)
  // If we *do* have a last prompt, then if the text view string is empty we show the refresh button
  // if it's not empty we show the sparkle button since we know that we had a prompt but we're now making a new prompt
  const BOOL textViewIsEmpty = TrimmedString(_textView.string).length == 0;
  if (!_lastPrompt) {
    if (textViewIsEmpty) {
      return DEPatchPromptEditorActionStateDisabled;
    }
  } else {
    NSString *const lastPromptForInstance = LastPrompt(_cachedPromptState);
    // Show refresh if our placeholder is the last prompt and the prompt field is empty
    // OR if we have a prompt in the text field that == our last prompt we should show a refresh vs a create button
    if ((textViewIsEmpty && IsSamePrompt(lastPromptForInstance, _lastPrompt)) ||
        (!textViewIsEmpty && IsSamePrompt(_textView.string, _lastPrompt))) {
      return DEPatchPromptEditorActionStateRefresh;
    }
  }
  // Default to load
  return DEPatchPromptEditorActionStateLoad;
}

- (void)_setActionState:(DEPatchPromptEditorActionState)state force:(BOOL)force
{
  if (!force) {
    DSetterReturnIfSameValue(_actionState, state);
  }
  _actionState = state;
  [self _configureButtonsForActionState:state];
}

- (void)_configureButtonsForActionState:(DEPatchPromptEditorActionState)state
{
  if (state == DEPatchPromptEditorActionStateDisabled || state == DEPatchPromptEditorActionStateLoad) {
    [_actionButtonNode.first setKeyEquivalent:@"\r"];
    [_actionButtonNode.first setImage:GetSymbol(@"sparkles", @"Load prompt")];
    // Set the tooltip
    if ([self _hasCustomScript]) {
      [_actionButtonNode.first
        setToolTip:NSLocalizedString(@"Edit the current patch based on the prompt", @"Edit prompt tooltip")];
    } else {
      [_actionButtonNode.first
        setToolTip:NSLocalizedString(@"Create a patch from this prompt", @"Load prompt tooltip")];
    }
  } else if (state == DEPatchPromptEditorActionStateCancelLoad) {
    [_actionButtonNode.first setKeyEquivalent:@""];
    [_actionButtonNode.first setImage:GetSymbol(@"xmark.octagon.fill", @"Stop loading")];
    [_actionButtonNode.first setToolTip:NSLocalizedString(@"Cancel generation", @"Cancel loading tooltip")];
  } else if (state == DEPatchPromptEditorActionStateRefresh) {
    [_actionButtonNode.first setKeyEquivalent:@"\r"];
    [_actionButtonNode.first setImage:GetSymbol(@"arrow.counterclockwise", @"Reload prompt")];
    [_actionButtonNode.first setToolTip:NSLocalizedString(@"Re-generate", @"Refresh patch from prompt")];
  }
  _actionButtonNode.first.enabled = _editable && state != DEPatchPromptEditorActionStateDisabled;
  _resetButton.first.enabled = _editable && [self _hasCustomScript];
}

- (void)_configureCodeEditorExpanded:(BOOL)expanded
{
  _codeEditorContainer.enable = expanded;
  if (expanded) {
    _toggleCodeEditorButtonNode.first.state = NSControlStateValueOff;
    [_toggleCodeEditorButtonNode.first setToolTip:NSLocalizedString(@"Hide Code Editor", @"code editor toggle button")];
  } else {
    _toggleCodeEditorButtonNode.first.state = NSControlStateValueOn;
    [_toggleCodeEditorButtonNode.first setToolTip:NSLocalizedString(@"Show Code Editor", @"code editor toggle button")];
  }
}

#pragma mark - Loading

- (void)_setLoading:(BOOL)isLoading
{
  DSetterReturnIfSameValue(_isLoadingPrompt, isLoading);
  [(DEScrollView *)_codeEditorView.enclosingScrollView setScrollEnabled:!isLoading];
  _textView.editable = !isLoading;
  _textView.selectable = !isLoading;
  _textView.textColor = isLoading ? NSColor.disabledControlTextColor : NSColor.textColor;
  _codeEditorView.editable = !isLoading;
  _codeEditorView.selectable = !isLoading;
  _codeEditorView.alphaValue = isLoading ? 0.2 : 1.0;
  _systemPromptDropdown.enabled = !isLoading;
  _modelDropdown.enabled = !isLoading;
  // Show a loading indicator if needed
  _isLoadingPrompt = isLoading;
  [self _setActionState:[self _determineActionState] force:NO];
  _loadingIndicator.loading = isLoading;
  if (isLoading) {
    // Reset selection when we load so the text renders in the right color
    [_textView setSelectedRange:NSMakeRange(0, 0)];
  }
}

- (void)_loadPatchFromPrompt:(NSString *)prompt
{
  // Don't load if our prompt is empty
  if ([prompt stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0) {
    return;
  }
  [self _setLoading:YES];
  // Delegate to the persistent request manager via the content provider
  DEPatchInstance *const patchInstance = self.patchInstance;
  if (!patchInstance) {
    return;
  }
  auto __weak weakSelf = self;
  [_contentProvider submitGenerationForInstance:patchInstance
                                         prompt:prompt
                                     completion:^(DEPatchPromptRequestOutcome *outcome) {
                                       [weakSelf _handleRequestOutcome:outcome];
                                     }];
}

- (void)_editPatchWithEditPrompt:(NSString *)editPrompt
{
  // Don't load if our prompt is empty
  if ([editPrompt stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length == 0) {
    return;
  }
  [self _setLoading:YES];
  // Delegate to the persistent request manager via the content provider
  DEPatchInstance *const patchInstance = self.patchInstance;
  if (!patchInstance) {
    return;
  }
  auto __weak weakSelf = self;
  [_contentProvider submitEditForInstance:patchInstance
                               editPrompt:editPrompt
                            currentSource:_codeEditorView.string
                               completion:^(DEPatchPromptRequestOutcome *outcome) {
                                 [weakSelf _handleRequestOutcome:outcome];
                               }];
}

- (void)_handleRequestOutcome:(DEPatchPromptRequestOutcome *)outcome
{
  if (outcome.requestTarget != nil) {
    [[DEAIGenerationSettings sharedSettings] selectRequestTarget:outcome.requestTarget];
    [self _reloadModelDropdown];
  }
  [self _handleNetworkResponseWithPrompt:outcome.prompt
                            resultSource:outcome.resultSource
                                   title:outcome.title
                                   error:outcome.error
                                  edited:outcome.edited];
}

- (void)_handleNetworkResponseWithPrompt:(NSString *)prompt
                            resultSource:(nullable NSString *)resultSource
                                   title:(nullable NSString *)title
                                   error:(nullable NSError *)error
                                  edited:(BOOL)edited
{
  // Build the new prompt state once; it drives analytics, source decoration, and persistence.
  // We reset our unsubmitted prompt here since we've successfully submitted.
  DEPatchPromptState *const newState = [self _promptStateWithUnsubmitted:@"" prompt:prompt isEdit:edited];
  [_analyticsSession logRequestedFinishedWithPrompt:newState
                                       codeResponse:resultSource
                                              error:error.localizedDescription
                                        requestType:_lastRequestType];

  [self _setLoading:NO];
  if (error) {
    NSAlert *a = [NSAlert new];
    a.messageText = error.localizedDescription;
    [a runModal];
    return;
  }
  if (!edited) {
    _originalPrompt = prompt;
  }
  _lastPrompt = [prompt copy];

  // The content provider decorates the source (e.g. JS adds a provenance header).
  NSString *const finalSource = [_contentProvider decorateGeneratedSource:resultSource ?: @"" promptState:newState];
  _codeEditorView.string = finalSource;

  DEPatchInstance *const patchInstance = self.patchInstance;
  [_editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupInternalJSUpdate];
  [self _persistPromptState:newState forInstance:patchInstance];
  NSString *const applyError = [_contentProvider applySource:finalSource forInstance:patchInstance];
  [_editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupInternalJSUpdate];
  [self _setErrorMessage:applyError];
  // Auto-rename the patch if the LLM provided a title (only on initial creation, not edits)
  if (!edited && title.length > 0) {
    [self _updatePatch:^DEPatchInstance *(DEPatchInstance *current) {
      return [current modelByChangingName:title];
    }];
  }
  [self _setActionState:[self _determineActionState] force:NO];
  if ([self _hasCustomScript]) {
    [_textView selectAll:self];
  }
  [self _updatePlaceholderText];
}

#pragma mark - Mutations

- (void)_updateSourceFromManualEditing:(NSString *)newSource
{
  [self _setErrorMessage:[_contentProvider applySource:newSource forInstance:self.patchInstance]];
  [self _updatePlaceholderText];
  [self _configureButtonsForActionState:[self _determineActionState]];
}

- (DEPatchPromptState *)_promptStateWithUnsubmitted:(NSString *)unsubmittedPrompt
                                             prompt:(NSString *)prompt
                                             isEdit:(BOOL)isEdit
{
  if (!isEdit) {
    return [[DEPatchPromptState alloc] initWithUnsubmittedPrompt:unsubmittedPrompt
                                                  originalPrompt:prompt
                                                 additionalEdits:@[]
                                                      lastRating:0
                                              codeEditorExpanded:_isCodeEditorExpanded];
  }
  return [[DEPatchPromptState alloc]
    initWithUnsubmittedPrompt:unsubmittedPrompt
               originalPrompt:_cachedPromptState.originalPrompt ?: @""
              additionalEdits:[_cachedPromptState.additionalEdits ?: @[] arrayByAddingObject:prompt]
                   lastRating:0
           codeEditorExpanded:_isCodeEditorExpanded];
}

- (void)_persistPromptState:(DEPatchPromptState *)state forInstance:(DEPatchInstance *)instance
{
  // Cache the state so we don't need to look up the patch instance all the time.
  _cachedPromptState = state;
  [_contentProvider storePromptState:state forInstance:instance];
}

- (void)_updatePatch:(DEPatchInstance *(NS_NOESCAPE ^)(DEPatchInstance *current))mutateBlock
{
  if (!mutateBlock) {
    DEReportMustFix(@"Expected a valid patch mutation function");
    return;
  }
  DEReportMustFixIfNotMainThread();
  DEInsertionModel *im = [_editor currentContainerInsertionModel];
  DEPatchInstance *const current = self.patchInstance;
  DEPatchInstance *const updated = mutateBlock(current);
  im = [im insertionModelWithPatch:[im.patch modelWithUpdate:updated]];
  [_editor insertInsertionModel:im];
}

#pragma mark - NSTextViewDelegate

- (void)textDidChange:(NSNotification *)notification
{
  [self _updatePromptFieldSize];
  [self _setActionState:[self _determineActionState] force:NO];
}

- (BOOL)textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  const NSUInteger flags = NSApp.currentEvent.modifierFlags;
  const BOOL shiftPressed = (flags & NSEventModifierFlagShift) == NSEventModifierFlagShift;
  // This will prevent new line but option+enter can still be used
  if (commandSelector == @selector(insertNewline:) && !shiftPressed) {
    // If we're not enabled, then beep to indicate we can't load content here
    if (_actionState == DEPatchPromptEditorActionStateDisabled) {
      NSBeep();
      return YES;
    }
    if (_actionState == DEPatchPromptEditorActionStateLoad || _actionState == DEPatchPromptEditorActionStateRefresh) {
      // For consistency, we just fake that we clicked the button
      [self _actionButtonClicked:_actionButtonNode.first];
      return YES;
    }
  }
  return NO;
}

#pragma mark - Events

- (void)_resetToDefaultScript:(id)sender
{
  NSString *const defaultSource = _defaultSourceTemplate ?: @"";
  _codeEditorView.string = defaultSource;
  [self _setErrorMessage:[_contentProvider applySource:defaultSource forInstance:self.patchInstance]];
  _cachedPromptState = nil;
  _lastPrompt = nil;
  _originalPrompt = nil;
  _textView.string = @"";
  [self _updatePlaceholderText];
  [self _setActionState:[self _determineActionState] force:YES];
}

- (void)_toggleCodeEditor:(id)sender
{
  _isCodeEditorExpanded = !_isCodeEditorExpanded;
  CGSize newSize = [self popoverSizeForShowingCodeEditor:_isCodeEditorExpanded];
  [self _configureCodeEditorExpanded:_isCodeEditorExpanded];
  [self->_codeEditorView setNeedsDisplay:YES];
  self.preferredContentSize = newSize;
  [self _updatePromptFieldSize];
  [_analyticsSession logCodeEditorExpanded:_isCodeEditorExpanded];
}

- (void)_actionButtonClicked:(id)sender
{
  // This button can do different things depending on our action state
  switch (_actionState) {
    case DEPatchPromptEditorActionStateRefresh:
    case DEPatchPromptEditorActionStateLoad: {
      DEReportMustFixIf([_contentProvider hasActiveRequestForInstance:self.patchInstance],
                        @"Expected to have no active request when triggering a load");
      NSString *const trimmedPrompt = TrimmedString(_textView.string);
      NSString *const prompt = trimmedPrompt.length > 0 ? trimmedPrompt : _lastPrompt;
      // See if we should edit or create a new prompt
      BOOL editing = [self _hasCustomScript];
      BOOL refreshing = _actionState == DEPatchPromptEditorActionStateRefresh;
      // If we're refreshing but have no edits yet we always want to treat this like a load, not an edit
      if (refreshing && _cachedPromptState.additionalEdits.count == 0) {
        editing = NO;
      }
      const auto getRequestType = [&refreshing](DEPatchPromptEditorRequestType desired) {
        return refreshing ? DEPatchPromptEditorRequestTypeRefresh : desired;
      };
      if (editing) {
        _lastRequestType = getRequestType(DEPatchPromptEditorRequestTypeEdit);
        [self _editPatchWithEditPrompt:prompt];
      } else {
        _lastRequestType = getRequestType(DEPatchPromptEditorRequestTypeNew);
        [self _loadPatchFromPrompt:prompt];
      }
      // Log analytics for this request
      if (refreshing) {
        [_analyticsSession logRequestedRefresh:_cachedPromptState];
      } else {
        if (editing) {
          [_analyticsSession logRequestedPromptEdit:prompt existingPrompt:_cachedPromptState];
        } else {
          [_analyticsSession logRequestedPrompt:prompt];
        }
      }
      return;
    }
    case DEPatchPromptEditorActionStateCancelLoad: {
      DEPatchInstance *const patchInstance = self.patchInstance;
      if (patchInstance) {
        [_contentProvider cancelRequestForInstance:patchInstance];
      }
      [self _setLoading:NO];
      [_analyticsSession logRequestCancelled:_lastRequestType];
      return;
    }
    case DEPatchPromptEditorActionStateDisabled:
    default:
      // no-op
      return;
  }
}

- (void)_moreClicked:(id)sender
{
  // Build up our more menu
  // We don't just use DEPatchContextMenu here as we support custom options
  // and don't want to have to handle all available options that menu can provide.
  NSMenu *const menu = [[NSMenu alloc] initWithTitle:@""];
  // Content-specific items (e.g. Open JavaScript Console, Open With)
  for (NSMenuItem *const item in [_contentProvider additionalMoreMenuItemsForInstance:self.patchInstance]) {
    [menu addItem:item];
  }

  // Finally, show the popup menu just below the overflow button itself
  NSView *const buttonView = sender;
  [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, NSHeight(buttonView.bounds) + 12) inView:buttonView];
}

- (void)_patchDocumentationClicked:(id)sender
{
}

#pragma mark - More (...) Menu Events

- (void)_selectSystemPrompt:(NSMenuItem *)sender
{
  NSString *name = sender.representedObject;
  if (name.length > 0) {
    [_contentProvider systemPromptLibrary].selectedPromptName = name;
    [self _reloadSystemPromptDropdown];
  }
}

- (void)_restoreDefaultSystemPrompt:(NSMenuItem *)sender
{
  [[_contentProvider systemPromptLibrary] restoreBundledDefault];
  [self _reloadSystemPromptDropdown];
}

- (void)_showSystemPromptsFolder:(NSMenuItem *)sender
{
  NSURL *directory = [[_contentProvider systemPromptLibrary] findOrCreateSystemPromptsDirectoryWithError:nil];
  if (directory) {
    [[NSWorkspace sharedWorkspace] openURL:directory];
  }
}

- (void)_populateAIGenerationMenu:(NSMenu *)menu
{
  DEAIGenerationSettings *const settings = [DEAIGenerationSettings sharedSettings];
  DEAIGenerationRequestTarget *const selectedTarget = settings.selectedRequestTarget;

  NSMutableArray<DEAIGenerationRequestTarget *> *standaloneTargets = [NSMutableArray new];
  NSMutableArray<DEAIGenerationRequestTarget *> *paletteTargets = [NSMutableArray new];
  for (DEAIGenerationRequestTarget *target in settings.requestTargets) {
    if (target.kind == DEAIGenerationRequestTargetKindStandalone) {
      [standaloneTargets addObject:target];
    } else {
      [paletteTargets addObject:target];
    }
  }

  for (DEAIGenerationRequestTarget *target in standaloneTargets) {
    NSMenuItem *const item = [NSMenuItem new];
    item.title = target.itemDisplayName;
    item.action = @selector(_selectAIGenerationTarget:);
    item.target = self;
    item.representedObject = target;
    item.state = [target isEqual:selectedTarget] ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:item];
  }

  if (standaloneTargets.count > 0 && paletteTargets.count > 0) {
    [menu addItem:[NSMenuItem separatorItem]];
  }

  NSString *currentGroupDisplayName = nil;
  for (DEAIGenerationRequestTarget *target in paletteTargets) {
    if (currentGroupDisplayName == nil || ![currentGroupDisplayName isEqualToString:target.groupDisplayName]) {
      if (currentGroupDisplayName.length > 0) {
        [menu addItem:[NSMenuItem separatorItem]];
      }
      currentGroupDisplayName = target.groupDisplayName;

      NSMenuItem *const groupItem = [NSMenuItem new];
      groupItem.title = target.groupDisplayName;
      groupItem.enabled = NO;
      [menu addItem:groupItem];
    }

    NSMenuItem *const item = [NSMenuItem new];
    item.title = [NSString stringWithFormat:@"  %@", target.itemDisplayName];
    item.action = @selector(_selectAIGenerationTarget:);
    item.target = self;
    item.representedObject = target;
    item.state = [target isEqual:selectedTarget] ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:item];
  }

  if (standaloneTargets.count == 0 && paletteTargets.count == 0) {
    NSMenuItem *const emptyItem = [NSMenuItem new];
    emptyItem.title = NSLocalizedString(@"No models configured", @"AI model menu empty state");
    emptyItem.enabled = NO;
    [menu addItem:emptyItem];
  }

  if (menu.itemArray.count > 0) {
    [menu addItem:[NSMenuItem separatorItem]];
  }

  NSMenuItem *const settingsItem = [NSMenuItem new];
  settingsItem.title = NSLocalizedString(@"AI Settings…", @"Opens the AI settings tab");
  settingsItem.action = @selector(_openAISettings:);
  settingsItem.target = self;
  [menu addItem:settingsItem];
}

- (void)_selectAIGenerationTarget:(NSMenuItem *)sender
{
  DEAIGenerationRequestTarget *const target = sender.representedObject;
  if (!target) {
    return;
  }

  [[DEAIGenerationSettings sharedSettings] selectRequestTarget:target];
  [self _reloadModelDropdown];
}

- (void)_openAISettings:(id)sender
{
  [NSApp sendAction:@selector(showPreferences:) to:nil from:self];

  for (NSWindow *const window in NSApp.windows) {
    DESettingsWindowController *const settingsWindowController =
      DESafeCastToClass(window.windowController, DESettingsWindowController);
    if (settingsWindowController) {
      [settingsWindowController openAISettings];
      break;
    }
  }
}

- (NSString *)_systemPromptDropdownTitle
{
  NSString *const selectedPromptName = [_contentProvider systemPromptLibrary].selectedPromptName;
  return selectedPromptName.length > 0 ? selectedPromptName
                                       : NSLocalizedString(@"System Prompt", @"System prompt dropdown empty title");
}

- (NSString *)_modelDropdownTitle
{
  DEAIGenerationRequestTarget *const selectedTarget = [DEAIGenerationSettings sharedSettings].selectedRequestTarget;
  if (!selectedTarget) {
    return NSLocalizedString(@"No model", @"AI model dropdown empty title");
  }

  if (selectedTarget.kind == DEAIGenerationRequestTargetKindStandalone) {
    return selectedTarget.displayName;
  }

  return selectedTarget.itemDisplayName;
}

- (void)_prepareToolbarDropdown:(DYPopupButton *)button title:(NSString *)title tooltip:(NSString *)tooltip
{
  [button removeAllItems];
  [button addItemWithTitle:title];
  button.lastItem.enabled = NO;
  button.toolTip = tooltip.length > 0 ? tooltip : title;
}

- (void)_reloadToolbarDropdowns
{
  [self _reloadSystemPromptDropdown];
  [self _reloadModelDropdown];
}

- (void)_reloadSystemPromptDropdown
{
  if (!_systemPromptDropdown) {
    return;
  }

  DESystemPromptLibrary *const library = [_contentProvider systemPromptLibrary];
  NSString *const selectedName = [self _systemPromptDropdownTitle];
  [self _prepareToolbarDropdown:_systemPromptDropdown title:selectedName tooltip:selectedName];

  NSMenu *const menu = _systemPromptDropdown.menu;
  [menu addItem:[NSMenuItem separatorItem]];

  for (NSString *name in [library availablePromptNames]) {
    NSMenuItem *const promptItem = MakeMenuItem(name, self, @selector(_selectSystemPrompt:), name);
    promptItem.state =
      [name isEqualToString:library.selectedPromptName] ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:promptItem];
  }

  [menu addItem:[NSMenuItem separatorItem]];
  [menu addItem:MakeMenuItem(NSLocalizedString(@"Restore Default", @"Restores the bundled default system prompt"),
                             self,
                             @selector(_restoreDefaultSystemPrompt:),
                             nil)];
  [menu addItem:MakeMenuItem(NSLocalizedString(@"Show in Finder", @"Opens the SystemPrompts folder in Finder"),
                             self,
                             @selector(_showSystemPromptsFolder:),
                             nil)];
}

- (void)_reloadModelDropdown
{
  if (!_modelDropdown) {
    return;
  }

  DEAIGenerationRequestTarget *const selectedTarget = [DEAIGenerationSettings sharedSettings].selectedRequestTarget;
  NSString *const title = [self _modelDropdownTitle];
  NSString *const tooltip = selectedTarget.displayName ?: title;
  [self _prepareToolbarDropdown:_modelDropdown title:title tooltip:tooltip];

  NSMenu *const menu = _modelDropdown.menu;
  [menu addItem:[NSMenuItem separatorItem]];
  [self _populateAIGenerationMenu:menu];
}

@end
