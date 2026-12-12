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

#import "FBColorChooserViewController.h"

#import <JavaScriptCore/JavaScriptCore.h>
#import <WebKit/WebKit.h>

#import <DEReportObjC/DEReportObjC.h>

#import "ColorPickerFileReader.h"
#import "ColorPickerFileReaderDelegate.h"
#import "FBButtonCell.h"

NS_ASSUME_NONNULL_BEGIN

static const CGFloat buttonSideMargin = 2;
static const CGFloat buttonTopMargin = 6;

static NSString *const kColorChooserSetSelectedColorMessageHandler = @"setSelectedColor";
static NSString *const kColorChooserOnSketchButtonClickMessageHandler = @"onSketchButtonClick";
static NSString *const kColorChooserOnDesignSystemSelectionMessageHandler = @"onDesignSystemSelection";
static NSString *const kColorChooserOnDesignSystemColorGroupOrThemeMessageHandler = @"onDesignSystemColorGroupOrTheme";
static NSString *const kColorChooserOnColorModeSelectionMessageHandler = @"onColorModeSelection";
static NSString *const kColorChooserSaveDocumentColorMessageHandler = @"saveDocumentColor";
static NSString *const kColorChooserDeleteDocumentColorMessageHandler = @"deleteDocumentColor";

/**
 The main VC that hosts the ColorKit react
 */
@interface FBColorChooserViewController () <NSTableViewDataSource,
                                            NSTableViewDelegate,
                                            WKNavigationDelegate,
                                            WKUIDelegate,
                                            WKScriptMessageHandler,
                                            ColorPickerFileReaderDelegate>

@end

@implementation FBColorChooserViewController {
  WKWebView *_webView;
  NSView *_containerWebView;
  NSControl *_selectionButton;
  NSArray<NSString *> *_tabTitles;
  __weak id _tabDelegate;
  ColorPickerFileReader *_colorPickerFileReader;
  BOOL _firstLoad;
  NSColor *_queueColorSelection;
  NSNumber *_queuedDocumentColorsEnabled;
  NSArray<NSDictionary *> *_queuedDocumentColors;
}

- (instancetype)init
{
  return [self initWithTabs:nil tabDelegate:nil];
}

- (instancetype)initWithTabs:(nullable NSArray<NSString *> *)tabTitles tabDelegate:(nullable id)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _firstLoad = YES;
  _tabDelegate = delegate;
  _tabTitles = [tabTitles copy];
  _colorPickerFileReader = [[ColorPickerFileReader alloc] initWithDelegate:self];
  [_colorPickerFileReader startLoadingFile];
  return self;
}

- (void)loadView
{
  NSView *view = [[NSView alloc] init];
  [view setWantsLayer:YES];

  view.layer.backgroundColor =
    [NSColor colorWithRed:245.0f / 255.0f green:246.0f / 255.0f blue:247.0f / 255.0f alpha:1.0].CGColor;
  view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  NSControl *selectionButton = nil;

  if (_tabTitles.count == 1) {
    NSButton *button = [NSButton buttonWithTitle:_tabTitles.firstObject target:self action:@selector(selectTab:)];
    selectionButton = button;
  } else if (_tabTitles.count > 1) {
    NSSegmentedControl *segmentControl = [NSSegmentedControl segmentedControlWithLabels:_tabTitles
                                                                           trackingMode:NSSegmentSwitchTrackingSelectOne
                                                                                 target:self
                                                                                 action:@selector(selectTab:)];
    segmentControl.selectedSegment = 0;
    selectionButton = segmentControl;
  }

  NSView *containerWebView = [[NSView alloc] init];
  containerWebView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  CGRect containerFrame = CGRectMake(0, 0, view.bounds.size.width, view.bounds.size.height);
  if (selectionButton) {
    [view addSubview:selectionButton];
    CGRect frame = selectionButton.frame;
    frame.size.height = 30;
    selectionButton.frame = frame;

    CGFloat headerSize = selectionButton.frame.size.height + buttonSideMargin;
    containerFrame.size.height -= headerSize;
  }

  containerWebView.frame = containerFrame;

  [view addSubview:containerWebView];
  _containerWebView = containerWebView;
  _selectionButton = selectionButton;
  self.view = view;
}

- (IBAction)selectTab:(id)sender
{
  if ([_selectionButton isKindOfClass:NSSegmentedControl.class]) {
    NSSegmentedControl *control = (NSSegmentedControl *)_selectionButton;
    [_colorPicker onTabChanged:@(control.selectedSegment)];
  } else {
    [_colorPicker onTabChanged:@0];
  }
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  [self setLastKnownOrganizationIfNonePresent];

  self.view.window.backgroundColor = [NSColor colorWithRed:245.0f / 255.0f
                                                     green:246.0f / 255.0f
                                                      blue:247.0f / 255.0f
                                                     alpha:1.0];
  // Create the webview
  WKWebViewConfiguration *configuration = [WKWebViewConfiguration new];
#if DEBUG
  [configuration.preferences setValue:@YES forKey:@"developerExtrasEnabled"];
#endif
  [configuration.preferences setJavaScriptEnabled:YES];
  WKUserContentController *contentController = [WKUserContentController new];
  for (NSString *javascriptMessageHandler in [self _getJavascriptMessageHandlerNames]) {
    [contentController addScriptMessageHandler:self name:javascriptMessageHandler];
  }
#if DEBUG
  WKUserScript *debugEnableScript = [[WKUserScript alloc] initWithSource:@"window.DEBUG = true;"
                                                           injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                        forMainFrameOnly:YES];
  [contentController addUserScript:debugEnableScript];
#endif
  configuration.userContentController = contentController;

  _webView = [[WKWebView alloc] initWithFrame:_containerWebView.bounds configuration:configuration];
  _webView.navigationDelegate = self;
  _webView.UIDelegate = self;
  _webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [_containerWebView addSubview:_webView];

  // Load ColorKit
  NSBundle *ourBundle = [NSBundle bundleForClass:self.class];
  NSString *htmlPath = [ourBundle pathForResource:@"dist/index" ofType:@"html"];
  NSError *error = nil;
  NSString *htmlString = [[NSString alloc] initWithContentsOfFile:htmlPath encoding:NSUTF8StringEncoding error:&error];

  // Did we get valid ColorKit html?
  if (htmlString.length == 0) {
    NSLog(@"[ColorKit] Failed to load HTML bundle with error: %@", error);

    // Show an error page
    htmlString = @"<!doctype html><head><meta charset='utf-8'><style>body{font-family:\
    -apple-system;text-align: center;font-size: 15px;}h1{font-size: 30pt;}h2{margin-bottom:20px;}\
    </style></head><body><h1>:'(</h1><h2>We were unable to load ColorKit.</h2></body>";
  }

  [_webView loadHTMLString:htmlString baseURL:[NSURL fileURLWithPath:htmlPath]];

  NSDistributedNotificationCenter *distributedCenter = [NSDistributedNotificationCenter defaultCenter];
  [distributedCenter addObserver:self
                        selector:@selector(onSelectedOrganizationChangeFromNotification:)
                            name:@"com.facebook.DesignPack.OnSelectedOrganizationChange"
                          object:nil
              suspensionBehavior:NSNotificationSuspensionBehaviorDeliverImmediately];
}

- (NSArray<NSString *> *)_getJavascriptMessageHandlerNames
{
  // These are the names of the methods that will be called from the Javascript file
  // Then the WKScriptMessageHandler function below intercepts these events, and
  // uses its payload (the message.body) to perform some function here on the ObjC side
  return @[
    kColorChooserSetSelectedColorMessageHandler,
    kColorChooserOnSketchButtonClickMessageHandler,
    kColorChooserOnDesignSystemSelectionMessageHandler,
    kColorChooserOnDesignSystemColorGroupOrThemeMessageHandler,
    kColorChooserOnColorModeSelectionMessageHandler,
    kColorChooserSaveDocumentColorMessageHandler,
    kColorChooserDeleteDocumentColorMessageHandler
  ];
}

- (void)viewWillAppear
{
  [super viewWillAppear];
  if (!_webView.isLoading) {
    [_webView evaluateJavaScript:@"if (window.dropdownComponent) window.dropdownComponent.closeMenu();"
               completionHandler:^(id _Nullable result, NSError *_Nullable error) {
                 if (error) {
                   DECReportWarning(@"Error occurred while evaluating Javascript expression: %@", error);
                 }
               }];
  }
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  if (_selectionButton) {
    CGRect tabFrame = _selectionButton.frame;
    tabFrame.size.width = self.view.bounds.size.width - buttonSideMargin * 2;
    tabFrame.origin.y = self.view.bounds.size.height - tabFrame.size.height - buttonTopMargin;
    tabFrame.origin.x = buttonSideMargin;
    _selectionButton.frame = tabFrame;
  }
}

- (void)dealloc
{
  NSDistributedNotificationCenter *distributedCenter = [NSDistributedNotificationCenter defaultCenter];
  [distributedCenter removeObserver:self];
}

- (nullable NSDictionary *)colorToDictionary:(nullable NSColor *)color
{
  if (!color) {
    return nil;
  }

  NSColor *convertedColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  CGFloat r = roundf([convertedColor redComponent] * 255);
  CGFloat g = roundf([convertedColor greenComponent] * 255);
  CGFloat b = roundf([convertedColor blueComponent] * 255);

  return @{
    @"r" : @(r),
    @"g" : @(g),
    @"b" : @(b),
    @"a" : @([convertedColor alphaComponent]),
  };
}

- (void)setIsSketch:(BOOL)isSketch
{
  _isSketch = isSketch;

  if (!_firstLoad) {
    [_webView evaluateJavaScript:[self.class updateIsSketchJavascript:isSketch]
               completionHandler:^(id _Nullable result, NSError *_Nullable error) {
                 if (error) {
                   DECReportWarning(@"Error occurred while evaluating Javascript expression: %@", error);
                 }
               }];
  }
}

+ (NSString *)updateIsSketchJavascript:(BOOL)isSketch
{
  return [NSString stringWithFormat:@"window.setIsSketch(%@); ", isSketch ? @"true" : @"false"];
}

- (void)setColorInWebview:(NSColor *)color
{
  [_webView evaluateJavaScript:[self updateColorSelectionJavascript:color]
             completionHandler:^(id _Nullable result, NSError *_Nullable error) {
               if (error) {
                 DECReportWarning(@"Error occurred while evaluating Javascript expression: %@", error);
               }
             }];
}

- (void)onSelectedOrganizationChangeFromNotification:(NSNotification *)aNotification
{
  [self setOrganizationInWebView:aNotification.object];
}

- (void)setLastKnownOrganizationIfNonePresent
{
  if (![self selectedOrganization]) {
    NSString *selectedOrganization = [[NSUserDefaults standardUserDefaults] stringForKey:@"lastSetOrganization"];

    if (selectedOrganization) {
      [self saveOrganizationPreference:selectedOrganization];
    } else {
      NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
      [defaults addSuiteNamed:@"com.Facebook.DesignHelper.plist"];

      NSString *orgUUID = [defaults stringForKey:@"design.selectedGlobalOrganization"];

      // Fall back to FDS if can't find org
      if (!orgUUID) {
        orgUUID = @"FDS";
      }
      [self saveOrganizationPreference:selectedOrganization];
    }
  }
}

+ (NSString *)updateSelection:(NSString *)orgUUID
                 andColorMode:(NSString *)colorMode
         andColorGroupOrTheme:(NSString *)colorGroupOrTheme
{
  NSMutableArray<NSString *> *parameters = [NSMutableArray array];
  [parameters addObject:[NSString stringWithFormat:@"\"%@\"", orgUUID]];
  [parameters addObject:[NSString stringWithFormat:@"\"%@\"", (colorMode ?: @"default")]];
  [parameters addObject:(colorGroupOrTheme ? [NSString stringWithFormat:@"\"%@\"", colorGroupOrTheme] : @"null")];
  return [NSString stringWithFormat:@"window.updateWithSelection(%@); ", [parameters componentsJoinedByString:@","]];
}

- (NSString *)updateColorSelectionJavascript:(NSColor *)color
{
  NSError *error = nil;
  NSData *colorJSONData = [NSJSONSerialization dataWithJSONObject:[self colorToDictionary:color]
                                                          options:0
                                                            error:&error];
  NSString *serializedColor = [[NSString alloc] initWithData:colorJSONData encoding:NSUTF8StringEncoding];
  return [@"window.onSelectedColorChange(" stringByAppendingFormat:@"%@); ", serializedColor];
}

- (void)saveOrganizationPreference:(NSString *)orgUUID
{
  [self setSelectedOrganization:orgUUID];
  [[NSUserDefaults standardUserDefaults] setObject:orgUUID forKey:@"lastSetOrganization"];
}

- (void)saveColorGroupOrTheme:(NSString *)colorSystem
{
  [[NSUserDefaults standardUserDefaults] setObject:colorSystem forKey:@"lastColorGroupOrTheme"];
}

- (void)saveColorMode:(NSString *)colorMode
{
  [[NSUserDefaults standardUserDefaults] setObject:colorMode forKey:@"lastColorMode"];
}

- (void)setOrganizationInWebView:(NSString *)orgUUID
{
  [self saveOrganizationPreference:orgUUID];
  [_webView evaluateJavaScript:[self.class updateSelection:orgUUID
                                              andColorMode:[self.class lastSelectedColorMode]
                                      andColorGroupOrTheme:nil]
             completionHandler:^(id _Nullable result, NSError *_Nullable error) {
               if (error) {
                 DECReportWarning(@"Error occurred while evaluating Javascript expression: %@", error);
               }
             }];
}

- (void)setColor:(NSColor *)color
{
  if (!_firstLoad) {
    [self setColorInWebview:color];
  } else {
    _queueColorSelection = color;
  }
}

+ (NSString *)updateColorDataJavascript:(NSString *)json
{
  return [NSString stringWithFormat:@"window.onColorDataChange(%@); ", json];
}

+ (NSString *)lastSelectedColorMode
{
  return [[NSUserDefaults standardUserDefaults] stringForKey:@"lastColorMode"];
}

+ (NSString *)lastSelectedColorGroupOrTheme
{
  return [[NSUserDefaults standardUserDefaults] stringForKey:@"lastColorGroupOrTheme"];
}

- (void)setColorData:(NSString *)json
{
  NSString *javascript = [self.class updateColorDataJavascript:json];
  if (_firstLoad) {
    javascript = [javascript stringByAppendingString:[self.class updateIsSketchJavascript:self.isSketch]];
    _firstLoad = NO;

    NSString *lastSelectedColorMode = [self.class lastSelectedColorMode];
    NSString *lastSelectedColorGroupOrTheme = [self.class lastSelectedColorGroupOrTheme];

    NSString *updateSelectionJavascript = [self.class updateSelection:self.selectedOrganization
                                                         andColorMode:lastSelectedColorMode
                                                 andColorGroupOrTheme:lastSelectedColorGroupOrTheme];

    javascript = [javascript stringByAppendingString:updateSelectionJavascript];
    if (_queueColorSelection) {
      javascript = [javascript stringByAppendingString:[self updateColorSelectionJavascript:_queueColorSelection]];
      _queueColorSelection = nil;
    }

    if (_queuedDocumentColorsEnabled) {
      NSString *docColorsJs = [NSString stringWithFormat:@"window.setDocumentColorsEnabled(%@);",
                                                         _queuedDocumentColorsEnabled.boolValue ? @"true" : @"false"];
      javascript = [javascript stringByAppendingString:docColorsJs];
      _queuedDocumentColorsEnabled = nil;
    }

    if (_queuedDocumentColors) {
      NSError *error = nil;
      NSData *jsonData = [NSJSONSerialization dataWithJSONObject:_queuedDocumentColors options:0 error:&error];
      if (jsonData) {
        NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
        NSString *docColorsDataJs = [NSString stringWithFormat:@"window.setDocumentColors(%@);", jsonString];
        javascript = [javascript stringByAppendingString:docColorsDataJs];
      }
      _queuedDocumentColors = nil;
    }
  }

  __weak __typeof(self) weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^() {
    __typeof(self) strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }
    [strongSelf->_webView evaluateJavaScript:javascript
                           completionHandler:^(id _Nullable result, NSError *_Nullable error) {
                             if (error) {
                               DECReportWarning(@"Error occurred while evaluating Javascript expression: %@", error);
                             }
                           }];
  });
}

#pragma mark -
- (void)colorPickerFileReader:(ColorPickerFileReader *)reader loadedJSON:(NSString *)json
{
  if (!_webView.isLoading) {
    [self setColorData:json];
  }
}

#pragma mark WKWebView delegate

- (void)webView:(WKWebView *)webView didFinishNavigation:(null_unspecified WKNavigation *)navigation
{
  if ([_colorPickerFileReader jsonString]) {
    NSString *json = [_colorPickerFileReader jsonString];
    [self setColorData:json];
  }
}

- (void)webView:(WKWebView *)webView
  decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                  decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler API_AVAILABLE(macos(10.15))
{
  if ([navigationAction.request.URL.scheme hasPrefix:@"file"]) {
    // We're loading a local file, most likely the ColorPicker html file
    decisionHandler(WKNavigationActionPolicyAllow);
  } else {
    // Ignore any other new window navigation request
    decisionHandler(WKNavigationActionPolicyCancel);
  }
}

#pragma mark WKScriptMessageHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message
{
  // This function is used to intercept Javascript method-calls and perform operations here on the
  // ObjC side

  NSDictionary *messageBody = (NSDictionary *)message.body;

  if ([message.name isEqualToString:kColorChooserSetSelectedColorMessageHandler]) {
    NSColor *colorFromMessageBody = [self _convertJavascriptMessageBodyToColor:messageBody];
    NSString *identifier = (NSString *)[messageBody valueForKey:@"identifier"];
    NSString *name = (NSString *)[messageBody valueForKey:@"name"];

    if (!colorFromMessageBody || !identifier || !name) {
      DEReportWarning(@"Received an unexpected payload from the Color Selection Script message: %@", message.name);
      return;
    }

    [self.colorPicker colorPicker:nil choseNewColor:colorFromMessageBody identifier:identifier name:name];
  } else if ([message.name isEqualToString:kColorChooserOnSketchButtonClickMessageHandler]) {
    [self.colorPicker onTabChanged:@0];
  } else if ([message.name isEqualToString:kColorChooserOnDesignSystemSelectionMessageHandler]) {
    NSString *organization = (NSString *)message.body;
    [self saveOrganizationPreference:organization];
    [self setSelectedOrganization:organization];
  } else if ([message.name isEqualToString:kColorChooserOnDesignSystemColorGroupOrThemeMessageHandler]) {
    NSString *colorGroupOrTheme = (NSString *)message.body;
    [self saveColorGroupOrTheme:colorGroupOrTheme];
  } else if ([message.name isEqualToString:kColorChooserOnColorModeSelectionMessageHandler]) {
    NSString *colorMode = (NSString *)message.body;
    [self saveColorMode:colorMode];
  } else if ([message.name isEqualToString:kColorChooserSaveDocumentColorMessageHandler]) {
    NSColor *color = [self _convertJavascriptMessageBodyToColor:messageBody];
    if (color) {
      [self.colorPicker onSaveDocumentColor:color];
    }
  } else if ([message.name isEqualToString:kColorChooserDeleteDocumentColorMessageHandler]) {
    NSNumber *indexNumber = (NSNumber *)message.body;
    if (indexNumber) {
      [self.colorPicker onDeleteDocumentColorAtIndex:[indexNumber unsignedIntegerValue]];
    }
  }
}

- (NSColor *_Nullable)_convertJavascriptMessageBodyToColor:(NSDictionary *)messageBody
{
  NSDictionary *rgba = [messageBody valueForKey:@"rgba"];
  if (!rgba) {
    return nil;
  }
  CGFloat redColorComponent = [[rgba valueForKey:@"r"] floatValue];
  CGFloat greenColorComponent = [[rgba valueForKey:@"g"] floatValue];
  CGFloat blueColorComponent = [[rgba valueForKey:@"b"] floatValue];
  CGFloat alphaValue = [rgba valueForKey:@"a"] ? [[rgba valueForKey:@"a"] floatValue] : 1.0;

  NSColor *nsColor = [NSColor colorWithRed:(redColorComponent / 255.0)
                                     green:(greenColorComponent / 255.0)
                                      blue:(blueColorComponent / 255.0)
                                     alpha:alphaValue];
  return nsColor;
}

#pragma mark - Document Colors

- (void)setDocumentColors:(NSArray<NSDictionary *> *)colors
{
  if (_firstLoad || _webView.isLoading) {
    _queuedDocumentColors = [colors copy];
    return;
  }

  NSError *error = nil;
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:(colors ?: @[]) options:0 error:&error];
  if (!jsonData) {
    DECReportWarning(@"Failed to serialize document colors: %@", error);
    return;
  }

  NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
  NSString *javascript = [NSString stringWithFormat:@"window.setDocumentColors(%@);", jsonString];

  [_webView evaluateJavaScript:javascript
             completionHandler:^(id _Nullable result, NSError *_Nullable jsError) {
               if (jsError) {
                 DECReportWarning(@"Error setting document colors: %@", jsError);
               }
             }];
}

- (void)setDocumentColorsEnabled:(BOOL)enabled
{
  if (_firstLoad || _webView.isLoading) {
    _queuedDocumentColorsEnabled = @(enabled);
    return;
  }

  NSString *javascript =
    [NSString stringWithFormat:@"window.setDocumentColorsEnabled(%@);", enabled ? @"true" : @"false"];
  [_webView evaluateJavaScript:javascript completionHandler:nil];
}

@end

NS_ASSUME_NONNULL_END
