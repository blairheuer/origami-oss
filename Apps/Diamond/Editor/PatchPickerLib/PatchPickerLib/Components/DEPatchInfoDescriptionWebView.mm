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

#import <WebKit/WebKit.h>

#import <AppKit/AppKit.h>
#import <Common/OrigamiRemoteFileURL.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchInfoDescriptionParser.h>
#import <EditorLib/DEPatchInfoDescriptionWebView.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DESharedPatchLibrary.h>
#import <EditorLib/DEWebView.h>
#import <GHMarkdownParser/GHMarkdownParser.h>
#import <PixelcloudCore/DEPixelcloud.h>
#import <PixelcloudCore/DEPixelcloudProvider.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

NSString *const emptyDescription =
  @"<!DOCTYPE html><html lang=\"en-US\"><head><meta charset=\"UTF-8\"><style type=\"text/css\">.theme {font-family:-apple-system,BlinkMacSystemFont;font-size:15px;color:rgba(0,0,0,0.4);font-weight:300;} @media (prefers-color-scheme: dark) { .theme.adaptive { color:rgba(255, 255, 255, 0.6); } }</style></head><body><span class=\"theme adaptive\">\u00AF\\_(\u30C4)_/\u00AF</span></body></html>";

/**
 * Returns the URL path to the bundle resources.
 * Uses lazy initialization with dispatch_once to avoid global constructor overhead.
 * This replaces a global variable to fix the "declaration requires a global constructor" lint error.
 *
 * @return NSURL* The URL path to the bundle resources
 */
static NSURL *bundleResourcePath()
{
  static NSURL *path = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    path = [[[NSBundle mainBundle] bundleURL] URLByAppendingPathComponent:@"Contents/Resources/generated"];
  });
  return path;
}

@interface DEPatchInfoDescriptionWebView () <WKNavigationDelegate>
@end

@implementation DEPatchInfoDescriptionWebView {
  DEWebView *_webView;
  DEPatchInfoDescriptionParser *_parser;
  BOOL _isLayer;
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  auto config = [WKWebViewConfiguration new];
  config.websiteDataStore = [WKWebsiteDataStore nonPersistentDataStore];
  _webView = [[DEWebView alloc] initWithFrame:CGRectZero configuration:config];
  _webView.navigationDelegate = self;
  [_webView setValue:@NO forKey:@"drawsBackground"];

  DYNode *_webViewNode = [DYNode newWithView:_webView];
  _webViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [self.root addChild:_webViewNode];

  [DEPixelcloud.provider provisionWebView:_webView];

  // Init parser
  _parser = [DEPatchInfoDescriptionParser new];

  return self;
}

+ (NSString *)css
{
  static NSString *css = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *path = [[NSBundle bundleForClass:self] pathForResource:@"patch_description" ofType:@"css"];
    css = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
  });
  return css;
}

+ (NSString *)html
{
  static NSString *html = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *path = [[NSBundle bundleForClass:self] pathForResource:@"patch_description" ofType:@"html"];
    html = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
  });
  return html;
}

+ (NSString *)legacyCSS
{
  static NSString *css = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *path = [[NSBundle bundleForClass:self] pathForResource:@"patch_description_legacy" ofType:@"css"];
    css = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
  });
  return css;
}

+ (NSString *)legacyHTML
{
  static NSString *html = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *path = [[NSBundle bundleForClass:self] pathForResource:@"patch_description_legacy" ofType:@"html"];
    html = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
  });
  return html;
}

- (void)_updateHTML
{
  // Quickly bail out with shrug emoji if there's nothing here
  if (_info == nil) {
    if (_loadingAsyncResults) {
      [_webView loadData:[@"" dataUsingEncoding:NSUTF8StringEncoding]
                     MIMEType:@"text/html"
        characterEncodingName:@"UTF-8"
                      baseURL:bundleResourcePath()];
      return;
    }
    [_webView loadData:[emptyDescription dataUsingEncoding:NSUTF8StringEncoding]
                   MIMEType:@"text/html"
      characterEncodingName:@"UTF-8"
                    baseURL:bundleResourcePath()];
    return;
  }

  // Source Title
  NSString *sourceTitle = _info.source.localizedName;
  sourceTitle = sourceTitle == nil ? @"Document" : sourceTitle;

  // Description
  NSString *description;
  // Long form details/description
  NSString *longFormDescription;

  if ([_info styleWithNewDocumentation]) {
    description = [self _parseDescriptionField:_info.about patchInfo:_info includeImages:NO];
    longFormDescription = [self _parseDescriptionField:_info.details patchInfo:_info includeImages:YES];
  } else {
    description = [self _parseDescriptionField:_info.about patchInfo:_info includeImages:YES];
  }

  NSString *templateStr;

  // Non-builtin patches and layers should use legacy templating, unless they have no description.
  // This is because legacy descriptions are non-semantic markdown blobs with only vague specification of structure.
  // Without a description, we don't have to worry about this. In a future diff we will want to allow
  // for improved documentation options for non-builtins which will trigger the else-block as well.
  if ([_info styleWithOldDocumentation]) {
    templateStr = [self _buildLegacyTemplateStringWithTitle:_info.name descriptionHTML:description];
  } else {
    NSString *inputPortsHTML = [self _htmlForPortsWithNames:_info.inputPortNames
                                                 categories:_info.inputPortCategories
                                               descriptions:_info.inputPortDescriptions
                                                  areInputs:YES];

    NSString *outputPortsHTML = [self _htmlForPortsWithNames:_info.outputPortNames
                                                  categories:_info.outputPortCategories
                                                descriptions:_info.outputPortDescriptions
                                                   areInputs:NO];

    NSString *relatedPatchesHTML = [self _htmlForRelatedPrototypes:_info.relatedPatches];

    NSString *relatedLayersHTML = [self _htmlForRelatedPrototypes:_info.relatedLayers];

    // Combine
    templateStr = _isLayer ? [self _buildLayerTemplateStringWithSourceTitle:sourceTitle
                                                                      title:_info.name
                                                            descriptionHTML:description
                                                    longFormDescriptionHTML:longFormDescription
                                                             inputPortsHTML:inputPortsHTML
                                                            outputPortsHTML:outputPortsHTML
                                                         relatedPatchesHTML:relatedPatchesHTML
                                                          relatedLayersHTML:relatedLayersHTML]
                           : [self _buildPatchTemplateStringWithSourceTitle:sourceTitle
                                                                      title:_info.name
                                                            descriptionHTML:description
                                                    longFormDescriptionHTML:longFormDescription
                                                             inputPortsHTML:inputPortsHTML
                                                            outputPortsHTML:outputPortsHTML
                                                         relatedPatchesHTML:relatedPatchesHTML
                                                          relatedLayersHTML:relatedLayersHTML];
  }

  NSData *htmlData = [templateStr dataUsingEncoding:NSUTF8StringEncoding];

  [_webView loadData:htmlData MIMEType:@"text/html" characterEncodingName:@"UTF-8" baseURL:bundleResourcePath()];
}

- (NSString *)_parseDescriptionField:(NSString *)raw
                           patchInfo:(DEPatchLibraryInfo *)patchInfo
                       includeImages:(BOOL)includeImages
{
  NSString *description;
  if (raw) {
    // TODO: Remove all JSON code tags; used for JSON to Shape
    raw = [raw stringByReplacingOccurrencesOfString:@"```json\n" withString:@"```"];

    description = [self _htmlForMarkdown:raw];

    if (includeImages) {
      // Find and replace any variant scripts with their corresponding renders
      description = [_parser findAndReplaceVariantScripts:description patchInfo:patchInfo deviceInfo:_device];

      // Find and replace and pixelcloud links
      _parser.pixelcloudURLs = [_pixelcloudURLs mutableCopy];
      description = [_parser findAndReplacePixelcloudLinks:description];
    }

    // Find and replace documentation links
    description = [_parser findAndReplaceInternalDocumentationLinks:description];
  }
  return description;
}

- (NSString *)_buildLegacyTemplateStringWithTitle:(NSString *)title descriptionHTML:(NSString *)descriptionHTML
{
  return [NSString stringWithFormat:self.class.legacyHTML, self.class.legacyCSS, title, descriptionHTML];
}

- (NSString *)_buildPatchTemplateStringWithSourceTitle:(NSString *)sourceTitle
                                                 title:(NSString *)title
                                       descriptionHTML:(NSString *)descriptionHTML
                               longFormDescriptionHTML:(NSString *)longFormDescriptionHTML
                                        inputPortsHTML:(NSString *)inputPortsHTML
                                       outputPortsHTML:(NSString *)outputPortsHTML
                                    relatedPatchesHTML:(NSString *)relatedPatchesHTML
                                     relatedLayersHTML:(NSString *)relatedLayersHTML
{
  return [self _buildTemplateStringWithType:DEPatchTypeNormal
                                sourceTitle:sourceTitle
                                      title:title
                            descriptionHTML:descriptionHTML
                    longFormDescriptionHTML:longFormDescriptionHTML
                             inputPortsHTML:inputPortsHTML
                            outputPortsHTML:outputPortsHTML
                         relatedPatchesHTML:relatedPatchesHTML
                          relatedLayersHTML:relatedLayersHTML
                               examplesHTML:[self _htmlForExamples:_info.embeddedExamples]
                          layerExampleImage:nil
                  layerExampleImageDarkWash:NO
                    layerExampleImageStyled:NO];
}

static NSString *_imageURLOrBase64IfFilePath(NSString *const imagePath)
{
  NSString *const filePrefix = @"file://";
  if (![imagePath hasPrefix:filePrefix]) {
    return imagePath;
  }

  NSImage *const image = [[NSImage alloc] initWithContentsOfFile:[imagePath substringFromIndex:filePrefix.length]];
  if (!image) {
    DECReportMustFix(@"Unable to load image for patch info description web view.");
    return imagePath;
  }

  NSBitmapImageRep *const imageRep = DESafeCastToClass(image.representations.firstObject, NSBitmapImageRep);
  if (!imageRep) {
    DECReportMustFix(@"Unable to get image representation for patch info description web view.");
    return imagePath;
  }

  NSData *const imageData = [imageRep representationUsingType:NSBitmapImageFileTypePNG properties:@ {}];
  if (!imageData) {
    DECReportMustFix(@"Unable to get image data for patch info description web view.");
    return imagePath;
  }

  NSString *const base64String = [imageData base64EncodedStringWithOptions:0];
  return [NSString stringWithFormat:@"data:image/png;base64,%@", base64String];
}

- (NSString *)_buildLayerTemplateStringWithSourceTitle:(NSString *)sourceTitle
                                                 title:(NSString *)title
                                       descriptionHTML:(NSString *)descriptionHTML
                               longFormDescriptionHTML:(NSString *)longFormDescriptionHTML
                                        inputPortsHTML:(NSString *)inputPortsHTML
                                       outputPortsHTML:(NSString *)outputPortsHTML
                                    relatedPatchesHTML:(NSString *)relatedPatchesHTML
                                     relatedLayersHTML:(NSString *)relatedLayersHTML
{
  return [self _buildTemplateStringWithType:DEPatchTypeLayer
                                sourceTitle:sourceTitle
                                      title:title
                            descriptionHTML:descriptionHTML
                    longFormDescriptionHTML:longFormDescriptionHTML
                             inputPortsHTML:inputPortsHTML
                            outputPortsHTML:outputPortsHTML
                         relatedPatchesHTML:relatedPatchesHTML
                          relatedLayersHTML:relatedLayersHTML
                               examplesHTML:[self _htmlForExamples:_info.embeddedExamples]
                          layerExampleImage:_imageURLOrBase64IfFilePath([self _selectLayerExampleImage:_info
                                                                                                device:_device])
                  layerExampleImageDarkWash:_info.previewImagesDarkWash
                    layerExampleImageStyled:!_info.disablePreviewImagesStyling];
}

- (NSString *)_buildTemplateStringWithType:(DEPatchType)type
                               sourceTitle:(NSString *)sourceTitle
                                     title:(NSString *)title
                           descriptionHTML:(NSString *)descriptionHTML
                   longFormDescriptionHTML:(NSString *)longFormDescriptionHTML
                            inputPortsHTML:(NSString *)inputPortsHTML
                           outputPortsHTML:(NSString *)outputPortsHTML
                        relatedPatchesHTML:(NSString *)relatedPatchesHTML
                         relatedLayersHTML:(NSString *)relatedLayersHTML
                              examplesHTML:(NSString *)examplesHTML
                         layerExampleImage:(NSString *)layerExampleImage
                 layerExampleImageDarkWash:(BOOL)layerExampleImageDarkWash
                   layerExampleImageStyled:(BOOL)layerExampleImageStyled
{
  NSString *typeStr = type == DEPatchTypeNormal ? @"patch" : @"layer";
  NSString *header = type == DEPatchTypeNormal ? @"Patch" : @"Layer";

  NSString *hideDescription = [self _hiddenString:[self _shouldHideTemplateSection:descriptionHTML]];
  descriptionHTML = [self _nilToEmptyString:descriptionHTML];

  NSString *hideLongFormDescription = [self _hiddenString:[self _shouldHideTemplateSection:longFormDescriptionHTML]];
  longFormDescriptionHTML = [self _nilToEmptyString:longFormDescriptionHTML];

  BOOL shouldHideInputPorts = [self _shouldHideTemplateSection:inputPortsHTML];
  BOOL shouldHideOutputPorts = [self _shouldHideTemplateSection:outputPortsHTML];
  NSString *hidePorts = [self _hiddenString:shouldHideInputPorts && shouldHideOutputPorts];
  NSString *hideInputPorts = [self _hiddenString:shouldHideInputPorts];
  NSString *hideOutputPorts = [self _hiddenString:shouldHideOutputPorts];
  inputPortsHTML = [self _nilToEmptyString:inputPortsHTML];
  outputPortsHTML = [self _nilToEmptyString:outputPortsHTML];

  BOOL shouldHideRelatedPatches = [self _shouldHideTemplateSection:relatedPatchesHTML];
  BOOL shouldHideRelatedLayers = [self _shouldHideTemplateSection:relatedLayersHTML];
  NSString *hideRelated = [self _hiddenString:shouldHideRelatedPatches && shouldHideRelatedLayers];
  NSString *hideRelatedPatches = [self _hiddenString:shouldHideRelatedPatches];
  NSString *hideRelatedLayers = [self _hiddenString:shouldHideRelatedLayers];
  relatedPatchesHTML = [self _nilToEmptyString:relatedPatchesHTML];
  relatedLayersHTML = [self _nilToEmptyString:relatedLayersHTML];

  NSString *hideExamples = [self _hiddenString:[self _shouldHideTemplateSection:examplesHTML]];
  examplesHTML = [self _nilToEmptyString:examplesHTML];

  NSString *hideLayerExampleImage = [self _hiddenString:[self _shouldHideTemplateSection:layerExampleImage]];
  NSString *layerExampleImageWash = layerExampleImageDarkWash ? @"dark-wash" : @"light-wash";
  NSString *layerExampleImagesStyled = layerExampleImageStyled ? @"styled" : @"";
  layerExampleImage = [self _nilToEmptyString:layerExampleImage];

  NSString *hideRelatedColumn1;
  NSString *hideRelatedColumn2;
  NSString *relatedColumn1Title;
  NSString *relatedColumn2Title;
  NSString *relatedColumn1HTML;
  NSString *relatedColumn2HTML;

  if (type == DEPatchTypeNormal) {
    hideLayerExampleImage = @"hidden";
    hideRelatedColumn1 = hideRelatedPatches;
    relatedColumn1Title = @"Patches";
    relatedColumn1HTML = relatedPatchesHTML;
    hideRelatedColumn2 = hideRelatedLayers;
    relatedColumn2Title = @"Layers";
    relatedColumn2HTML = relatedLayersHTML;
  } else if (type == DEPatchTypeLayer) {
    hideRelatedColumn1 = hideRelatedLayers;
    relatedColumn1Title = @"Layers";
    relatedColumn1HTML = relatedLayersHTML;
    hideRelatedColumn2 = hideRelatedPatches;
    relatedColumn2Title = @"Patches";
    relatedColumn2HTML = relatedPatchesHTML;
  }

  return [NSString stringWithFormat:self.class.html,
                                    self.class.css,
                                    typeStr,
                                    sourceTitle,
                                    title,
                                    hideDescription,
                                    descriptionHTML,
                                    layerExampleImagesStyled,
                                    layerExampleImageWash,
                                    hideLayerExampleImage,
                                    layerExampleImage,
                                    hideExamples,
                                    examplesHTML,
                                    hideLongFormDescription,
                                    longFormDescriptionHTML,
                                    hidePorts,
                                    hideInputPorts,
                                    header,
                                    inputPortsHTML,
                                    hideOutputPorts,
                                    header,
                                    outputPortsHTML,
                                    hideRelated,
                                    hideRelatedColumn1,
                                    relatedColumn1Title,
                                    relatedColumn1HTML,
                                    hideRelatedColumn2,
                                    relatedColumn2Title,
                                    relatedColumn2HTML];
}

- (BOOL)_shouldHideTemplateSection:(NSString *)section
{
  return section == nil ||
    [[section stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] isEqualToString:@""];
}

- (NSString *)_hiddenString:(BOOL)shouldHide
{
  return shouldHide ? @"hidden" : @"";
}

- (NSString *)_nilToEmptyString:(NSString *)str
{
  return str == nil ? @"" : str;
}

- (NSString *)_htmlForMarkdown:(NSString *)markdown
{
  // Strip any leading or trailing spaces for formatting.
  markdown = [markdown stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  // We use the Github flavor of markdown here because the regular one treats new lines as spaces, meaning
  // you need to have a double new line for an ACTUAL new line. This still lets us do all the usual markdown formatting
  // but fixes the problem with the double new lines
  return [GHMarkdownParser flavoredHTMLStringFromMarkdownString:markdown];
}

- (NSString *)_htmlForPortsWithNames:(NSArray<NSString *> *)names
                          categories:(NSArray<NSString *> *)categories
                        descriptions:(NSArray<NSString *> *)descriptions
                           areInputs:(BOOL)areInputs
{
  if (names.count == 0 && descriptions.count == 0) {
    return nil;
  }

  // Make sure that ports are ordered by category, so we don't repeat them.
  NSMutableDictionary<NSString *, NSMutableArray<NSNumber *> *> *indicesByCategories = [NSMutableDictionary new];
  for (NSUInteger idx = 0; idx < names.count; idx++) {
    NSMutableArray<NSNumber *> *indicesByCategory = indicesByCategories[categories[idx]];
    if (!indicesByCategory) {
      indicesByCategory = [NSMutableArray new];
      indicesByCategories[categories[idx]] = indicesByCategory;
    }
    [indicesByCategory addObject:@(idx)];
  }

  NSArray<NSString *> *sortedCategories = [indicesByCategories.allKeys
    sortedArrayUsingComparator:^NSComparisonResult(NSString *categoryA, NSString *categoryB) {
      return [categoryA localizedStandardCompare:categoryB];
    }];

  NSMutableArray<NSNumber *> *sortedIndices = [NSMutableArray new];
  [sortedCategories enumerateObjectsUsingBlock:^(NSString *category, NSUInteger idx, BOOL *stop) {
    [sortedIndices addObjectsFromArray:indicesByCategories[category]];
  }];

  NSMutableString *html = [NSMutableString string];

  for (NSUInteger indicesIdx = 0; indicesIdx < sortedIndices.count; indicesIdx++) {
    NSUInteger idx = [sortedIndices[indicesIdx] unsignedIntegerValue];
    NSString *description =
      [descriptions[idx] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (description.length == 0) {
      continue;
    }
    NSString *descriptionHTML = [self _htmlForMarkdown:description];
    // Find and replace documentation links
    descriptionHTML = [_parser findAndReplaceInternalDocumentationLinks:descriptionHTML];

    [html appendFormat:@"<dt>%@</dt>"
                       @"<dd>%@</dd>",
                       names[idx],
                       descriptionHTML];
  }

  return html.length > 0 ? html : nil;
}

- (NSString *)_htmlForRelatedPrototypes:(NSArray<NSString *> *)relatedPrototypes
{
  relatedPrototypes = [relatedPrototypes filter:^BOOL(NSString *relatedPrototype) {
    return [self->_patchLibrary patchInfoForPrototype:relatedPrototype] != nil;
  }];

  if (!relatedPrototypes.count) {
    return nil;
  }

  NSMutableString *html = [NSMutableString string];

  [relatedPrototypes enumerateObjectsUsingBlock:^(NSString *relatedPrototype, NSUInteger idx, BOOL *stop) {
    DEPatchLibraryInfo *relatedPatchInfo = [self->_patchLibrary patchInfoForPrototype:relatedPrototype];

    if (relatedPatchInfo != nil) {
      [html appendFormat:@"<li>"
                         @"<a href=\"https://origami.design/documentation/patches/%@.html\">%@</a>"
                         @"</li>",
                         relatedPrototype,
                         relatedPatchInfo.name];
    }
  }];

  return html;
}

- (NSString *)_htmlForExamples:(NSArray<DEPatchEditorDataLibraryInfoExample *> *)examples
{
  if (!examples.count) {
    return nil;
  }

  NSMutableString *html = [NSMutableString string];

  [examples enumerateObjectsUsingBlock:^(DEPatchEditorDataLibraryInfoExample *example, NSUInteger idx, BOOL *stop) {
    NSString *finalFileUrl = example.file;
    NSURL *parsedFileUrl = [NSURL URLWithString:finalFileUrl];
    NSString *scheme = parsedFileUrl.scheme;
    if (scheme.length == 0) {
      parsedFileUrl = [[bundleResourcePath() URLByAppendingPathComponent:example.file] URLByStandardizingPath];
      NSURLComponents *components = [NSURLComponents componentsWithURL:parsedFileUrl resolvingAgainstBaseURL:YES];
      components.scheme = @"origami-template";
      finalFileUrl = [components URL].absoluteString;
    } else if (!IsOrigamiRemoteFileScheme(scheme)) {
      NSURLComponents *components = [NSURLComponents componentsWithURL:parsedFileUrl resolvingAgainstBaseURL:YES];
      components.scheme = OrigamiRemoteFileDefaultScheme();
      finalFileUrl = [components URL].absoluteString;
    }
    finalFileUrl = _imageURLOrBase64IfFilePath(finalFileUrl);

    NSString *media = @"";
    NSString *coverOrContain = example.cssCover ? @"cover" : @"contain";
    if (example.video != nil) {
      NSString *poster = @"";
      if (example.poster != nil) {
        poster = [NSString stringWithFormat:@"poster=\"%@\"", example.poster];
      }
      media = [NSString
        stringWithFormat:@R"(<video class="example-video %@" loop muted playsinline preload %@ src="%@"></video>)",
                         coverOrContain,
                         poster,
                         example.video];
    } else if (example.image != nil) {
      media =
        [NSString stringWithFormat:@R"(<img class="example-image %@" src="%@" alt="">)", coverOrContain, example.image];
    }
    [html appendFormat:@"<article class=\"example\">"
                       @"<a href=\"%@\">"
                       @"<header class=\"example-header\">"
                       @"%@"
                       @"<h3 class=\"example-heading\">%@</h3>"
                       @"</header>"
                       @"<p>%@</p>"
                       @"</a>"
                       @"</article>",
                       finalFileUrl,
                       media,
                       example.name,
                       example.heading];
  }];

  return html;
}

- (NSString *)_selectLayerExampleImage:(DEPatchLibraryInfo *)patchInfo device:(DEDeviceInfo *)device
{
  NSString *image =
    [patchInfo.exampleImages valueForKey:device.platform] ?: [patchInfo.exampleImages valueForKey:@"default"];
  if (image.length) {
    return image;
  }
  if (patchInfo.disableGeneratedPreviewImages) {
    return nil;
  }
  NSURL *generatedImage = [_parser imagePathForPatchInfo:patchInfo
                                                andProps:patchInfo.exampleImageProps
                                               andDevice:device];
  if ([_parser generatedImagePathExists:generatedImage]) {
    return [generatedImage absoluteString];
  }
  return nil;
}

- (void)setInfo:(DEPatchLibraryInfo *)info
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_info, info);

  _info = info;

  [self _updateHTML];
}

- (void)setLoadingAsyncResults:(BOOL)asyncResults
{
  _loadingAsyncResults = asyncResults;
  [self _updateHTML];
}

/**
 * Sets the patch type property and updates the _isLayer flag accordingly.
 * This implementation properly uses the _patchType ivar that backs the property.
 *
 * @param patchType The patch type to set
 */
- (void)setPatchType:(DEPatchType)patchType
{
  DSetterReturnIfSameValue(_patchType, patchType);

  _patchType = patchType;
  _isLayer = patchType == DEPatchTypeLayer;

  [self _updateHTML];
}

- (void)setPatchLibrary:(DEPatchLibrary *)patchLibrary
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_patchLibrary, patchLibrary);

  _patchLibrary = patchLibrary;

  [self _updateHTML];
}

- (void)setImagesReadyForDisplay:(BOOL)imagesReadyForDisplay
{
  DSetterReturnIfSameValue(_imagesReadyForDisplay, imagesReadyForDisplay);

  _imagesReadyForDisplay = imagesReadyForDisplay;

  [self _updateHTML];
}

- (void)setPixelcloudLinksReadyForDisplay:(BOOL)pixelcloudLinksReadyForDisplay
{
  DSetterReturnIfSameValue(_pixelcloudLinksReadyForDisplay, pixelcloudLinksReadyForDisplay);

  _pixelcloudLinksReadyForDisplay = pixelcloudLinksReadyForDisplay;

  [self _updateHTML];
}

- (void)setPixelcloudURLs:(NSDictionary<NSString *, NSString *> *)pixelcloudURLs
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_pixelcloudURLs,
                                                                                        pixelcloudURLs);

  _pixelcloudURLs = pixelcloudURLs;

  [self _updateHTML];
}

- (void)setDevice:(DEDeviceInfo *)device
{
  _device = device;

  [self _updateHTML];
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation
{
#if !DEBUG
  // Prevent context menu from appearing on right-click
  [webView evaluateJavaScript:
             @"document.getElementsByTagName('body')[0].setAttribute('oncontextmenu', 'event.preventDefault();');"
            completionHandler:nil];
#endif

  // Rescale any component variant images
  [_webView
    evaluateJavaScript:
      @"var images = document.getElementsByClassName(\"halfSize\"); for (i = 0; i < images.length; i++) { images[i].width = images[i].width / 2; }"
     completionHandler:nil];
}

- (void)webView:(WKWebView *)webView
  decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                  decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
  DEReportMustFixIfNotMainThread();
  NSURL *toURL = navigationAction.request.URL;
  if (navigationAction.navigationType == WKNavigationTypeLinkActivated) {
    [[NSWorkspace sharedWorkspace] openURL:toURL];
    decisionHandler(WKNavigationActionPolicyCancel);
  } else {
    decisionHandler(WKNavigationActionPolicyAllow);
  }
}

@end
