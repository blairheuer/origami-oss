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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreLayerWriter.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EditorLib/DESemaphoreTextLayerWriter.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <EditorRemodel/DESemaphoreWriterPatchSelection.h>
#import <Model/DECommonPatches.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/text/DTTextBuilder.h>

using diamond::engine::RenderLayer;
using diamond::engine::RenderLayerHierarchy;
using diamond::engine::FloatVec2;
using diamond::engine::GradientColor;
using diamond::engine::TextSettings;

@interface DESemaphoreTextLayerWriterTests : XCTestCase
@end

@implementation DESemaphoreTextLayerWriterTests

#pragma mark - Helpers

- (DESemaphoreTextLayerWriter *)_writerWithRelativeTo:(FloatVec2)relativeTo
                                                 text:(std::optional<TextSettings>)text
                                          screenScale:(CGFloat)screenScale
                                      foregroundColor:(GradientColor)foregroundColor
{
  RenderLayer renderLayer;
  renderLayer.relativeTo = relativeTo;
  renderLayer.text = text;
  renderLayer.scale = {1.0, 1.0, 1.0};
  renderLayer.foregroundColor = foregroundColor;

  RenderLayerHierarchy hierarchy;

  id mockDevice = OCMClassMock([DEDeviceInfo class]);
  OCMStub([mockDevice screenScale]).andReturn(screenScale);

  id mockState = OCMClassMock([DESemaphoreWriterState class]);
  OCMStub([mockState device]).andReturn(mockDevice);
  CGVector inheritedScale = {1.0, 1.0};
  OCMStub([mockState inheritedScale]).andReturn(inheritedScale);

  id mockPatchSelection = OCMClassMock([DESemaphoreWriterPatchSelection class]);

  DESemaphoreTextLayerWriter *writer = [[DESemaphoreTextLayerWriter alloc] initWithState:mockState
                                                                    targetPatchSelection:mockPatchSelection
                                                                    sourcePatchSelection:mockPatchSelection
                                                                             renderLayer:renderLayer
                                                                               hierarchy:hierarchy];
  return writer;
}

- (DESemaphoreTextLayerWriter *)_writerWithRelativeTo:(FloatVec2)relativeTo text:(std::optional<TextSettings>)text
{
  return [self _writerWithRelativeTo:relativeTo
                                text:text
                         screenScale:1.0
                     foregroundColor:GradientColor({0.0, 0.0, 0.0, 1.0})];
}

- (TextSettings)_defaultTextSettings
{
  TextSettings textSettings;
  textSettings.text = "Hello";
  textSettings.fontName = "Helvetica";
  textSettings.fontSize = 14.0;
  textSettings.lineHeight = 18.0;
  textSettings.paragraphSpacing = 0.0;
  textSettings.characterSpacing = kDTTextAutoCharacterSpacingSentinelValue;
  return textSettings;
}

#pragma mark - customAttributes

- (void)testCustomAttributes_WhenTextHasNoValue_ReturnsNil
{
  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:std::nullopt];
  NSDictionary *attributes = [writer customAttributes];
  XCTAssertNil(attributes, @"customAttributes should return nil when text has no value");
}

- (void)testCustomAttributes_WhenCharacterSpacingIsNotSentinel_IncludesCharacterSpacing
{
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.fontSize = 16.0;
  textSettings.lineHeight = 20.0;
  textSettings.characterSpacing = 2.0;

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertNotNil(attributes[kDESemaphoreKeyTextCharacterSpacing],
                  @"Should include character spacing when not sentinel value");
  XCTAssertEqualWithAccuracy([attributes[kDESemaphoreKeyTextCharacterSpacing] doubleValue],
                             2.0,
                             0.001,
                             @"Character spacing should match the configured value times maxScaleFactor");
}

- (void)testCustomAttributes_WhenCharacterSpacingIsSentinel_ExcludesCharacterSpacing
{
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.fontSize = 16.0;
  textSettings.lineHeight = 20.0;

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertNil(attributes[kDESemaphoreKeyTextCharacterSpacing],
               @"Should not include character spacing when it equals the sentinel value");
}

- (void)testCustomAttributes_FontWeightMappedFromFontTraits
{
  // _semaphoreFontWeight: extracts font traits and maps to CSS weight values.
  // Helvetica (regular) should map to CSS weight 400.
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.fontName = "Helvetica";

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  NSNumber *fontWeight = attributes[kDESemaphoreKeyTextFontWeight];
  XCTAssertNotNil(fontWeight, @"Font weight should be present");
  XCTAssertEqualObjects(fontWeight, @400, @"Helvetica (regular weight) should map to CSS weight 400");
}

- (void)testCustomAttributes_FontSizeScaledByMaxScaleFactor
{
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.fontSize = 16.0;
  textSettings.lineHeight = 20.0;
  textSettings.paragraphSpacing = 5.0;

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5}
                                                              text:textSettings
                                                       screenScale:2.0
                                                   foregroundColor:GradientColor({1.0, 0.0, 0.0, 1.0})];

  NSDictionary *attributes = [writer customAttributes];
  // maxScaleFactor = max(1.0*1.0*2.0, 1.0*1.0*2.0) = 2.0
  XCTAssertEqualWithAccuracy([attributes[kDESemaphoreKeyTextFontSize] doubleValue],
                             32.0,
                             0.001,
                             @"Font size should be scaled by maxScaleFactor (16 * 2.0 = 32)");
  XCTAssertEqualWithAccuracy([attributes[kDESemaphoreKeyTextLineSpacing] doubleValue],
                             40.0,
                             0.001,
                             @"Line spacing should be scaled by maxScaleFactor (20 * 2.0 = 40)");
  XCTAssertEqualWithAccuracy([attributes[kDESemaphoreKeyTextParagraphSpacing] doubleValue],
                             10.0,
                             0.001,
                             @"Paragraph spacing should be scaled by maxScaleFactor (5 * 2.0 = 10)");
}

#pragma mark - Alignment

- (void)testCustomAttributes_WhenRelativeToXLessThanOneThird_AlignmentIsLeft
{
  TextSettings textSettings = [self _defaultTextSettings];

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.0, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertEqualObjects(attributes[kDESemaphoreKeyTextAlignment],
                        kDESemaphoreTextAlignmentLeft,
                        @"Alignment should be left when relativeTo.x < 1/3");
}

- (void)testCustomAttributes_WhenRelativeToXGreaterThanTwoThirds_AlignmentIsRight
{
  TextSettings textSettings = [self _defaultTextSettings];

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{1.0, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertEqualObjects(attributes[kDESemaphoreKeyTextAlignment],
                        kDESemaphoreTextAlignmentRight,
                        @"Alignment should be right when relativeTo.x > 2/3");
}

- (void)testCustomAttributes_WhenRelativeToXBetweenOneThirdAndTwoThirds_AlignmentIsCenter
{
  TextSettings textSettings = [self _defaultTextSettings];

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertEqualObjects(attributes[kDESemaphoreKeyTextAlignment],
                        kDESemaphoreTextAlignmentCenter,
                        @"Alignment should be center when relativeTo.x is between 1/3 and 2/3");
}

#pragma mark - System Font Name Mapping

- (void)testCustomAttributes_WhenSystemFont_FontNameIsTransformed
{
  // _semaphoreFontName: maps "System-*" fonts to platform-specific names.
  // Verify the mapping strips the "System" prefix.
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.fontName = "System-Regular";
  textSettings.fontSize = 14.0;

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  NSString *fontName = attributes[kDESemaphoreKeyTextFontName];
  XCTAssertNotNil(fontName, @"Font name should not be nil");
  XCTAssertFalse([fontName hasPrefix:@"System"],
                 @"System font prefix should be mapped to a platform-specific font name, got: %@",
                 fontName);
}

- (void)testCustomAttributes_WhenCharacterSpacingIsNotSentinel_ScaledByMaxScaleFactor
{
  // Verify characterSpacing is multiplied by maxScaleFactor, not just passed through.
  TextSettings textSettings = [self _defaultTextSettings];
  textSettings.characterSpacing = 3.0;

  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{0.5, 0.5}
                                                              text:textSettings
                                                       screenScale:2.0
                                                   foregroundColor:GradientColor({0.0, 0.0, 0.0, 1.0})];

  NSDictionary *attributes = [writer customAttributes];
  // maxScaleFactor = 2.0, so characterSpacing = 3.0 * 2.0 = 6.0
  XCTAssertEqualWithAccuracy([attributes[kDESemaphoreKeyTextCharacterSpacing] doubleValue],
                             6.0,
                             0.001,
                             @"Character spacing should be scaled by maxScaleFactor (3.0 * 2.0 = 6.0)");
}

#pragma mark - Alignment Boundary Tests

- (void)testCustomAttributes_WhenRelativeToXAtExactlyOneThird_AlignmentIsCenter
{
  TextSettings textSettings = [self _defaultTextSettings];

  // At exactly 1/3, the condition is NOT < 1/3, so it falls through to center
  // Use double division to match the source code's `1.0 / 3` comparison precision
  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{1.0 / 3.0, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertEqualObjects(attributes[kDESemaphoreKeyTextAlignment],
                        kDESemaphoreTextAlignmentCenter,
                        @"At exactly 1/3, alignment should be center (not left)");
}

- (void)testCustomAttributes_WhenRelativeToXAtExactlyTwoThirds_AlignmentIsCenter
{
  TextSettings textSettings = [self _defaultTextSettings];

  // At exactly 2/3, the condition is NOT > 2/3, so it falls through to center
  // Use double division to match the source code's `2.0 / 3` comparison precision
  DESemaphoreTextLayerWriter *writer = [self _writerWithRelativeTo:{2.0 / 3.0, 0.5} text:textSettings];

  NSDictionary *attributes = [writer customAttributes];
  XCTAssertEqualObjects(attributes[kDESemaphoreKeyTextAlignment],
                        kDESemaphoreTextAlignmentCenter,
                        @"At exactly 2/3, alignment should be center (not right)");
}

@end
