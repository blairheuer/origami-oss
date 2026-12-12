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

#import "DERecordSettingsView.h"

#import <AVFoundation/AVFoundation.h>

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPopupButton.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DEDisclosureArrowView.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <PixelcloudCore/DEPixelcloudUploadWarning.h>
#import <DiamondPreferences/DEPreferences.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>

#import "DERecordSourceConfig.h"

@interface DERecordSettingsView () <NSMenuDelegate>
@end

@implementation DERecordSettingsView {
  DERecordSourceConfig _sourceConfig;
  DYView *_containerView;
  DYContainer *_root;
  DYContainer *_warningContainer;
  DYLabel *_warningLabel;

  DYContainer *_codecContainer;
  DYContainer *_qualityContainer;
  DEDisclosureArrowView *_disclosureArrowView;
}

- (instancetype)initWithDevice:(DEDeviceInfo *)device sourceConfig:(const DERecordSourceConfig &)sourceConfig
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _sourceConfig = sourceConfig;

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentTop;
  _root.size = [DYSize W:[DYDimension Fixed:324.] H:DYDimension.Auto];
  _root.paddings = [DYEdgeInsets Vertical:3];

  DYLabel *title = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Record", @"Title for record settings window.")
                                   attributes:@{
                                     NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                     NSForegroundColorAttributeName : [NSColor colorWithWhite:196. / 255. alpha:1.0],
                                     NSParagraphStyleAttributeName : [DYLabel centeredParagraph]
                                   }]];

  auto titleNode = [DYNode newWithView:title];
  titleNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  titleNode.margins = [DYEdgeInsets Bottom:11];
  [_root addChild:titleNode];

  // Warning view.
  {
    DYView *warningView = [DYView new];
    warningView.backgroundColor = [NSColor colorWithWhite:1. alpha:.9];
    warningView.layer.masksToBounds = YES;
    warningView.layer.cornerRadius = 4;

    _warningContainer = [DYContainer newWithView:warningView];
    _warningContainer.direction = DYContainerDirectionHorizontal;
    _warningContainer.alignment = DYAlignmentCenter;
    _warningContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    _warningContainer.paddings = [DYEdgeInsets T:8 R:8 B:8 L:12];
    _warningContainer.margins = [DYEdgeInsets Horizontal:20];
    _warningContainer.enable = NO;

    DYImageView *image = [DYImageView new];
    DYNode *imgNode = [DYNode newWithView:image];
    imgNode.size = [DYSize W:[DYDimension Fixed:25] H:[DYDimension Fixed:19]];
    [_warningContainer addChild:imgNode];

    NSImage *warningImg = [NSImage imageWithSystemSymbolName:@"exclamationmark.triangle.fill"
                                    accessibilityDescription:@"warning"];
    NSImageSymbolConfiguration *config =
      [NSImageSymbolConfiguration configurationWithPointSize:20.
                                                      weight:NSFontWeightRegular
                                                       scale:NSImageSymbolScaleSmall];

    image.image = [warningImg imageWithSymbolConfiguration:config];
    image.contentTintColor = [NSColor colorWithRed:230. / 255. green:180.0 / 255. blue:12.0 / 255. alpha:1.];

    _warningLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
    auto labelNode = [DYNode newWithView:_warningLabel];
    labelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    labelNode.margins = [DYEdgeInsets Left:11];
    [_warningContainer addChild:labelNode];
    [_root addChild:_warningContainer];
  }

  DYDimension *const fixedLabelDimension = [DYDimension Percentage:19];

  // Video source
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:12 R:20 B:0 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentLeft;
    [_root addChild:hContainer];

    DYLabel *sourceLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(
                                                  @"Video:", @"Label for recording source selection dropdown menu.")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                       NSForegroundColorAttributeName : [NSColor whiteColor],
                                     }]];

    auto labelNode = [DYNode newWithView:sourceLabel];
    labelNode.size = [DYSize W:fixedLabelDimension H:DYDimension.Auto];
    [hContainer addChild:labelNode];

    auto source = [DYPopupButton new];
    source.autoenablesItems = NO;
    source.menu.delegate = self;

    auto popupNode = [DYNode newWithView:source];
    popupNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [hContainer addChild:popupNode];

    NSString *screenOnly = NSLocalizedString(@"Screen Only", @"Recording option for only recording the device screen.");
    NSString *screenOnlyTitle = [NSString stringWithFormat:@"%@ %@", device.displayName, screenOnly];
    NSMenuItem *screenOnlyItem = [[NSMenuItem alloc] initWithTitle:screenOnlyTitle action:nil keyEquivalent:@""];
    screenOnlyItem.tag = DERecordSourceScreenOnly;
    screenOnlyItem.target = self;
    screenOnlyItem.action = @selector(selectSource:);
    [source.menu addItem:screenOnlyItem];

    NSString *deviceAndScreen =
      NSLocalizedString(@"Device and Screen", @"Recording option for only recording the device and screen.");
    NSString *deviceTitle = [NSString stringWithFormat:@"%@ %@", device.displayName, deviceAndScreen];
    NSMenuItem *deviceItem = [[NSMenuItem alloc] initWithTitle:deviceTitle action:nil keyEquivalent:@""];
    deviceItem.tag = DERecordSourceDeviceAndScreen;
    deviceItem.target = self;
    deviceItem.action = @selector(selectSource:);
    [source.menu addItem:deviceItem];

    NSString *fullscreenTitle =
      NSLocalizedString(@"Full Screen", @"Recording option for recording entire computer screen.");
    NSMenuItem *fullscreenItem = [[NSMenuItem alloc] initWithTitle:fullscreenTitle action:nil keyEquivalent:@""];
    fullscreenItem.tag = DERecordSourceFullScreen;
    fullscreenItem.target = self;
    fullscreenItem.action = @selector(selectSource:);
    [source.menu addItem:fullscreenItem];

    NSInteger idx = [source.menu indexOfItemWithTag:_sourceConfig.source];
    [source selectItemAtIndex:idx];
  }

  // Audio source
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:12 R:20 B:0 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentLeft;
    [_root addChild:hContainer];

    DYLabel *sourceLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(
                                                  @"Audio:", @"Label for recording source selection dropdown menu.")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                       NSForegroundColorAttributeName : [NSColor whiteColor],
                                     }]];

    auto labelNode = [DYNode newWithView:sourceLabel];
    labelNode.size = [DYSize W:fixedLabelDimension H:DYDimension.Auto];
    [hContainer addChild:labelNode];

    auto source = [DYPopupButton new];
    source.autoenablesItems = NO;
    source.menu.delegate = self;

    auto popupNode = [DYNode newWithView:source];
    popupNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [hContainer addChild:popupNode];

    NSString *noAudioTitle = NSLocalizedString(@"No Audio", @"Audio recording option for no audio recording.");
    NSMenuItem *noAudioItem = [[NSMenuItem alloc] initWithTitle:noAudioTitle action:nil keyEquivalent:@""];
    noAudioItem.target = self;
    noAudioItem.action = @selector(selectAudioSource:);
    [source.menu addItem:noAudioItem];

    __block NSUInteger selectedIndex = 0; // Default to "no audio" above

    // Grab the preferred device so that we can see if any of the current devices are the preferred device
    AVCaptureDevice *preferredDevice =
      sourceConfig.audioDeviceID ? [AVCaptureDevice deviceWithUniqueID:sourceConfig.audioDeviceID] : nil;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    // TODO: migrate off of deprecated devicesWithMediaType:
    auto audioDevices = [AVCaptureDevice devicesWithMediaType:AVMediaTypeAudio];
#pragma clang diagnostic pop
    [audioDevices
      enumerateObjectsUsingBlock:^(AVCaptureDevice *_Nonnull audioDevice, NSUInteger idx, BOOL *_Nonnull stop) {
        NSMenuItem *audioDeviceItem = [[NSMenuItem alloc] initWithTitle:audioDevice.localizedName
                                                                 action:nil
                                                          keyEquivalent:@""];
        audioDeviceItem.representedObject = audioDevice;
        audioDeviceItem.target = self;
        audioDeviceItem.action = @selector(selectAudioSource:);
        [source.menu addItem:audioDeviceItem];

        if (audioDevice == preferredDevice) {
          selectedIndex = idx + 1; // 0 is the "no audio" above
        }
      }];

    // If we had a preferred device but did not end up finding it, make sure
    // to clear it out by reseting to no source.
    if (preferredDevice && selectedIndex == 0) {
      DEReportMustFix(@"We had a preferred audio device to use, but it was not an option.");
      [self selectSource:noAudioItem];
    }

    [source selectItemAtIndex:selectedIndex];
  }

  // Advanced settings disclosure indicator.
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:8 R:20 B:0 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentLeft;
    [_root addChild:hContainer];

    DESimpleClickGestureRecognizer *clickGestureRecognizer =
      [[DESimpleClickGestureRecognizer alloc] initWithTarget:self action:@selector(toggleAdvancedSettings:)];
    [hContainerView addGestureRecognizer:clickGestureRecognizer];

    auto arrowContainer = [DYContainer newWithView:[DYView new]];
    arrowContainer.size = [DYSize W:fixedLabelDimension H:[DYDimension Fixed:16.]];
    arrowContainer.direction = DYContainerDirectionHorizontal;
    arrowContainer.alignment = DYAlignmentRight;
    arrowContainer.paddings = [DYEdgeInsets Right:10];
    [hContainer addChild:arrowContainer];

    _disclosureArrowView = [[DEDisclosureArrowView alloc] initWithFrame:NSZeroRect];
    auto arrowNode = [DYNode newWithView:(id<DYViewProtocol>)_disclosureArrowView];
    arrowNode.size = [DYSize W:[DYDimension Fixed:16.] H:[DYDimension Fixed:16.]];
    [arrowContainer addChild:arrowNode];

    DYLabel *label = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Advanced",
                                                                  @"Label for showing advanced recording settings.")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeRecordingAdvancedSettingsFont],
                                       NSForegroundColorAttributeName : [NSColor whiteColor],
                                     }]];

    auto labelNode = [DYNode newWithView:label];
    labelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [hContainer addChild:labelNode];
  }

  // Video Quality
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:12 R:20 B:0 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentLeft;
    [_root addChild:hContainer];
    _qualityContainer = hContainer;
    _qualityContainer.enable = NO;

    DYLabel *sourceLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(
                                                  @"Quality:", @"Label for recording quality selection dropdown menu.")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                       NSForegroundColorAttributeName : [NSColor whiteColor],
                                     }]];

    auto labelNode = [DYNode newWithView:sourceLabel];
    labelNode.size = [DYSize W:fixedLabelDimension H:DYDimension.Auto];
    [hContainer addChild:labelNode];

    auto source = [DYPopupButton new];
    source.autoenablesItems = NO;
    source.menu.delegate = self;

    auto popupNode = [DYNode newWithView:source];
    popupNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [hContainer addChild:popupNode];

    NSMenuItem *highQualityItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"High", @"Recording option for high quality")
                                 action:nil
                          keyEquivalent:@""];
    highQualityItem.tag = DERecordingQualityHigh;
    highQualityItem.target = self;
    highQualityItem.action = @selector(selectQuality:);
    [source.menu addItem:highQualityItem];

    NSMenuItem *midQualityItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Medium", @"Recording option for high quality")
                                 action:nil
                          keyEquivalent:@""];
    midQualityItem.tag = DERecordingQualityMedium;
    midQualityItem.target = self;
    midQualityItem.action = @selector(selectQuality:);
    [source.menu addItem:midQualityItem];

    NSMenuItem *lowQualityItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Low", @"Recording option for high quality")
                                 action:nil
                          keyEquivalent:@""];
    lowQualityItem.tag = DERecordingQualityLow;
    lowQualityItem.target = self;
    lowQualityItem.action = @selector(selectQuality:);
    [source.menu addItem:lowQualityItem];

    NSInteger idx = [source.menu indexOfItemWithTag:_sourceConfig.quality];
    [source selectItemAtIndex:idx];
  }

  // Video Codec
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:12 R:20 B:0 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentLeft;
    [_root addChild:hContainer];
    _codecContainer = hContainer;
    _codecContainer.enable = NO;

    DYLabel *sourceLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Codec:",
                                                                  @"Label for recording codec selection dropdown menu.")
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                       NSForegroundColorAttributeName : [NSColor whiteColor],
                                     }]];

    auto labelNode = [DYNode newWithView:sourceLabel];
    labelNode.size = [DYSize W:fixedLabelDimension H:DYDimension.Auto];
    [hContainer addChild:labelNode];

    auto source = [DYPopupButton new];
    source.autoenablesItems = NO;
    source.menu.delegate = self;

    auto popupNode = [DYNode newWithView:source];
    popupNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    [hContainer addChild:popupNode];

    NSMenuItem *h264Item =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"h264", @"Recording option for h264 codec")
                                 action:nil
                          keyEquivalent:@""];
    h264Item.tag = DERecordCodecH264;
    h264Item.target = self;
    h264Item.action = @selector(selectCodec:);
    [source.menu addItem:h264Item];

    NSMenuItem *hevcItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"HEVC", @"Recording option for HEVC codec")
                                 action:nil
                          keyEquivalent:@""];
    hevcItem.tag = DERecordCodecH265;
    hevcItem.target = self;
    hevcItem.action = @selector(selectCodec:);
    [source.menu addItem:hevcItem];

    NSMenuItem *photoJPEGItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Photo JPEG", @"Recording option for Photo JPEG Codec")
                                 action:nil
                          keyEquivalent:@""];
    photoJPEGItem.tag = DERecordCodecPhotoJPEG;
    photoJPEGItem.target = self;
    photoJPEGItem.action = @selector(selectCodec:);
    [source.menu addItem:photoJPEGItem];

    NSMenuItem *proresItem = [[NSMenuItem alloc]
      initWithTitle:NSLocalizedString(@"Apple ProRes 4444", @"Recording option for ProRes 4444 Codec")
             action:nil
      keyEquivalent:@""];
    proresItem.tag = DERecordCodecProRes4444;
    proresItem.target = self;
    proresItem.action = @selector(selectCodec:);
    [source.menu addItem:proresItem];

    NSInteger idx = [source.menu indexOfItemWithTag:_sourceConfig.codec];
    [source selectItemAtIndex:idx];
  }

  DYView *line = [DYView new];
  line.backgroundColor = [NSColor colorWithWhite:105. / 255. alpha:1.0];

  auto lineNode = [DYNode newWithView:line];
  lineNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1]];
  lineNode.margins = [DYEdgeInsets Top:8];
  [_root addChild:lineNode];

  // Buttons (Record and Cancel)
  {
    auto hContainerView = [DYView new];
    auto hContainer = [DYContainer newWithView:hContainerView];
    hContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    hContainer.margins = [DYEdgeInsets T:3 R:20 B:10 L:20];
    hContainer.direction = DYContainerDirectionHorizontal;
    hContainer.alignment = DYAlignmentCenter;
    [_root addChild:hContainer];

    auto cancelButton = [DYPushButton new];
    cancelButton.title = NSLocalizedString(@"Done", "Button title for leaving record mode.");
    cancelButton.font = [NSFont fbeRecordingSettingsFont];
    cancelButton.target = self;
    cancelButton.action = @selector(cancelButtonClicked:);
    [cancelButton setKeyEquivalent:@"\e"]; // escape

    auto cancelNode = [DYNode newWithView:cancelButton];
    cancelNode.origin = [DYPosition X:3 Y:9];
    cancelNode.size = [DYSize W:[DYDimension Fixed:77] H:[DYDimension Fixed:28]];
    [hContainer addChild:cancelNode];

    auto recordButton = [DYPushButton new];
    recordButton.image = [self.class bundleImageNamed:@"record-button"];
    recordButton.bordered = NO;
    recordButton.target = self;
    recordButton.action = @selector(recordButtonClicked:);
    [recordButton setKeyEquivalent:@"\r"]; // return

    auto recordNode = [DYNode newWithView:recordButton];
    recordNode.size = [DYSize W:[DYDimension Fixed:38] H:[DYDimension Fixed:38]];
    [hContainer addChild:recordNode];
  }

  [self addSubview:_containerView];

  return self;
}

- (CGSize)preferredContentSize
{
  return [_root rootSizeComputingIfNecessary];
}

- (void)setUploadWarning:(DEPixelcloudUploadWarning *)uploadWarning
{
  _uploadWarning = uploadWarning;
  _warningContainer.enable = uploadWarning != nil;
  if (uploadWarning) {
    [_warningLabel setAttributedString:[self.class _attributedStringForWarning:uploadWarning]];
  }

  [_root setNeedsLayout];
  [self setNeedsDisplay:YES];
  [self.delegate recordSettingsViewSizeUpdate:self];
}

+ (NSAttributedString *)_attributedStringForWarning:(DEPixelcloudUploadWarning *)warning
{
  NSString *const warnStr = [NSString stringWithFormat:@"%@\n%@", warning.message, warning.linkTitle];
  NSMutableAttributedString *const attrString =
    [[NSMutableAttributedString alloc] initWithString:warnStr
                                           attributes:@{
                                             NSFontAttributeName : [NSFont fbeRecordingSettingsFont],
                                             NSForegroundColorAttributeName : [NSColor blackColor],
                                           }];

  const NSRange linkRange = NSMakeRange(warnStr.length - warning.linkTitle.length, warning.linkTitle.length);
  [attrString addAttribute:NSLinkAttributeName value:warning.linkURL range:linkRange];
  [attrString addAttribute:NSUnderlineStyleAttributeName value:@(NSUnderlineStyleSingle) range:linkRange];
  [attrString addAttribute:NSUnderlineColorAttributeName value:[NSColor linkColor] range:linkRange];
  return attrString;
}

- (void)selectSource:(NSMenuItem *)menuItem
{
  DERecordSource source = static_cast<DERecordSource>(menuItem.tag);

  DEPreferences.recordPreferredSource = source;
  _sourceConfig.source = source;

  [self.delegate recordSettingsView:self updatedSourceConfig:_sourceConfig];
}

- (void)selectAudioSource:(NSMenuItem *)menuItem
{
  AVCaptureDevice *audioDevice = menuItem.representedObject;
  NSString *deviceID = audioDevice.uniqueID;

  DEPreferences.recordPreferredAudioDevice = deviceID;
  _sourceConfig.audioDeviceID = deviceID;

  [self.delegate recordSettingsView:self updatedSourceConfig:_sourceConfig];
}

- (void)selectQuality:(NSMenuItem *)menuItem
{
  DERecordingQuality quality = static_cast<DERecordingQuality>(menuItem.tag);

  DEPreferences.recordPreferredQuality = quality;
  _sourceConfig.quality = quality;

  [self.delegate recordSettingsView:self updatedSourceConfig:_sourceConfig];
}

- (void)selectCodec:(NSMenuItem *)menuItem
{
  DERecordCodec codec = static_cast<DERecordCodec>(menuItem.tag);

  DEPreferences.recordPreferredCodec = codec;
  _sourceConfig.codec = codec;

  [self.delegate recordSettingsView:self updatedSourceConfig:_sourceConfig];
}

- (void)toggleAdvancedSettings:(DESimpleClickGestureRecognizer *)sender
{
  _codecContainer.enable = !_codecContainer.enable;
  _qualityContainer.enable = !_qualityContainer.enable;

  _disclosureArrowView.progress = _codecContainer.enable ? 1.0 : 0.0;

  [_root setNeedsLayout];
  [self setNeedsDisplay:YES];

  [self.delegate recordSettingsViewSizeUpdate:self];
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)cancelButtonClicked:(id)sender
{
  [self.delegate recordSettingsViewShouldCancel:self];
}

- (void)recordButtonClicked:(id)sender
{
  [self.delegate recordSettingsViewShouldRecord:self];
}

@end
