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

#import <XCTest/XCTest.h>

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreHelper.h>
#import <EditorLib/DESemaphoreReader.h>
#import <EditorLib/DESemaphoreSerialization.h>
#import <EditorLib/DESemaphoreSource.h>
#import <EditorLib/NSError+DESemaphoreError.h>
#import <EditorLib/NSError+DESemaphoreWarning.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPathModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <Semaphore/Semaphore-Swift.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/render_layer_enums.h>
#import <diamond/foundation/types.h>

@interface DESemaphoreReaderTests : XCTestCase
@end

@implementation DESemaphoreReaderTests

#pragma mark - JSON Loader

+ (NSURL *)testDocumentURL:(NSString *)documentName
{
  return [[NSBundle bundleForClass:self.class] URLForResource:documentName
                                                withExtension:@"semaphore.json"
                                                 subdirectory:@"TestData"];
}

+ (NSArray *)semaphoreInTestDocument:(NSString *)documentName source:(NSString **)source
{
  NSURL *testDocumentURL = [self testDocumentURL:documentName];
  NSData *testData = [NSData dataWithContentsOfURL:testDocumentURL];
  return [DESemaphoreSerialization commandsFromJSONData:testData pasteSource:source versionNumberString:nil stats:nil];
}

#pragma mark - Helpers

+ (DEInsertionModel *)currentInsertionModel
{
  return [DEInsertionModel modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierCreate()
                                                          patchGraph:nil
                                                      layerHierarchy:nil]];
}

- (void)processSemaphoreDocument:(NSString *)document callback:(DESemaphoreReaderCallback)callback
{
  [self processSemaphoreDocument:document patchLibrary:[DEPatchLibrary readOnlyTestPatchLibrary] callback:callback];
}

- (void)processSemaphoreDocument:(NSString *)document
                    patchLibrary:(DEPatchLibrary *)patchLibrary
                        callback:(DESemaphoreReaderCallback)callback
{
  dispatch_semaphore_t await = dispatch_semaphore_create(0);
  NSString *sourceString;
  auto *semaphore = [self.class semaphoreInTestDocument:document source:&sourceString];
  DESemaphoreSource source = deSemaphoreSourceFromString(sourceString.length ? sourceString : kDESemaphoreSourceSketch);
  [DESemaphoreReader processSemaphore:semaphore
                         patchLibrary:patchLibrary
                               device:nil
               anchorCenterRootLayers:NO
                    insertionPosition:CGPointZero
                 useInsertionPosition:NO
               useScreensForArtboards:NO
                   originForArtboards:CGPointZero
                               source:source
                             callback:^(DEInsertionModel *insertionModel,
                                        NSArray<DEProspectiveResource *> *prospectiveResources,
                                        NSArray<NSError *> *warnings,
                                        NSError *error) {
                               callback(insertionModel, prospectiveResources, warnings, error);
                               dispatch_semaphore_signal(await);
                             }];
  if (dispatch_semaphore_wait(await, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC)) != 0) {
    XCTFail(@"Timed out waiting to process semaphore.");
  }
}

#pragma mark - Tests

- (void)testFigmaStackMetadataAppliesWithoutLayout
{
  DESemaphoreGroupLayer *const layer = [DESemaphoreGroupLayer new];
  DESemaphoreLayerMetadata *const metadata = [DESemaphoreLayerMetadata new];
  DESemaphoreLayerMetadataLayout *const layoutMetadata = [DESemaphoreLayerMetadataLayout new];
  layoutMetadata.stack = kDESemaphoreLayoutStackLastOnTop;
  metadata.layout = layoutMetadata;
  layer.metadata = metadata;

  XCTAssertEqual(deSemaphoreLayerSublayerStacking(layer, DESemaphoreSourceFigma),
                 diamond::engine::SublayerStacking::LastOnTop);
}

- (void)testSemaphoreReaderErrors
{
  DESemaphoreReaderCallback (^shouldError)(
    DESemaphoreErrorCode errorCode, NSString *docName) = ^DESemaphoreReaderCallback(DESemaphoreErrorCode errorCode,
                                                                                    NSString *docName) {
    return ^(DEInsertionModel *insertionModel,
             NSArray<DEProspectiveResource *> *prospectiveResources,
             NSArray<NSError *> *warnings,
             NSError *error) {
      XCTAssertNotNil(error, @"[%@] Expected error but got nil", docName);
      XCTAssertEqual(
        error.code, errorCode, @"[%@] Expected error code %ld but got %ld", docName, (long)errorCode, (long)error.code);
      XCTAssertNil(insertionModel, @"[%@] Expected nil insertionModel", docName);
      XCTAssertNil(prospectiveResources, @"[%@] Expected nil prospectiveResources", docName);
    };
  };

  // General

  // DESemaphoreErrorCodeInitFailed => would require exhausting memory
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorNoSemaphoreData"
                        callback:shouldError(DESemaphoreErrorCodeNoSemaphoreData, @"NoSemaphoreData")];
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorVersionBelowMinimum"
                        callback:shouldError(DESemaphoreErrorCodeVersionBelowMinimum, @"VersionBelowMinimum")];
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorVersionAboveMaximum"
                        callback:shouldError(DESemaphoreErrorCodeVersionAboveMaximum, @"VersionAboveMaximum")];
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorVersionMissing"
                        callback:shouldError(DESemaphoreErrorCodeNoSemaphoreData, @"VersionMissing")];

  // Images

  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorImageInvalidIdentifier"
                        callback:shouldError(DESemaphoreErrorCodeImageInvalidIdentifier, @"ImageInvalidIdentifier")];
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorImageWithIdentifierNotFound"
                        callback:shouldError(DESemaphoreErrorCodeImageWithIdentifierNotFound,
                                             @"ImageWithIdentifierNotFound")];
  // DESemaphoreErrorCodeImageUploadToEngineFailed => would require having engine fake failure

  // Layers

  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorNoFrame"
                        callback:shouldError(DESemaphoreErrorCodeNoSemaphoreData, @"NoFrame")];
  // DESemaphoreErrorCodeNoPortWithTagOnPatchWithPrototype => would require logic error in reader
}

- (void)testSemaphoreReaderWarnings
{
  DESemaphoreReaderCallback (^shouldWarn)(NSArray *expectedWarningCodes) =
    ^DESemaphoreReaderCallback(NSArray *expectedWarningCodes) {
      return ^(DEInsertionModel *insertionModel,
               NSArray<DEProspectiveResource *> *prospectiveResources,
               NSArray<NSError *> *warnings,
               NSError *error) {
        XCTAssertNil(error);
        XCTAssertNotNil(insertionModel);
        XCTAssertNotNil(prospectiveResources);

        NSArray *actualWarningCodes = [warnings map:^id(NSError *warning) {
          // Ignore the missing font warning because we do not have any tests for
          // it and it is dependent on the system running this having the fonts,
          // so sometimes we get this and sometimes we don't.
          if (warning.code == DESemaphoreWarningCodeMissingFont) {
            return nil;
          }
          return @(warning.code);
        }]
          ?: @[];

        NSMutableArray *extraWarningCodes = [actualWarningCodes mutableCopy];
        [extraWarningCodes removeObjectsInArray:expectedWarningCodes];
        XCTAssertEqualObjects([extraWarningCodes copy], @[], @"Unexpected warning codes returned.");

        NSMutableArray *missingWarningCodes = [expectedWarningCodes mutableCopy];
        [missingWarningCodes removeObjectsInArray:actualWarningCodes];
        XCTAssertEqualObjects([missingWarningCodes copy], @[], @"Expected warning codes missing.");
      };
    };

  // Borders

  [self processSemaphoreDocument:@"TestSemaphoreWarningUnsupportedBorderForLayerType"
                        callback:shouldWarn(@[ @(DESemaphoreWarningCodeUnsupportedBorderForLayerType) ])];
  [self processSemaphoreDocument:@"TestSemaphoreWarningUnsupportedBorderGradient" callback:shouldWarn(@[])];
  [self processSemaphoreDocument:@"TestSemaphoreWarningUnsupportedBorderType"
                        callback:shouldWarn(@[ @(DESemaphoreWarningCodeUnsupportedBorderType) ])];

  // Shadows

  [self processSemaphoreDocument:@"TestSemaphoreWarningInnerShadows"
                        callback:shouldWarn(@[ @(DESemaphoreWarningCodeInnerShadows) ])];
  [self processSemaphoreDocument:@"TestSemaphoreWarningMultipleShadows"
                        callback:shouldWarn(@[ @(DESemaphoreWarningCodeMultipleShadows) ])];

  // Masking

  [self processSemaphoreDocument:@"TestSemaphoreWarningInvalidMask"
                        callback:shouldWarn(@[ @(DESemaphoreWarningCodeInvalidMask) ])];

  // Images

  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorImageDataMissing"
                        callback:shouldWarn(@[ @(DESemaphoreErrorCodeImageNotProvided) ])];
  [self processSemaphoreDocument:@"TestSemaphoreReaderErrorImageDecodingFailed"
                        callback:shouldWarn(@[ @(DESemaphoreErrorCodeImageDecodingFailed) ])];
}

- (void)testSemaphoreReaderBasicGlyph
{
  [self processSemaphoreDocument:@"TestSemaphoreReaderBasicGlyph"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);

                          // Check Resources
                          XCTAssertEqual(prospectiveResources.count, 1, @"Expected to have on prospective image.");
                          DEProspectiveResource *image = prospectiveResources.firstObject;

                          // Check Inserted Image Patch and Ports
                          DEPatchContainer *root = insertionModel.patch;
                          XCTAssertEqual(root.patchGraph.patches.count, 1, @"Expected to insert one subpatch.");

                          DEPatchInstance *layerPatch = root.patchGraph.patches.firstObject;
                          XCTAssertEqualObjects(
                            DEPatchPrototypeImageLayer, layerPatch.prototype, @"Expected to insert an image layer.");

                          NSDictionary *values = insertionModel.values;

                          void (^testPort)(DEIdentifier, DEValue *) =
                            ^void(DEIdentifier portTag, DEValue *expectedValue) {
                              DEPortModel *port = [layerPatch findInputPortWithTag:portTag];
                              DEValue *actualValue = values[@(port.identifier)];
                              XCTAssertNotNil(port);
                              XCTAssertEqualObjects(actualValue, expectedValue);
                            };

                          testPort(DELayerPortTag::Image, [DEValue valueWithImage:image.opaque]);
                          testPort(DELayerPortTag::Position, [DEValue valueWithFloatVec2: {0., 0.}]);
                          testPort(DELayerPortTag::Size,
                                   [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({24., 24.})]);
                          testPort(DELayerPortTag::Rotation, [DEValue valueWithFloatVec3: {0., 0., 0.}]);
                          testPort(DELayerPortTag::Opacity, [DEValue valueWithFloat:1.]);
                          testPort(DELayerPortTag::BlendMode,
                                   [DEValue valueWithInteger:(DEInteger)diamond::engine::BlendMode::Multiply]);
                        }];
}

- (void)testFigmaProgressiveBackgroundBlurConnectsMaskAndEffect
{
  DEPatchLibrary *const patchLibrary = [DEPatchLibrary
    loadTestPatchLibraryWithPatchesAtPaths:@[ @"origami.origami-system/patches/origami.BackgroundEffect.diamond" ]];
  [self
    processSemaphoreDocument:@"TestSemaphoreFigmaProgressiveBlur"
                patchLibrary:patchLibrary
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);
                      XCTAssertEqual(prospectiveResources.count, 1);
                      DEPatchContainer *const root = insertionModel.patch;
                      DEPatchInstance *const background =
                        [root findFirstInstancePassingTest:^BOOL(DEPatchInstance *patch) {
                          return [patch.prototype isEqualToString:@"origami.BackgroundEffect"];
                        }];
                      DEPatchInstance *const effect = [root findFirstInstancePassingTest:^BOOL(DEPatchInstance *patch) {
                        return [patch.prototype isEqualToString:@"builtin.variableBlurLayerEffect"];
                      }];
                      XCTAssertNotNil(background);
                      XCTAssertNotNil(effect);
                      DEPortModel *const mask = [effect findInputPortWithName:@"Mask Image"];
                      DEPortModel *const dither = [effect findInputPortWithName:@"Dither"];
                      DEPortModel *const normalize = [effect findInputPortWithName:@"Normalize Transparent Edges"];
                      DEPortModel *const radius = [effect findInputPortWithName:@"Radius"];
                      XCTAssertEqualObjects(insertionModel.values[@(mask.identifier)],
                                            [DEValue valueWithImage:prospectiveResources.firstObject.opaque]);
                      XCTAssertEqualObjects(insertionModel.values[@(dither.identifier)], [DEValue valueWithBool:YES]);
                      XCTAssertEqualObjects(insertionModel.values[@(normalize.identifier)],
                                            [DEValue valueWithBool:YES]);
                      XCTAssertEqualObjects(insertionModel.values[@(radius.identifier)], [DEValue valueWithFloat:4.5]);
                      DEPortModel *const effects = [background findInputPortWithTag:DELayerEffectInputPort];
                      DEConnectionModel *const bindingConnection = [root findConnectionToInputPort:effects.identifier];
                      DEPatchInstance *const binding = [root findPatchWithIdentifier:bindingConnection.fromPatch];
                      DEConnectionModel *const effectConnection =
                        [root findConnectionToInputPort:binding.inputs.firstObject.identifier];
                      XCTAssertEqual(effectConnection.fromPatch, effect.identifier);
                    }];
}

- (void)testFigmaBlurRadiiUseSameConversion
{
  [self
    processSemaphoreDocument:@"TestSemaphoreFigmaBackgroundBlur"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 5);

                      DELayer *groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *groupPatch = [root.patchGraph findPatchWithIdentifier:groupLayer.identifier];
                      XCTAssertEqualObjects(groupPatch.prototype, DEPatchPrototypeLayerGroup);
                      XCTAssertEqual(groupLayer.sublayers.count, 2);

                      DEPortModel *shadowRadius = [groupPatch findInputPortWithTag:DELayerPortTag::ShadowRadius];
                      DEPortModel *cornerRadius = [groupPatch findInputPortWithTag:DELayerPortTag::Radius];
                      DEPortModel *masksToBounds = [groupPatch findInputPortWithTag:DELayerPortTag::MasksToBounds];
                      XCTAssertNotNil(shadowRadius);
                      XCTAssertEqualObjects(insertionModel.values[@(shadowRadius.identifier)],
                                            [DEValue valueWithFloat:9]);
                      DEValue *const expectedCornerRadius = [DEValue valueWithFloatVec4: {20, 20, 20, 20}];
                      XCTAssertEqualObjects(insertionModel.values[@(cornerRadius.identifier)], expectedCornerRadius);
                      XCTAssertEqualObjects(insertionModel.values[@(masksToBounds.identifier)],
                                            [DEValue valueWithBool:YES]);

                      DELayer *backgroundBlurLayer = groupLayer.sublayers.firstObject;
                      DEPatchInstance *backgroundBlurPatch =
                        [root.patchGraph findPatchWithIdentifier:backgroundBlurLayer.identifier];
                      XCTAssertEqualObjects(backgroundBlurPatch.prototype, @"private.layer.blur");

                      DEPortModel *backgroundBlurRadius =
                        [backgroundBlurPatch findInputPortWithTag:DELayerPortTag::BlurRadius];
                      XCTAssertNotNil(backgroundBlurRadius);
                      XCTAssertEqualObjects(insertionModel.values[@(backgroundBlurRadius.identifier)],
                                            [DEValue valueWithFloat:9]);

                      DEPortModel *saturation =
                        [backgroundBlurPatch findInputPortWithTag:DELayerPortTag::BlurSaturation];
                      XCTAssertNotNil(saturation);
                      XCTAssertEqualObjects(insertionModel.values[@(saturation.identifier)],
                                            [DEValue valueWithFloat:1]);

                      DELayer *rectangleLayer = groupLayer.sublayers.lastObject;
                      DEPatchInstance *rectanglePatch =
                        [root.patchGraph findPatchWithIdentifier:rectangleLayer.identifier];
                      XCTAssertEqualObjects(rectanglePatch.prototype, DEPatchPrototypeRectangleLayer);
                      DEPortModel *const positionType =
                        [rectanglePatch findInputPortWithTag:DELayerPortTag::PositionType];
                      XCTAssertEqual(insertionModel.values[@(positionType.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::PositionType::RELATIVE));

                      DEPatchInstance *layerBlurPatch = nil;
                      for (DEPatchInstance *patch in root.patchGraph.patches) {
                        if ([patch.prototype isEqualToString:DEPatchPrototypeBlurLayerEffect]) {
                          layerBlurPatch = patch;
                          break;
                        }
                      }
                      XCTAssertNotNil(layerBlurPatch);

                      DEPortModel *layerBlurRadius = [layerBlurPatch findInputPortWithTag:DEBlurEffectRadiusPort];
                      XCTAssertNotNil(layerBlurRadius);
                      XCTAssertEqualObjects(insertionModel.values[@(layerBlurRadius.identifier)],
                                            [DEValue valueWithFloat:9]);
                    }];
}

- (void)testFigmaBackgroundBlurPreservesNonRectangularGeometryAndExpandedPaints
{
  [self processSemaphoreDocument:@"TestSemaphoreFigmaBackgroundBlurGeometry"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);

                          DEPatchContainer *const root = insertionModel.patch;
                          XCTAssertEqual(root.layerHierarchy.root.sublayers.count, 5);

                          DELayer *const ellipseGroupLayer = root.layerHierarchy.root.sublayers[0];
                          DEPatchInstance *const ellipseGroup =
                            [root.patchGraph findPatchWithIdentifier:ellipseGroupLayer.identifier];
                          XCTAssertEqualObjects(ellipseGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(ellipseGroupLayer.sublayers.count, 1);

                          DELayer *const ellipseMaskLayer = ellipseGroupLayer.sublayers.firstObject;
                          DEPatchInstance *const ellipseMask =
                            [root.patchGraph findPatchWithIdentifier:ellipseMaskLayer.identifier];
                          XCTAssertEqualObjects(ellipseMask.prototype, DEPatchPrototypeEllipse);
                          XCTAssertTrue([root.layerHierarchy isLayerMask:ellipseMask.identifier]);
                          XCTAssertEqual(ellipseMaskLayer.maskedLayers.count, 2);

                          DEPatchInstance *const ellipseBlur =
                            [root.patchGraph findPatchWithIdentifier:ellipseMaskLayer.maskedLayers[0].identifier];
                          DEPatchInstance *const ellipseContents =
                            [root.patchGraph findPatchWithIdentifier:ellipseMaskLayer.maskedLayers[1].identifier];
                          XCTAssertEqualObjects(ellipseBlur.prototype, @"private.layer.blur");
                          XCTAssertEqualObjects(ellipseContents.prototype, DEPatchPrototypeEllipse);

                          DEPortModel *const ellipseGroupOpacity =
                            [ellipseGroup findInputPortWithTag:DELayerPortTag::Opacity];
                          DEPortModel *const ellipseContentsPositionType =
                            [ellipseContents findInputPortWithTag:DELayerPortTag::PositionType];
                          XCTAssertEqualWithAccuracy(
                            insertionModel.values[@(ellipseGroupOpacity.identifier)].floatValue, 0.75, 0.0001);
                          XCTAssertEqual(insertionModel.values[@(ellipseContentsPositionType.identifier)].integerValue,
                                         static_cast<DEInteger>(diamond::engine::PositionType::RELATIVE));

                          DELayer *const pathGroupLayer = root.layerHierarchy.root.sublayers[1];
                          DEPatchInstance *const pathGroup =
                            [root.patchGraph findPatchWithIdentifier:pathGroupLayer.identifier];
                          XCTAssertEqualObjects(pathGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(pathGroupLayer.sublayers.count, 2);

                          DELayer *const pathShadowLayer = pathGroupLayer.sublayers[0];
                          DELayer *const pathMaskLayer = pathGroupLayer.sublayers[1];
                          DEPatchInstance *const pathShadow =
                            [root.patchGraph findPatchWithIdentifier:pathShadowLayer.identifier];
                          DEPatchInstance *const pathMask =
                            [root.patchGraph findPatchWithIdentifier:pathMaskLayer.identifier];
                          XCTAssertEqualObjects(pathShadow.prototype, DEPatchPrototypeShapeLayer);
                          XCTAssertEqualObjects(pathMask.prototype, DEPatchPrototypeShapeLayer);
                          XCTAssertTrue([root.layerHierarchy isLayerMask:pathMask.identifier]);
                          XCTAssertEqual(pathMaskLayer.maskedLayers.count, 2);

                          DEPatchInstance *const pathBlur =
                            [root.patchGraph findPatchWithIdentifier:pathMaskLayer.maskedLayers[0].identifier];
                          DELayer *const paintGroupLayer = pathMaskLayer.maskedLayers[1];
                          DEPatchInstance *const paintGroup =
                            [root.patchGraph findPatchWithIdentifier:paintGroupLayer.identifier];
                          XCTAssertEqualObjects(pathBlur.prototype, @"private.layer.blur");
                          XCTAssertEqualObjects(paintGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(paintGroupLayer.sublayers.count, 2);

                          DEPortModel *const pathGroupShadowOpacity =
                            [pathGroup findInputPortWithTag:DELayerPortTag::ShadowOpacity];
                          DEPortModel *const pathShadowOpacity =
                            [pathShadow findInputPortWithTag:DELayerPortTag::ShadowOpacity];
                          DEPortModel *const pathMaskShape = [pathMask findInputPortWithTag:DELayerPortTag::Shape];
                          DEPortModel *const pathShadowShape = [pathShadow findInputPortWithTag:DELayerPortTag::Shape];
                          XCTAssertNil(insertionModel.values[@(pathGroupShadowOpacity.identifier)]);
                          XCTAssertEqualWithAccuracy(
                            insertionModel.values[@(pathShadowOpacity.identifier)].floatValue, 1, 0.0001);
                          XCTAssertEqualObjects(insertionModel.values[@(pathMaskShape.identifier)],
                                                insertionModel.values[@(pathShadowShape.identifier)]);

                          for (DELayer *const paintLayer in paintGroupLayer.sublayers) {
                            DEPatchInstance *const paint =
                              [root.patchGraph findPatchWithIdentifier:paintLayer.identifier];
                            DEPortModel *const paintShape = [paint findInputPortWithTag:DELayerPortTag::Shape];
                            XCTAssertEqualObjects(insertionModel.values[@(pathMaskShape.identifier)],
                                                  insertionModel.values[@(paintShape.identifier)]);
                          }

                          DELayer *const gradientGroupLayer = root.layerHierarchy.root.sublayers[2];
                          DELayer *const gradientOuterMaskLayer = gradientGroupLayer.sublayers.firstObject;
                          XCTAssertEqual(gradientOuterMaskLayer.maskedLayers.count, 2);
                          DEPatchInstance *const gradientBlur =
                            [root.patchGraph findPatchWithIdentifier:gradientOuterMaskLayer.maskedLayers[0].identifier];
                          DELayer *const gradientPaintGroupLayer = gradientOuterMaskLayer.maskedLayers[1];
                          DEPatchInstance *const gradientPaint =
                            [root.patchGraph findPatchWithIdentifier:gradientPaintGroupLayer.identifier];
                          XCTAssertEqualObjects(gradientBlur.prototype, @"private.layer.blur");
                          XCTAssertEqualObjects(gradientPaint.prototype, DEPatchPrototypeShapeLayer);
                          XCTAssertEqual(gradientPaintGroupLayer.sublayers.count, 0);

                          DEPatchInstance *const gradientGroup =
                            [root.patchGraph findPatchWithIdentifier:gradientGroupLayer.identifier];
                          DEPortModel *const gradientGroupOpacity =
                            [gradientGroup findInputPortWithTag:DELayerPortTag::Opacity];
                          XCTAssertEqualWithAccuracy(
                            insertionModel.values[@(gradientGroupOpacity.identifier)].floatValue, 0.65, 0.0001);

                          DEPortModel *const gradientPaintOpacity =
                            [gradientPaint findInputPortWithTag:DELayerPortTag::Opacity];
                          XCTAssertEqualWithAccuracy(
                            insertionModel.values[@(gradientPaintOpacity.identifier)].floatValue, 0.35, 0.0001);

                          DELayer *const sourceGroupLayer = root.layerHierarchy.root.sublayers[3];
                          DEPatchInstance *const sourceGroup =
                            [root.patchGraph findPatchWithIdentifier:sourceGroupLayer.identifier];
                          XCTAssertEqualObjects(sourceGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(sourceGroupLayer.sublayers.count, 2);
                          DEPatchInstance *const groupContents =
                            [root.patchGraph findPatchWithIdentifier:sourceGroupLayer.sublayers[0].identifier];
                          DEPatchInstance *const groupBlur =
                            [root.patchGraph findPatchWithIdentifier:sourceGroupLayer.sublayers[1].identifier];
                          XCTAssertEqualObjects(groupBlur.prototype, @"private.layer.blur");
                          XCTAssertEqualObjects(groupContents.prototype, DEPatchPrototypeRectangleLayer);

                          DELayer *const disabledLayer = root.layerHierarchy.root.sublayers[4];
                          DEPatchInstance *const disabled =
                            [root.patchGraph findPatchWithIdentifier:disabledLayer.identifier];
                          XCTAssertEqualObjects(disabled.prototype, DEPatchPrototypeRectangleLayer);
                          XCTAssertEqual(disabledLayer.sublayers.count, 0);

                          NSUInteger backgroundBlurCount = 0;
                          for (DEPatchInstance *const patch in root.patchGraph.patches) {
                            if ([patch.prototype isEqualToString:@"private.layer.blur"]) {
                              ++backgroundBlurCount;
                            }
                          }
                          XCTAssertEqual(backgroundBlurCount, 4);
                        }];
}

- (void)testSemaphoreShapesWithoutPathsDoNotCrash
{
  [self processSemaphoreDocument:@"TestSemaphorePathlessShapeDoesNotCrash"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);
                          DEPatchContainer *root = insertionModel.patch;
                          XCTAssertEqual(root.patchGraph.patches.count, 1);
                          DEPatchInstance *layerPatch = root.patchGraph.patches.firstObject;
                          XCTAssertEqualObjects(DEPatchPrototypeRectangleLayer,
                                                layerPatch.prototype,
                                                @"Expected pathless shape to be coerced to a rectangle layer");

                          DEPortModel *sizePort = [layerPatch findInputPortWithTag:DELayerPortTag::Size];
                          DEValue *size = insertionModel.values[@(sizePort.identifier)];
                          XCTAssertEqualObjects(
                            size, [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({136., 0.})]);
                        }];
}

- (void)testSemaphoreEmptyTextLayerDoesNotCrash
{
  [self processSemaphoreDocument:@"TestSemaphoreEmptyTextLayerDoesNotCrash"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);
                        }];
}

- (void)testSemaphoreGradientOnEllipseUsesNativeGradient
{
  [self
    processSemaphoreDocument:@"TestSemaphoreGradientOnNonRectangleShapeAddsMask"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);
                      DEPatchContainer *root = insertionModel.patch;

                      // Ellipses with gradient fills now render natively without group/mask wrapping.
                      DELayer *const ellipseLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *const ellipse =
                        [root.patchGraph findPatchWithIdentifier:ellipseLayer.identifier];
                      XCTAssertEqualObjects(DEPatchPrototypeEllipse, ellipse.prototype, @"Expected an ellipse layer.");
                      XCTAssertEqual(ellipseLayer.sublayers.count, 0);
                      XCTAssertEqual(ellipseLayer.maskedLayers.count, 0);
                      XCTAssertFalse([root.layerHierarchy isLayerMask:ellipse.identifier],
                                     @"Ellipse should not be a mask");

                      DEPortModel *const color = [ellipse findInputPortWithTag:DELayerPortTag::BackgroundColor];
                      const auto gradient = insertionModel.values[@(color.identifier)].gradientColorValue;
                      XCTAssertEqual(gradient.gradientStops.size(), 4);
                      XCTAssertEqualWithAccuracy(gradient.gradientStops[1].position, 0.35, 0.0001);
                      XCTAssertEqualWithAccuracy(gradient.gradientStops[2].position, 0.7, 0.0001);
                    }];
}

- (void)testSemaphoreGroupGradientUsesNativeBackgroundWithoutBoundsLayer
{
  [self processSemaphoreDocument:@"TestSemaphoreGroupFillRendering"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);

                          DEPatchContainer *const root = insertionModel.patch;
                          XCTAssertEqual(root.layerHierarchy.root.sublayers.count, 2);

                          DELayer *const gradientGroupLayer = root.layerHierarchy.root.sublayers[0];
                          DEPatchInstance *const gradientGroup =
                            [root.patchGraph findPatchWithIdentifier:gradientGroupLayer.identifier];
                          XCTAssertEqualObjects(gradientGroup.name, @"Gradient Group");
                          XCTAssertEqualObjects(gradientGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(gradientGroupLayer.sublayers.count, 0);

                          DEPortModel *const background =
                            [gradientGroup findInputPortWithTag:DELayerPortTag::BackgroundColor];
                          const auto gradient = insertionModel.values[@(background.identifier)].gradientColorValue;
                          XCTAssertEqual(gradient.gradientStops.size(), 3);
                          XCTAssertEqualWithAccuracy(gradient.gradientStops[1].position, 0.75, 0.0001);

                          DELayer *const imageGroupLayer = root.layerHierarchy.root.sublayers[1];
                          DEPatchInstance *const imageGroup =
                            [root.patchGraph findPatchWithIdentifier:imageGroupLayer.identifier];
                          XCTAssertEqualObjects(imageGroup.name, @"Image Group");
                          XCTAssertEqualObjects(imageGroup.prototype, DEPatchPrototypeLayerGroup);
                          XCTAssertEqual(imageGroupLayer.sublayers.count, 1);

                          DELayer *const boundsLayer = imageGroupLayer.sublayers.firstObject;
                          DEPatchInstance *const bounds =
                            [root.patchGraph findPatchWithIdentifier:boundsLayer.identifier];
                          XCTAssertEqualObjects(bounds.name, @"Bounds");
                        }];
}

- (void)testSemaphoreOutlineMaskUsesOpaqueGeometry
{
  [self processSemaphoreDocument:@"TestSemaphoreOutlineMask"
                        callback:^(DEInsertionModel *insertionModel,
                                   NSArray<DEProspectiveResource *> *prospectiveResources,
                                   NSArray<NSError *> *warnings,
                                   NSError *error) {
                          XCTAssertNil(error);

                          DEPatchContainer *const root = insertionModel.patch;
                          DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                          DELayer *const maskLayer = groupLayer.sublayers.firstObject;
                          DEPatchInstance *const mask = [root.patchGraph findPatchWithIdentifier:maskLayer.identifier];
                          XCTAssertTrue([root.layerHierarchy isLayerMask:mask.identifier]);

                          DEPortModel *const backgroundColor =
                            [mask findInputPortWithTag:DELayerPortTag::BackgroundColor];
                          const DEFloatVec4 white = {1, 1, 1, 1};
                          XCTAssertEqualObjects(insertionModel.values[@(backgroundColor.identifier)],
                                                [DEValue valueWithColorSRGBComponents:white]);

                          for (DEPatchInstance *const patch in root.patchGraph.patches) {
                            XCTAssertNotEqualObjects(patch.prototype, DEPatchPrototypeBlurLayerEffect);
                          }
                        }];
}

- (void)testSemaphoreOutlineStrokeMaskPreservesStrokeGeometry
{
  [self
    processSemaphoreDocument:@"TestSemaphoreOutlineStrokeMask"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DELayer *const maskLayer = groupLayer.sublayers.firstObject;
                      DEPatchInstance *const mask = [root.patchGraph findPatchWithIdentifier:maskLayer.identifier];
                      XCTAssertTrue([root.layerHierarchy isLayerMask:mask.identifier]);

                      DEPortModel *const backgroundColor = [mask findInputPortWithTag:DELayerPortTag::BackgroundColor];
                      DEPortModel *const strokeColor = [mask findInputPortWithTag:DELayerPortTag::StrokeColor];
                      DEPortModel *const strokeWidth = [mask findInputPortWithTag:DELayerPortTag::StrokeWidth];
                      DEPortModel *const borderPosition = [mask findInputPortWithTag:DELayerPortTag::BorderPosition];
                      const DEFloatVec4 white = {1, 1, 1, 1};
                      const DEFloatVec4 transparent = {0, 0, 0, 0};
                      XCTAssertEqualObjects(insertionModel.values[@(backgroundColor.identifier)],
                                            [DEValue valueWithColorSRGBComponents:transparent]);
                      XCTAssertEqualObjects(insertionModel.values[@(strokeColor.identifier)],
                                            [DEValue valueWithColorSRGBComponents:white]);
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(strokeWidth.identifier)].floatValue, 12, 0.0001);
                      XCTAssertEqual(insertionModel.values[@(borderPosition.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BorderPosition::Inside));
                    }];
}

- (void)testSemaphoreLuminanceMaskComposesWithLayerBlur
{
  [self
    processSemaphoreDocument:@"TestSemaphoreLuminanceMask"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DELayer *const maskLayer = groupLayer.sublayers.firstObject;
                      DEPatchInstance *const mask = [root.patchGraph findPatchWithIdentifier:maskLayer.identifier];
                      XCTAssertTrue([root.layerHierarchy isLayerMask:mask.identifier]);

                      NSMutableArray<DEPatchInstance *> *const blurEffects = [NSMutableArray new];
                      DEPatchInstance *luminanceEffect = nil;
                      DEPatchInstance *combiner = nil;
                      DEPatchInstance *effectsBinding = nil;
                      for (DEPatchInstance *const patch in root.patchGraph.patches) {
                        if ([patch.prototype isEqualToString:DEPatchPrototypeBlurLayerEffect]) {
                          [blurEffects addObject:patch];
                        } else if ([patch.prototype isEqualToString:DEPatchPrototypeLuminanceToAlphaLayerEffect]) {
                          luminanceEffect = patch;
                        } else if ([patch.prototype isEqualToString:DEPatchPrototypeLayerEffectCombiner]) {
                          combiner = patch;
                        } else if ([patch.prototype isEqualToString:DEPatchPrototypeLayerBinding] &&
                                   patch.editorData.layerId == mask.identifier) {
                          effectsBinding = patch;
                        }
                      }
                      XCTAssertEqual(blurEffects.count, 2);
                      XCTAssertNotNil(luminanceEffect);
                      XCTAssertNotNil(combiner);
                      XCTAssertNotNil(effectsBinding);

                      DEConnectionModel *const firstEffectConnection =
                        [root findConnectionToInputPort:combiner.inputs.firstObject.identifier];
                      DEConnectionModel *const secondEffectConnection =
                        [root findConnectionToInputPort:combiner.inputs[1].identifier];
                      DEConnectionModel *const bindingConnection =
                        [root findConnectionToInputPort:effectsBinding.inputs.firstObject.identifier];
                      DEPatchInstance *const maskBlurEffect =
                        [root.patchGraph findPatchWithIdentifier:secondEffectConnection.fromPatch];
                      XCTAssertEqual(firstEffectConnection.fromPatch, luminanceEffect.identifier);
                      XCTAssertEqualObjects(maskBlurEffect.prototype, DEPatchPrototypeBlurLayerEffect);
                      XCTAssertEqual(bindingConnection.fromPatch, combiner.identifier);

                      DEPatchInstance *standaloneBlurEffect = nil;
                      for (DEPatchInstance *const blurEffect in blurEffects) {
                        if (blurEffect.identifier != maskBlurEffect.identifier) {
                          standaloneBlurEffect = blurEffect;
                          break;
                        }
                      }
                      XCTAssertNotNil(standaloneBlurEffect);
                      XCTAssertEqual(luminanceEffect.editorData.position.x, maskBlurEffect.editorData.position.x);
                      XCTAssertEqualWithAccuracy(
                        maskBlurEffect.editorData.position.y - luminanceEffect.editorData.position.y, 4, 0.0001);
                      XCTAssertEqualWithAccuracy(
                        combiner.editorData.position.x - luminanceEffect.editorData.position.x, 25, 0.0001);
                      XCTAssertEqualWithAccuracy(
                        effectsBinding.editorData.position.x - combiner.editorData.position.x, 25, 0.0001);
                      XCTAssertEqual(combiner.editorData.position.y, luminanceEffect.editorData.position.y);
                      XCTAssertEqual(effectsBinding.editorData.position.y, luminanceEffect.editorData.position.y);
                      XCTAssertEqualWithAccuracy(
                        standaloneBlurEffect.editorData.position.y - luminanceEffect.editorData.position.y, 15, 0.0001);
                    }];
}

- (void)testSemaphoreImageShapeUsesNativeMask
{
  [self
    processSemaphoreDocument:@"TestSemaphoreImageShapeUsesMask"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);
                      XCTAssertEqual(prospectiveResources.count, 1);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 4);

                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *const group = [root.patchGraph findPatchWithIdentifier:groupLayer.identifier];
                      XCTAssertEqualObjects(group.prototype, DEPatchPrototypeLayerGroup);
                      XCTAssertEqual(groupLayer.sublayers.count, 2);

                      DELayer *const maskLayer = groupLayer.sublayers.firstObject;
                      XCTAssertEqual(maskLayer.maskedLayers.count, 1);
                      DELayer *const imageLayer = maskLayer.maskedLayers.firstObject;
                      DEPatchInstance *const mask = [root.patchGraph findPatchWithIdentifier:maskLayer.identifier];
                      DEPatchInstance *const image = [root.patchGraph findPatchWithIdentifier:imageLayer.identifier];
                      DELayer *const borderLayer = groupLayer.sublayers.lastObject;
                      DEPatchInstance *const border = [root.patchGraph findPatchWithIdentifier:borderLayer.identifier];
                      XCTAssertEqualObjects(mask.prototype, DEPatchPrototypeShapeLayer);
                      XCTAssertEqualObjects(image.prototype, DEPatchPrototypeImageLayer);
                      XCTAssertEqualObjects(border.prototype, DEPatchPrototypeShapeLayer);
                      XCTAssertFalse([root.layerHierarchy isLayerMask:border.identifier]);
                      XCTAssertTrue([root.layerHierarchy isLayerMask:mask.identifier]);

                      DEPortModel *const groupOpacity = [group findInputPortWithTag:DELayerPortTag::Opacity];
                      DEPortModel *const maskPosition = [mask findInputPortWithTag:DELayerPortTag::Position];
                      DEPortModel *const maskSize = [mask findInputPortWithTag:DELayerPortTag::Size];
                      DEPortModel *const maskShape = [mask findInputPortWithTag:DELayerPortTag::Shape];
                      DEPortModel *const imagePosition = [image findInputPortWithTag:DELayerPortTag::Position];
                      DEPortModel *const imageSize = [image findInputPortWithTag:DELayerPortTag::Size];
                      DEPortModel *const imageOpacity = [image findInputPortWithTag:DELayerPortTag::Opacity];
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(groupOpacity.identifier)].floatValue, 0.8, 0.0001);
                      const DEValue *const expectedMaskSize =
                        [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({86.6026, 100.})];
                      const DEValue *const expectedImageSize =
                        [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({100., 100.})];
                      const DEValue *const expectedMaskPosition = [DEValue valueWithFloatVec2: {6.6987, 0}];
                      const DEValue *const expectedImagePosition = [DEValue valueWithFloatVec2: {0, 0}];
                      XCTAssertEqualObjects(insertionModel.values[@(maskSize.identifier)], expectedMaskSize);
                      XCTAssertEqualObjects(insertionModel.values[@(imageSize.identifier)], expectedImageSize);
                      XCTAssertEqualObjects(insertionModel.values[@(maskPosition.identifier)], expectedMaskPosition);
                      XCTAssertEqualObjects(insertionModel.values[@(imagePosition.identifier)], expectedImagePosition);

                      const auto maskBounds =
                        insertionModel.values[@(maskShape.identifier)].pathValue.enginePath.boundingBox();
                      XCTAssertEqualWithAccuracy(maskBounds.xPos(), 0, 0.001);
                      XCTAssertEqualWithAccuracy(maskBounds.yPos(), 0, 0.001);
                      XCTAssertEqualWithAccuracy(maskBounds.width(), 86.6026, 0.001);
                      XCTAssertEqualWithAccuracy(maskBounds.height(), 100, 0.001);
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(imageOpacity.identifier)].floatValue, 0.5, 0.0001);
                    }];
}

- (void)testSemaphoreMultipleFillsPreserveNodeAppearance
{
  [self
    processSemaphoreDocument:@"TestSemaphoreMultipleFillsPreserveNodeAppearance"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 4);

                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *const group = [root.patchGraph findPatchWithIdentifier:groupLayer.identifier];
                      XCTAssertEqualObjects(group.prototype, DEPatchPrototypeLayerGroup);
                      XCTAssertEqual(groupLayer.sublayers.count, 3);

                      DEPortModel *const groupOpacity = [group findInputPortWithTag:DELayerPortTag::Opacity];
                      DEPortModel *const groupBlendMode = [group findInputPortWithTag:DELayerPortTag::BlendMode];
                      DEPortModel *const groupShadowOpacity =
                        [group findInputPortWithTag:DELayerPortTag::ShadowOpacity];
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(groupOpacity.identifier)].floatValue, 0.8, 0.0001);
                      XCTAssertEqual(insertionModel.values[@(groupBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::Multiply));
                      XCTAssertNil(insertionModel.values[@(groupShadowOpacity.identifier)]);

                      NSArray<NSNumber *> *const expectedFillBlendModes = @[
                        @(static_cast<DEInteger>(diamond::engine::BlendMode::Screen)),
                        @(static_cast<DEInteger>(diamond::engine::BlendMode::Overlay))
                      ];
                      NSArray<NSNumber *> *const expectedFillOpacities = @[ @0.4, @1 ];
                      NSUInteger fillIndex = 0;
                      for (DELayer *const fillLayer in [groupLayer.sublayers subarrayWithRange:NSMakeRange(1, 2)]) {
                        DEPatchInstance *const fill = [root.patchGraph findPatchWithIdentifier:fillLayer.identifier];
                        XCTAssertEqualObjects(fill.prototype, DEPatchPrototypeShapeLayer);
                        XCTAssertFalse([root.layerHierarchy isLayerMask:fill.identifier]);

                        DEPortModel *const fillColor = [fill findInputPortWithTag:DELayerPortTag::ForegroundColor];
                        DEPortModel *const fillOpacity = [fill findInputPortWithTag:DELayerPortTag::Opacity];
                        DEPortModel *const fillBlendMode = [fill findInputPortWithTag:DELayerPortTag::BlendMode];
                        DEPortModel *const fillPositionType = [fill findInputPortWithTag:DELayerPortTag::PositionType];
                        XCTAssertEqualWithAccuracy(insertionModel.values[@(fillOpacity.identifier)].floatValue,
                                                   expectedFillOpacities[fillIndex].floatValue,
                                                   0.0001);
                        XCTAssertEqual(insertionModel.values[@(fillBlendMode.identifier)].integerValue,
                                       expectedFillBlendModes[fillIndex].integerValue);
                        XCTAssertEqual(insertionModel.values[@(fillPositionType.identifier)].integerValue,
                                       static_cast<DEInteger>(diamond::engine::PositionType::ABSOLUTE));
                        if (fillIndex == 0) {
                          const auto gradient = insertionModel.values[@(fillColor.identifier)].gradientColorValue;
                          XCTAssertEqual(gradient.gradientStops.size(), 4);
                          XCTAssertEqualWithAccuracy(gradient.gradientStops[1].position, 0.35, 0.0001);
                          XCTAssertEqualWithAccuracy(gradient.gradientStops[2].position, 0.7, 0.0001);
                        }
                        ++fillIndex;
                      }

                      DELayer *const shadowLayer = groupLayer.sublayers.firstObject;
                      DEPatchInstance *const shadow = [root.patchGraph findPatchWithIdentifier:shadowLayer.identifier];
                      XCTAssertEqualObjects(shadow.prototype, DEPatchPrototypeShapeLayer);
                      XCTAssertFalse([root.layerHierarchy isLayerMask:shadow.identifier]);

                      DEPortModel *const shadowColor = [shadow findInputPortWithTag:DELayerPortTag::Color];
                      DEPortModel *const shadowOpacity = [shadow findInputPortWithTag:DELayerPortTag::ShadowOpacity];
                      DEPortModel *const shadowPositionType =
                        [shadow findInputPortWithTag:DELayerPortTag::PositionType];
                      DEPortModel *const shadowShape = [shadow findInputPortWithTag:DELayerPortTag::Shape];
                      DEPatchInstance *const firstFill =
                        [root.patchGraph findPatchWithIdentifier:groupLayer.sublayers[1].identifier];
                      DEPortModel *const firstFillShape = [firstFill findInputPortWithTag:DELayerPortTag::Shape];
                      XCTAssertNil(insertionModel.values[@(shadowColor.identifier)]);
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(shadowOpacity.identifier)].floatValue, 1, 0.0001);
                      XCTAssertEqual(insertionModel.values[@(shadowPositionType.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::PositionType::ABSOLUTE));
                      XCTAssertEqualObjects(insertionModel.values[@(shadowShape.identifier)],
                                            insertionModel.values[@(firstFillShape.identifier)]);
                    }];
}

- (void)testSemaphoreGeneratedFillLayersIgnoreLegacyPaintAliases
{
  [self
    processSemaphoreDocument:@"TestSemaphoreGeneratedFillLayersIgnoreLegacyPaintAliases"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 6);
                      XCTAssertEqual(root.layerHierarchy.root.sublayers.count, 2);

                      const DEFloatVec4 white = {1, 1, 1, 1};
                      const DEFloatVec4 orange = {1, 0.5, 0.25, 0.25};
                      const DEFloatVec4 red = {1, 0, 0, 1};
                      const DEFloatVec4 blue = {0, 0, 1, 1};
                      NSArray<NSArray<DEValue *> *> *const expectedColors = @[
                        @[
                          [DEValue valueWithColorSRGBComponents:white],
                          [DEValue valueWithColorSRGBComponents:orange],
                        ],
                        @[
                          [DEValue valueWithColorSRGBComponents:red],
                          [DEValue valueWithColorSRGBComponents:blue],
                        ],
                      ];
                      NSArray<NSString *> *const expectedPrototypes = @[
                        DEPatchPrototypeTextLayer,
                        DEPatchPrototypeShapeLayer,
                      ];

                      for (NSUInteger wrapperIndex = 0; wrapperIndex < 2; ++wrapperIndex) {
                        DELayer *const wrapperLayer = root.layerHierarchy.root.sublayers[wrapperIndex];
                        DEPatchInstance *const wrapper =
                          [root.patchGraph findPatchWithIdentifier:wrapperLayer.identifier];
                        XCTAssertEqualObjects(wrapper.prototype, DEPatchPrototypeLayerGroup);
                        XCTAssertEqual(wrapperLayer.sublayers.count, 2);

                        for (NSUInteger fillIndex = 0; fillIndex < 2; ++fillIndex) {
                          DELayer *const fillLayer = wrapperLayer.sublayers[fillIndex];
                          DEPatchInstance *const fill = [root.patchGraph findPatchWithIdentifier:fillLayer.identifier];
                          XCTAssertEqualObjects(fill.prototype, expectedPrototypes[wrapperIndex]);

                          DEPortModel *const fillColor = [fill findInputPortWithTag:DELayerPortTag::ForegroundColor];
                          XCTAssertEqualObjects(insertionModel.values[@(fillColor.identifier)],
                                                expectedColors[wrapperIndex][fillIndex]);
                          if (wrapperIndex == 0) {
                            DEPortModel *const textAttributes =
                              [fill findInputPortWithTag:DELayerPortTag::TextAttributes];
                            NSArray<DEValue *> *const textColors =
                              [insertionModel.values[@(textAttributes.identifier)].textAttributesValue
                                attributesValueForTag:DELayerPortTag::ForegroundColor
                                              onRange:NSMakeRange(0, 16)
                                      shouldClipRange:YES];
                            XCTAssertEqualObjects(textColors, @[ expectedColors[wrapperIndex][fillIndex] ]);
                          }
                        }
                      }
                    }];
}

- (void)testSemaphoreSingleFillBlendModeDoesNotAddWrapper
{
  [self
    processSemaphoreDocument:@"TestSemaphoreSingleFillBlendModeDoesNotAddWrapper"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 2);

                      DELayer *const layoutLayer = root.layerHierarchy.root.sublayers.firstObject;
                      XCTAssertEqual(layoutLayer.sublayers.count, 1);
                      DELayer *const textLayer = layoutLayer.sublayers.firstObject;
                      XCTAssertEqual(textLayer.sublayers.count, 0);

                      DEPatchInstance *const layout = [root.patchGraph findPatchWithIdentifier:layoutLayer.identifier];
                      DEPatchInstance *const text = [root.patchGraph findPatchWithIdentifier:textLayer.identifier];
                      XCTAssertEqualObjects(text.prototype, DEPatchPrototypeTextLayer);

                      DEPortModel *const layoutBlendMode = [layout findInputPortWithTag:DELayerPortTag::BlendMode];
                      DEPortModel *const textOpacity = [text findInputPortWithTag:DELayerPortTag::Opacity];
                      DEPortModel *const textPosition = [text findInputPortWithTag:DELayerPortTag::Position];
                      DEPortModel *const textPositionType = [text findInputPortWithTag:DELayerPortTag::PositionType];
                      DEPortModel *const textBlendMode = [text findInputPortWithTag:DELayerPortTag::BlendMode];
                      XCTAssertEqual(insertionModel.values[@(layoutBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::Screen));
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(textOpacity.identifier)].floatValue, 0.8, 0.0001);
                      DEValue *const expectedTextPosition = [DEValue valueWithFloatVec2: {0, 0}];
                      XCTAssertEqualObjects(insertionModel.values[@(textPosition.identifier)], expectedTextPosition);
                      XCTAssertEqual(insertionModel.values[@(textPositionType.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::PositionType::RELATIVE));
                      XCTAssertEqual(insertionModel.values[@(textBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::PlusLighter));
                    }];
}

- (void)testSemaphoreSingleFillPreservesDistinctBlendModes
{
  [self
    processSemaphoreDocument:@"TestSemaphoreSingleFillPreservesDistinctBlendModes"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 3);

                      DELayer *const layoutLayer = root.layerHierarchy.root.sublayers.firstObject;
                      XCTAssertEqual(layoutLayer.sublayers.count, 1);
                      DELayer *const wrapperLayer = layoutLayer.sublayers.firstObject;
                      XCTAssertEqual(wrapperLayer.sublayers.count, 1);

                      DEPatchInstance *const layout = [root.patchGraph findPatchWithIdentifier:layoutLayer.identifier];
                      DEPatchInstance *const wrapper =
                        [root.patchGraph findPatchWithIdentifier:wrapperLayer.identifier];
                      DEPatchInstance *const text =
                        [root.patchGraph findPatchWithIdentifier:wrapperLayer.sublayers.firstObject.identifier];
                      XCTAssertEqualObjects(wrapper.prototype, DEPatchPrototypeLayerGroup);
                      XCTAssertEqualObjects(text.prototype, DEPatchPrototypeTextLayer);

                      DEPortModel *const layoutBlendMode = [layout findInputPortWithTag:DELayerPortTag::BlendMode];
                      DEPortModel *const wrapperBlendMode = [wrapper findInputPortWithTag:DELayerPortTag::BlendMode];
                      DEPortModel *const textBlendMode = [text findInputPortWithTag:DELayerPortTag::BlendMode];
                      XCTAssertEqual(insertionModel.values[@(layoutBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::Screen));
                      XCTAssertEqual(insertionModel.values[@(wrapperBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::Multiply));
                      XCTAssertEqual(insertionModel.values[@(textBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::PlusLighter));
                    }];
}

- (void)testSemaphoreRotatedImageCropUsesNativeGroup
{
  [self
    processSemaphoreDocument:@"TestSemaphoreRotatedImageCropUsesNativeGroup"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);
                      XCTAssertEqual(prospectiveResources.count, 1);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.patchGraph.patches.count, 2);

                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *const group = [root.patchGraph findPatchWithIdentifier:groupLayer.identifier];
                      XCTAssertEqualObjects(group.prototype, DEPatchPrototypeLayerGroup);
                      XCTAssertEqual(groupLayer.sublayers.count, 1);

                      DELayer *const imageLayer = groupLayer.sublayers.firstObject;
                      DEPatchInstance *const image = [root.patchGraph findPatchWithIdentifier:imageLayer.identifier];
                      XCTAssertEqualObjects(image.prototype, DEPatchPrototypeImageLayer);

                      DEPortModel *const groupOpacity = [group findInputPortWithTag:DELayerPortTag::Opacity];
                      DEPortModel *const groupBlendMode = [group findInputPortWithTag:DELayerPortTag::BlendMode];
                      DEPortModel *const groupRadius = [group findInputPortWithTag:DELayerPortTag::Radius];
                      DEPortModel *const imageOpacity = [image findInputPortWithTag:DELayerPortTag::Opacity];
                      DEPortModel *const imageRotation = [image findInputPortWithTag:DELayerPortTag::Rotation];
                      DEPortModel *const imageRadius = [image findInputPortWithTag:DELayerPortTag::Radius];
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(groupOpacity.identifier)].floatValue, 0.8, 0.0001);
                      XCTAssertEqual(insertionModel.values[@(groupBlendMode.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BlendMode::Multiply));
                      DEValue *const expectedRadius = [DEValue valueWithFloatVec4: {18., 18., 18., 18.}];
                      XCTAssertEqualObjects(insertionModel.values[@(groupRadius.identifier)], expectedRadius);
                      XCTAssertNotEqualObjects(insertionModel.values[@(imageRadius.identifier)], expectedRadius);
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(imageOpacity.identifier)].floatValue, 0.5, 0.0001);
                      DEValue *const expectedImageRotation = [DEValue valueWithFloatVec3: {0., 0., -90.}];
                      XCTAssertEqualObjects(insertionModel.values[@(imageRotation.identifier)], expectedImageRotation);
                    }];
}

- (void)testSemaphoreFigmaArtboardAppearance
{
  [self
    processSemaphoreDocument:@"TestSemaphoreFigmaArtboardAppearance"
                    callback:^(DEInsertionModel *insertionModel,
                               NSArray<DEProspectiveResource *> *prospectiveResources,
                               NSArray<NSError *> *warnings,
                               NSError *error) {
                      XCTAssertNil(error);

                      DEPatchContainer *const root = insertionModel.patch;
                      XCTAssertEqual(root.layerHierarchy.root.sublayers.count, 1);
                      DELayer *const groupLayer = root.layerHierarchy.root.sublayers.firstObject;
                      DEPatchInstance *const group = [root.patchGraph findPatchWithIdentifier:groupLayer.identifier];
                      XCTAssertEqualObjects(group.prototype, DEPatchPrototypeLayerGroup);

                      DEPortModel *const clip = [group findInputPortWithTag:DELayerPortTag::MasksToBounds];
                      DEPortModel *const radius = [group findInputPortWithTag:DELayerPortTag::Radius];
                      DEPortModel *const smoothing = [group findInputPortWithTag:DELayerPortTag::SmoothCorners];
                      DEPortModel *const strokeColor = [group findInputPortWithTag:DELayerPortTag::StrokeColor];
                      DEPortModel *const strokeWidth = [group findInputPortWithTag:DELayerPortTag::StrokeWidth];
                      DEPortModel *const borderPosition = [group findInputPortWithTag:DELayerPortTag::BorderPosition];

                      XCTAssertEqualObjects(insertionModel.values[@(clip.identifier)], [DEValue valueWithBool:YES]);
                      DEValue *const expectedRadius = [DEValue valueWithFloatVec4: {12, 12, 12, 12}];
                      XCTAssertEqualObjects(insertionModel.values[@(radius.identifier)], expectedRadius);
                      XCTAssertEqualObjects(insertionModel.values[@(smoothing.identifier)],
                                            [DEValue valueWithBool:YES]);
                      const DEFloatVec4 expectedStrokeColor = {0.25, 0.5, 0.75, 1};
                      XCTAssertEqualObjects(insertionModel.values[@(strokeColor.identifier)],
                                            [DEValue valueWithColorSRGBComponents:expectedStrokeColor]);
                      XCTAssertEqualWithAccuracy(
                        insertionModel.values[@(strokeWidth.identifier)].floatValue, 3, 0.0001);
                      XCTAssertEqual(insertionModel.values[@(borderPosition.identifier)].integerValue,
                                     static_cast<DEInteger>(diamond::engine::BorderPosition::Inside));
                    }];
}

@end
