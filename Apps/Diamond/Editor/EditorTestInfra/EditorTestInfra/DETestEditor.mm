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

#import "DETestEditor.h"

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DeviceClient/IDeviceClientFactory.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DEValueObservingRenderer.h>
#import <EditorUtils/DEUndoManager.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/MockTimeProvider.h>
#import <Engine/evaluator/ITestEvaluator.h>
#import <EngineBridge/DEEngineBridge.h>
#import <EngineBridge/DEEngineValueObserverContext.h>
#import <LibraryPreferencePane/LibraryPreferencePane-Swift.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchGraphSearchQuery.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>
#import <PatchLibraryCore/DEPatchLibrarySourceType.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRDisplayLink.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DeviceClientFactoryImpl.h>

#import "DEPatchLibrary+TestUtils.h"
#import "DEPortBindingsState+TestUtils.h"
#import "DERendererTestUtils.h"

using namespace diamond::engine;

@interface DEPatchLibrary (TestSupportForSystems)
@end
@implementation DEPatchLibrary (TestSupportForSystems)

- (BOOL)registerSystem:(const DTSystem &)system
  shouldGenerateComponentReferences:(BOOL)shouldGenerateComponentReferences
                              error:(NSError **)error
{
  DESystemInfoModel *systemInfoModel = system.deSystemInfoModel();
  NSArray<DEExternalComponent *> *systemComponents =
    system.deComponents(self, shouldGenerateComponentReferences, error);

  DEPatchLibrarySource *source = [DEPatchLibrarySource sourceWithName:diamond::toNSString(system.systemIdentifier())
                                                              baseURL:nil
                                                           sourceType:DEPatchLibrarySourceTypeShared];
  [self registerLibraryPatchGroup:^{
    for (DEExternalComponent *component in systemComponents) {
      DEPatchLibraryMain *libraryMain = [[DEPatchLibraryMain alloc] initWithSystemComponent:component
                                                                                 fromSource:source];
      [self registerLibraryMain:libraryMain system:systemInfoModel];
    }
  }];
  return error != nil && *error != nil;
}

@end

static void ensureDeviceClientFactorySetup(void)
{
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    diamond::client::IDeviceClientFactory::is_test = true;
    diamond::client::apple::DeviceClientFactoryImpl::registerFactory();
  });
}

@interface DETestEditor () <DEEditorDelegate>
@end

NS_ASSUME_NONNULL_BEGIN

@implementation DETestEditor {
  DEEngineBridge *_engineBridge;
  DETestEditorSettings _settings;
  NSInteger _nextErrorRecoveryOption;
  std::shared_ptr<diamond::engine::MockTimeProvider> _mockTimeProvider;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    ensureDeviceClientFactorySetup();
    _nextErrorRecoveryOption = NSNotFound;
  }
  return self;
}

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                     test:(XCTestCase *)test
                                    error:(NSError **)error
{
  return [self.class editorFromTestComposition:testComposition
                                       systems:{}
                                      settings:DETestEditorSettings { }
                                          test:test
                                         error:error];
}

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                 settings:(const DETestEditorSettings &)settings
                                     test:(XCTestCase *)test
                                    error:(NSError **)error
{
  return [self.class editorFromTestComposition:testComposition systems:{} settings:settings test:test error:error];
}

+ (instancetype)editorFromTestComposition:(DTComposition &)testComposition
                                  systems:(const std::vector<DTSystem> &)systems
                                 settings:(const DETestEditorSettings &)settings
                                     test:(XCTestCase *)test
                                    error:(NSError **)error
{
  DETestEditor *testEditor = [[self alloc] init];
  if (!testEditor) {
    return nil;
  }

  // The readOnly library is cached statically, but if we add systems to it we need a new library.
  // so for now we create a new library for this case.
  DEPatchLibrary *patchLibrary =
    (systems.empty()) ? [DEPatchLibrary readOnlyTestPatchLibrary] : [DEPatchLibrary loadTestPatchLibrary];
  testEditor->_patchLibrary = patchLibrary;

  for (const auto &system : systems) {
    if ([patchLibrary registerSystem:system
          shouldGenerateComponentReferences:settings.shouldGenerateComponentReferences
                                      error:error]) {
      return nil;
    }
  }

  testEditor->_settings = settings;

  testEditor->_engineBridge = [DEEngineBridge newForExecution];
  NSURL *tmpDir = [NSURL fileURLWithPath:@"/dev/null"];
  [testEditor->_engineBridge setResourceCachePath:tmpDir completion:NULL];

  DEUndoManager *undoManager = [DEUndoManager new];
  undoManager.groupsByEvent =
    NO; // Usually this is YES so that we get automatic undo groups for each runloop. All tests run in a single runloop, so we want to disable it for tests

  DEDeviceInfo *device = DeviceInfoFromDTDevice(testComposition.device());

  DEResourceManager *resourceManager =
    [[DEResourceManager alloc] initWithInitialDevice:device document:OCMClassMock([DEDocument class])];
  resourceManager.cacheDirectoryURL = tmpDir;
  resourceManager.engineBridge = testEditor->_engineBridge;

  testEditor->_modelController = [[DEModelController alloc] initWithEngineBridge:testEditor->_engineBridge
                                                                     undoManager:undoManager
                                                                   initialDevice:device
                                                                 resourceManager:resourceManager
                                                                    patchLibrary:patchLibrary];

  testEditor->_editor = [[DEEditor alloc] initWithModelController:testEditor->_modelController];
  testEditor->_editor.delegate = testEditor;
  // Use a fake display link so that we can control the stepping ourselves
  testEditor->_editor.displayLink = [OCMockObject niceMockForClass:[DRDisplayLink class]];

  if (settings.modelObserver) {
    [testEditor->_modelController addModelObserver:settings.modelObserver];
  }

  if (settings.editorObserver) {
    [testEditor->_editor addEditorObserver:settings.editorObserver];
  }

  auto compAndValues = testComposition.buildCompositionAndValues(
    testEditor->_patchLibrary, testEditor->_settings.shouldGenerateComponentReferences, error);

  if (*error) {
    return nil;
  }

  [testEditor->_modelController loadFromComposition:compAndValues.composition andValues:compAndValues.values];

  // Inject a MockTimeProvider for deterministic frame deltas in tests.
  // This ensures animations produce consistent, repeatable values regardless
  // of real wall-clock time between evaluation steps.
  auto mockTimeProvider = std::make_shared<diamond::engine::MockTimeProvider>();
  testEditor->_mockTimeProvider = mockTimeProvider;
  if (auto *evaluator = testEditor.engine->testEvaluator(0)) {
    evaluator->test_setTimeProvider(mockTimeProvider);
  }

  if (settings.useRenderer) {
    testEditor->_renderer = [DETestRenderer rendererWithDeviceInfo:device engineBridge:testEditor->_engineBridge];
    [testEditor->_renderer setCurrentContainer:testEditor.editor.currentContainer];
    if (settings.shouldRenderDisabledArtboards) {
      auto *const evaluator = testEditor.engine->testEvaluator(0);
      evaluator->setShouldRenderDisabledArtboards(true);
      for (DEPatchInstance *instance in compAndValues.composition.root.patchGraph.patches) {
        if ([instance isArtboard]) {
          testEditor.engine->addArtboard(instance.identifier);
        }
      }
    }
    if (settings.stepFirstFrame) {
      [testEditor evaluateAndWaitEditorUpdate:test];
    }
  }

  if (settings.createBindingState) {
    testEditor->_bindingsState =
      [DEPortBindingsState testBindingsStateInComposition:testEditor->_modelController.composition];
  }

  if (settings.systemMakerIdentifier) {
    // Create DEComponentPublishingSystemInfoModel so document is a system-maker file.

    NSURL *url = [[NSURL alloc] initWithString:@""];
    DESystemSemanticVersionModel *version = [[DESystemSemanticVersionModel alloc] initWithMajor:1 minor:0 revision:1];
    DESystemInfoDetailsModel *details =
      [[DESystemInfoDetailsModel alloc] initWithSystemID:settings.systemMakerIdentifier
                                          legacySystemID:nil
                                                    name:settings.systemMakerIdentifier
                                                  author:@""
                                       systemDescription:nil
                                                 version:version
                                            releaseNotes:nil
                                                keywords:nil
                                                 iconURL:url
                                            thumbnailURL:url];
    DESystemPublishingDestinationModel *destination =
      [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:nil
                                                                storeDetailsModel:nil
                                                                   publishToStore:NO];
    testEditor->_modelController.systemInfoModel = [[DEComponentPublishingSystemInfoModel alloc]
      initWithDetailsModel:details
             textStylesURL:nil
                 colorsURL:nil
                components:testEditor->_modelController.composition.documentComponents.allObjects
          destinationModel:destination];
  }

  return testEditor;
}

- (nullable DEPatchContainer *)currentContainer
{
  return _editor.currentContainer;
}

- (nonnull DERendererInspector *)rendererInspector
{
  if (!_renderer) {
    NSLog(@"Please configure DETestEditor to use a renderer before using this method");
    assert(0);
  }

  return [[DERendererInspector alloc] initWithInspector:_renderer.renderStateInspector
                                 rootRendererIdentifier:DEIdentifierInvalid
                                          resizableSize:CGSizeZero];
}

- (void)evaluateAndWaitEditorUpdate:(XCTestCase *)test
{
  if (!_renderer) {
    NSLog(@"Please configure DETestEditor to use a renderer before using this method");
    assert(0);
    return;
  }

  [_renderer setValuesForPorts:_modelController.portValuesManager.staticPortValues];

  // Advance mock time by one frame so EvalFrameState::step() computes
  // a deterministic frameDeltaTime (1/frameRate seconds).
  if (_mockTimeProvider) {
    _mockTimeProvider->advanceOneFrame();
  }

  XCTestExpectation *waitForEditor =
    [test expectationWithDescription:@"Waiting For Model Controller updateStateFromEngine"];
  _editor.valueObservingRenderer.test_valuesUpdatedCompletion = ^{
    [waitForEditor fulfill];
  };

  XCTestExpectation *waitForRenderer = [test expectationWithDescription:@"Waiting For Renderer"];
  XCTestExpectation *waitForObservedEvaluator = [test expectationWithDescription:@"Waiting For Observed Evaluator"];

  auto failTestIfStepFrameFailed = ^(BOOL completed) {
    if (!completed) {
      [test
        recordFailureWithDescription:
          @"The evaluator was unable to step the frame. This could be from a previous frame already in flight that wasn't waited on."
                              inFile:@__FILE__
                              atLine:__LINE__
                            expected:YES];
    }
  };

  NSMutableArray<id<DREvaluatorRenderer>> *renderers = [NSMutableArray new];
  if (auto *valueObserverRenderer = _editor.valueObservingRenderer) {
    [renderers addObject:valueObserverRenderer];
  }
  [_renderer.evaluator stepFrameForRenderers:renderers
                                  completion:^(BOOL completed) {
                                    failTestIfStepFrameFailed(completed);
                                    [waitForRenderer fulfill];
                                    [waitForObservedEvaluator fulfill];
                                  }
                frameWasDroppedButCanStepNow:nil];

  [test waitForExpectations:@[ waitForEditor, waitForRenderer, waitForObservedEvaluator ]
                    timeout:_settings.rendererTimeout];
}

- (const std::shared_ptr<Engine> &)engine
{
  return _engineBridge.engine;
}

- (RenderState)getRenderState
{
  __block RenderState renderState {};
  dispatch_semaphore_t waitForCompletion = dispatch_semaphore_create(0);
  [_engineBridge renderStateForEvaluatorID:DEIdentifierInvalid
                                completion:^(RenderState renderStateResult) {
                                  renderState = std::move(renderStateResult);
                                  dispatch_semaphore_signal(waitForCompletion);
                                }];
  dispatch_semaphore_wait(waitForCompletion, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC));
  return renderState;
}

#pragma mark - DECanvasPropertyValuesInterface

- (nullable DECanvasLayerModel *)canvasLayerModelForIdentifier:(DEIdentifier)identifier
{
  DEPatchInstance *patch = [self.currentContainer.patchGraph findPatchWithIdentifier:identifier];
  if (!patch) {
    return nil;
  }
  return [DECanvasLayerModel modelWithLayerPatch:patch bindingsState:_bindingsState];
}

- (DEValue *)valueFromProperty:(DECanvasProperty *)property
{
  return [_modelController.portValuesManager
           readValueForPortIgnoringDefaultsComponentsAndAttributes:property.layerPort.identifier]
    ?: property.layerPort.defaultValue;
}

- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPatch:(DEIdentifier)patch loopIndex:(NSUInteger)loopIndex
{
  if (_renderer.renderStateInspector) {
    return [_renderer.renderStateInspector layerInfoForEditingForLayerPatch:patch
                                                                  loopIndex:loopIndex
                                                             rootIdentifier:DIdentifierInvalid
                                                                   rootSize:CGSizeZero];
  }

  DEReportMustFix(@"Need to initialize Test Editor with a renderer to use this method.");
  return nil;
}

- (nullable DEValue *)valueForPort:(DEPortModel *)port ofPatch:(nullable DEPatchInstance *)patch
{
  return _modelController.portValuesManager.staticPortValues[port.identifier];
}

- (CGFloat)deviceScreenScale
{
  return _modelController.device.screenScale;
}

- (CGSize)deviceScreenSize
{
  return _modelController.device.screenSize;
}

- (nullable id<DEMainLookup>)mainLookup
{
  return _modelController.mainLookup;
}

#pragma mark - DEEditorDelegate

- (BOOL)editor:(DEEditor *)editor shouldChangeFocusAfterMutations:(DEEditorFocus *)focus
{
  return YES; // Same behavior as when no delegate provided.
}

- (void)editorChangedContainerLoopIndexOrCount:(DEEditor *)editor
{
}

- (void)editorChangedPatchGraphSearchQuery:(DEEditor *)editor
{
}

- (void)presentRecoverableErrorModally:(nonnull NSError *)error
{
  if (_nextErrorRecoveryOption == NSNotFound) {
    [NSException
       raise:NSInternalInconsistencyException
      format:
        @"TestEditor was asked to recover an error but no recovery was previously given. Call -[DETestEditor recoverNextErrorBySelectingOption:] upfront"];
    return;
  }
  _currentRecoverableError = error;

  id attempter = error.recoveryAttempter;
  if ([attempter respondsToSelector:@selector(attemptRecoveryFromError:optionIndex:)]) {
    [attempter attemptRecoveryFromError:error optionIndex:_nextErrorRecoveryOption];
    _nextErrorRecoveryOption = NSNotFound;
  }

  _currentRecoverableError = nil;
}

- (void)didPopBackToContainer:(nonnull DEPatchContainer *)container
{
}

- (void)editor:(DEEditor *)editor revealPatches:(NSArray<NSNumber *> *)patches
{
  _revealedPatches = [patches copy];
}

- (void)trackComponentUnlinkAnalytic:(DEPatchInstance *)patch
{
}

- (void)editor:(DEEditor *)editor
   didUpdateState:(DEEditorState *)editorState
             from:(DEEditorState *)oldEditorState
  compositionDiff:(nullable DECompositionDiff *)compositionDiff
{
}

- (void)recoverNextErrorBySelectingOption:(enum DEConflictRecoveryOption)nextErrorRecoveryOption
{
  _nextErrorRecoveryOption = nextErrorRecoveryOption;
}

- (DEPatchGraphSearchQuery *)patchGraphSearchQuery
{
  return [[DEPatchGraphSearchQuery alloc] initWithFilterCategories:@[]
                                                             query:@""
                                                           layerId:nil
                                                         layerName:@""
                                              currentSearchResults:@[]
                                                       searchIndex:0
                                                         isFocused:NO];
}

- (BOOL)editorCanEditCurrentContainer:(DEEditor *)editor
{
  return YES;
}

#pragma mark - Document Gradients

- (NSArray<DEValue *> *)documentGradientsForEditor:(DEEditor *)editor
{
  return @[];
}

- (void)editor:(DEEditor *)editor didSaveDocumentGradient:(DEValue *)gradientValue
{
}

- (void)editor:(DEEditor *)editor didDeleteDocumentGradientAtIndex:(NSUInteger)index
{
}

- (void)editor:(DEEditor *)editor restoreDocumentColors:(DDocumentColors *)documentColors
{
}

#pragma mark - Document Colors

- (NSArray<DEValue *> *)documentColorsForEditor:(DEEditor *)editor
{
  return @[];
}

- (void)editor:(DEEditor *)editor didSaveDocumentColor:(DEValue *)colorValue
{
}

- (void)editor:(DEEditor *)editor didDeleteDocumentColorAtIndex:(NSUInteger)index
{
}

#pragma mark - DECanvasValues

- (DEValue *)valueForCanvasProperty:(DECanvasProperty *)property
{
  return [self valueFromProperty:property];
}

- (void)setValue:(DEValue *)value forCanvasProperty:(DECanvasProperty *)property
{
  [self setValue:value forCanvasProperty:property range:DEMaxRange];
}

- (void)setValue:(DEValue *)value forCanvasProperty:(DECanvasProperty *)property range:(NSRange)range
{
  DEValue *toSet = [property valueForPropertyFromValue:value];
  [_modelController.portValuesManager writeValue:toSet
                                         forPort:property.layerPort.identifier
                                       component:NSNotFound
                                         onRange:range];
}

@end

NS_ASSUME_NONNULL_END
