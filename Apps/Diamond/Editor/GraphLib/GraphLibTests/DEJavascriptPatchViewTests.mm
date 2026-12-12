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

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <DYDesktop/DYVideoWrapper.h>
#import <EditorLib/DEDefaultPatchViewLayout.h>
#import <EditorLib/DEModelController.h>
#import <GraphLib/DEJavascriptPatchView.h>
#import <GraphLib/DEPatchView.h>
#import <Model/DEPatchModel.h>

@class DEResourceManager;
@class DEValueFormatter;

#pragma mark - Private Method Declarations

@interface DEJavascriptPatchView (TestExposure)

- (void)_restartVideoLoopIfNeeded;

@end

#pragma mark - AVPlayer Test Double

@interface _DETestAVPlayerDouble : NSObject
@property (nonatomic, assign) NSInteger playCallCount;
@property (nonatomic, assign) NSInteger pauseCallCount;
@property (nonatomic, assign) NSInteger seekToZeroCallCount;
@end

@implementation _DETestAVPlayerDouble

- (void)play
{
  _playCallCount++;
}

- (void)pause
{
  _pauseCallCount++;
}

- (void)seekToTime:(CMTime)time
{
  if (CMTIME_COMPARE_INLINE(time, ==, kCMTimeZero)) {
    _seekToZeroCallCount++;
  }
}

@end

#pragma mark - Test Class

@interface DEJavascriptPatchViewTests : XCTestCase
@end

@implementation DEJavascriptPatchViewTests {
  DEJavascriptPatchView *_view;
  id _mockPatch;
  id _mockDelegate;
  id _mockModelController;
  id _mockVideoPlayer;
}

- (void)setUp
{
  [super setUp];
  _mockPatch = OCMClassMock([DEPatchInstance class]);
  OCMStub([_mockPatch inputs]).andReturn(@[]);
  OCMStub([_mockPatch outputs]).andReturn(@[]);

  _mockDelegate = OCMProtocolMock(@protocol(DEPatchViewDelegate));
  _mockModelController = OCMClassMock([DEModelController class]);

  DEValueFormatter *nullFormatter = nil;
  DEResourceManager *nullManager = nil;
  _view = [[DEJavascriptPatchView alloc] initWithPatch:_mockPatch
                                              delegate:_mockDelegate
                                       modelController:_mockModelController
                                        valueFormatter:nullFormatter
                                       resourceManager:nullManager];

  // Inject a test double AVPlayer so we can verify play/pause/seek interactions.
  // In the test environment, the video URL from the bundle is not available,
  // so _processingVideoPlayer would be nil. We inject a test double to test behavior.
  _mockVideoPlayer = [_DETestAVPlayerDouble new];
  [_view setValue:_mockVideoPlayer forKey:@"_processingVideoPlayer"];
}

- (void)tearDown
{
  [_mockModelController stopMocking];
  [_mockPatch stopMocking];
  _view = nil;
  [super tearDown];
}

#pragma mark - setupViewsAndLayers

- (void)testSetupViewsAndLayers_ConfiguresProcessingIndicatorCorrectly
{
  // The processing indicator should be created during init with proper configuration
  DYVideoWrapper *indicator = [_view valueForKey:@"_processingIndicator"];
  XCTAssertNotNil(indicator, @"Processing indicator should be created during setupViewsAndLayers");
  XCTAssertTrue(indicator.hidden, @"Processing indicator should be initially hidden");
  XCTAssertTrue(indicator.playerIsColorMask, @"Processing indicator should use color mask mode for colored animation");
  XCTAssertEqualObjects(
    indicator.videoGravity, kCAGravityResizeAspect, @"Processing indicator should use resize aspect gravity");
  XCTAssertTrue([_view.subviews containsObject:indicator], @"Processing indicator should be added as a subview");
}

#pragma mark - setIsProcessingAIRequest: (YES)

- (void)testSetIsProcessingAIRequest_WhenSettingToYES_ShowsIndicator
{
  // Act
  _view.isProcessingAIRequest = YES;

  // Assert
  DYVideoWrapper *indicator = [_view valueForKey:@"_processingIndicator"];
  XCTAssertFalse(indicator.hidden, @"Processing indicator should be visible when AI request is active");
}

- (void)testSetIsProcessingAIRequest_WhenSettingToYES_PlaysVideo
{
  // Act
  _view.isProcessingAIRequest = YES;

  // Assert
  _DETestAVPlayerDouble *player = _mockVideoPlayer;
  XCTAssertGreaterThan(player.seekToZeroCallCount, 0, @"Should seek to start when beginning AI request");
  XCTAssertGreaterThan(player.playCallCount, 0, @"Should play video when beginning AI request");
}

#pragma mark - setIsProcessingAIRequest: (NO)

- (void)testSetIsProcessingAIRequest_WhenSettingToNOAfterYES_HidesIndicator
{
  // Arrange
  _view.isProcessingAIRequest = YES;

  // Act
  _view.isProcessingAIRequest = NO;

  // Assert
  DYVideoWrapper *indicator = [_view valueForKey:@"_processingIndicator"];
  XCTAssertTrue(indicator.hidden, @"Processing indicator should be hidden when AI request is not active");
}

- (void)testSetIsProcessingAIRequest_WhenSettingToNOAfterYES_PausesVideo
{
  // Arrange
  _view.isProcessingAIRequest = YES;

  // Act
  _view.isProcessingAIRequest = NO;

  // Assert
  _DETestAVPlayerDouble *player = _mockVideoPlayer;
  XCTAssertGreaterThan(player.pauseCallCount, 0, @"Should pause video when ending AI request");
}

#pragma mark - setIsProcessingAIRequest: (early return)

- (void)testSetIsProcessingAIRequest_WhenSettingSameValueTwice_DoesNotChangeIndicator
{
  // Arrange: set to YES first
  _view.isProcessingAIRequest = YES;
  DYVideoWrapper *indicator = [_view valueForKey:@"_processingIndicator"];
  XCTAssertFalse(indicator.hidden, @"Precondition: indicator should be visible");

  // Replace with fresh test double to track new calls
  _DETestAVPlayerDouble *freshPlayer = [_DETestAVPlayerDouble new];
  [_view setValue:freshPlayer forKey:@"_processingVideoPlayer"];

  // Act: set to YES again (same value)
  _view.isProcessingAIRequest = YES;

  // Assert: no calls should have been made
  XCTAssertEqual(freshPlayer.playCallCount, 0, @"Should not play when setting same value");
  XCTAssertEqual(freshPlayer.seekToZeroCallCount, 0, @"Should not seek when setting same value");
  XCTAssertFalse(indicator.hidden, @"Indicator should remain visible when setting same value");
}

- (void)testSetIsProcessingAIRequest_WhenDefaultNOSetToNO_DoesNotCallPause
{
  // The default value is NO. Setting to NO again should be a no-op.
  _DETestAVPlayerDouble *freshPlayer = [_DETestAVPlayerDouble new];
  [_view setValue:freshPlayer forKey:@"_processingVideoPlayer"];

  // Act: set to NO (same as default)
  _view.isProcessingAIRequest = NO;

  // Assert: no calls should have been made
  XCTAssertEqual(freshPlayer.pauseCallCount, 0, @"Should not pause when setting same value");
  XCTAssertEqual(freshPlayer.playCallCount, 0, @"Should not play when setting same value");
}

#pragma mark - _restartVideoLoopIfNeeded

- (void)testRestartVideoLoopIfNeeded_WhenProcessing_RestartsVideo
{
  // Arrange
  _view.isProcessingAIRequest = YES;

  // Replace with fresh test double to track new calls specifically for restart
  _DETestAVPlayerDouble *freshPlayer = [_DETestAVPlayerDouble new];
  [_view setValue:freshPlayer forKey:@"_processingVideoPlayer"];

  // Act
  [_view _restartVideoLoopIfNeeded];

  // Assert
  XCTAssertEqual(freshPlayer.seekToZeroCallCount, 1, @"Should seek to start on restart");
  XCTAssertEqual(freshPlayer.playCallCount, 1, @"Should play on restart");
}

- (void)testRestartVideoLoopIfNeeded_WhenNotProcessing_DoesNotRestartVideo
{
  // Arrange: default state is not processing
  _DETestAVPlayerDouble *freshPlayer = [_DETestAVPlayerDouble new];
  [_view setValue:freshPlayer forKey:@"_processingVideoPlayer"];

  // Act
  [_view _restartVideoLoopIfNeeded];

  // Assert: no calls should have been made
  XCTAssertEqual(freshPlayer.playCallCount, 0, @"Should not play when not processing");
  XCTAssertEqual(freshPlayer.seekToZeroCallCount, 0, @"Should not seek when not processing");
}

#pragma mark - remeasureTitleAndBackground:

- (void)testRemeasureTitleAndBackground_PositionsIndicatorWithinTitleBar
{
  // Arrange
  id mockLayout = OCMClassMock([DEDefaultPatchViewLayout class]);
  CGRect titleBarFrame = CGRectMake(10, 20, 200, 30);
  OCMStub([mockLayout titleBackgroundViewFrame]).andReturn(titleBarFrame);

  // Act
  [_view remeasureTitleAndBackground:mockLayout];

  // Assert: indicator should be right-aligned and vertically centered within the title bar
  DYVideoWrapper *indicator = [_view valueForKey:@"_processingIndicator"];
  CGRect indicatorFrame = indicator.frame;

  // Indicator should be a square
  XCTAssertEqualWithAccuracy(
    indicatorFrame.size.width, indicatorFrame.size.height, 0.01, @"Indicator should be square");
  XCTAssertGreaterThan(indicatorFrame.size.width, 0, @"Indicator should have positive size");

  // Indicator should be right-aligned within the title bar (right edge inside title bar)
  XCTAssertLessThanOrEqual(CGRectGetMaxX(indicatorFrame),
                           CGRectGetMaxX(titleBarFrame),
                           @"Indicator right edge should not exceed title bar right edge");
  XCTAssertGreaterThan(CGRectGetMinX(indicatorFrame),
                       CGRectGetMidX(titleBarFrame),
                       @"Indicator should be in the right half of the title bar");

  // Indicator should be vertically centered within the title bar
  CGFloat indicatorCenterY = CGRectGetMidY(indicatorFrame);
  CGFloat titleBarCenterY = CGRectGetMidY(titleBarFrame);
  XCTAssertEqualWithAccuracy(
    indicatorCenterY, titleBarCenterY, 1.0, @"Indicator should be vertically centered in the title bar");

  [mockLayout stopMocking];
}

@end
