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

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <diamond/foundation/builtin_to_prototype.h>

#import "DEComposition+NewDocumentCreator.h"

@interface DEPatchLibraryTests : XCTestCase

@end

@implementation DEPatchLibraryTests

- (void)testCannotEditOrUnlinkPopAnimation
{
  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibrary];

  using diamond::engine::Builtin;
  NSString *prototype = diamond::toNSString(builtinToPrototype(Builtin::BOUNCY));
  DEPatchInstance *instance = [library defaultNewInstanceForPrototype:prototype].instance;
  XCTAssertFalse([library canEditPatch:instance], @"Should not be able to edit a builtin patch");
  XCTAssertFalse([library canUnlinkPatch:instance], @"Should not be able to unlink a builtin patch");
}

- (void)testCannotEditOrEnterButCanUnlinkStatusBar
{
  NSString *prototype = @"ios.statusBar";

  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibraryWithPatchesAtPaths:@[
    @"iOS.origami-system/patches/ios.StatusBar.diamond",
  ]];
  DEPatchInstance *instance = [library defaultNewInstanceForPrototype:prototype].instance;

  XCTAssertFalse([library canEditPatch:instance], @"Should not be able to edit core system patch");
  XCTAssertTrue([library canUnlinkPatch:instance], @"Should be able to unlink core system patch");
}

- (void)testCannotEditEnterOrUnlinkTextLayer
{
  using diamond::engine::Builtin;
  NSString *prototype = diamond::toNSString(builtinToPrototype(Builtin::TEXT_LAYER));

  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibrary];
  DEPatchInstance *instance = [library defaultNewInstanceForPrototype:prototype].instance;
  XCTAssertFalse([library canEditPatch:instance], @"Should not be able to edit text layer");
  XCTAssertFalse([library canUnlinkPatch:instance], @"Should be able to unlink text layer");
}

- (void)testVirtualSublayerCannotUnlinkPatch
{
  DTComposition c = DTComposition(1).mainComponent(DTBasicLayerComponent("myComponent").sublayerContainer());
  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;
  DEPatchLibrary *library = [DEPatchLibrary loadTestPatchLibrary];

  // Find the component
  DEComponent *myComponent =
    [composition documentComponentWithPrototype:DEDocumentComponentPrototypeWithName(@"myComponent")];
  XCTAssertNotNil(myComponent, @"Could not find component myComponent.");

  // Find the virtual sublayer
  DEComponentInstance *virtualSublayer = (DEComponentInstance *)[myComponent findVirtualSublayer];
  XCTAssertNotNil(virtualSublayer, @"Could not find virtual sublayer.");

  // Go into the component and select the virtual sublayer
  DEPatchContainer *mainComponent = [editor.modelController.composition componentByTestName:@"myComponent"];
  [editor editMainComponentAndPushOnStack:mainComponent observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];
  [editor setFocus:[DEEditorFocus layerPatch:virtualSublayer.identifier]];

  // Confirm that you should not be able to unlink a virtual sublayer
  XCTAssertFalse([library canUnlinkPatch:virtualSublayer], @"Should not be able to unlink a virtual sublayer");
}


- (void)testReturnsProperDefault
{
  using diamond::engine::Builtin;

  DEPatchLibrary *const library = [DEPatchLibrary loadTestPatchLibrary];

  {
    // Network Request
    NSString *const prototype = diamond::toNSString(builtinToPrototype(Builtin::NETWORK_REQUEST));
    DEPatchLibraryMain *const main = [library defaultMainForPrototype:prototype];
    XCTAssertEqual(main.libraryInfo.variantType, DEValueType::UNSTRUCTURED);
  }

  {
    // Base64 Decode
    NSString *const prototype = diamond::toNSString(builtinToPrototype(Builtin::BASE64_DECODE));
    DEPatchLibraryMain *const main = [library defaultMainForPrototype:prototype];
    XCTAssertEqual(main.libraryInfo.variantType, DEValueType::IMAGE);
  }

  {
    // Value at Path
    NSString *const prototype = diamond::toNSString(builtinToPrototype(Builtin::STRUCTURE_PATH));
    DEPatchLibraryMain *const main = [library defaultMainForPrototype:prototype];
    XCTAssertEqual(main.libraryInfo.variantType, DEValueType::UNSTRUCTURED);
    XCTAssertEqual(main.libraryInfo.variantSubType.unstructuredSubtype, DEValueSubtypeUnstructured::Generic);
  }
}

@end
