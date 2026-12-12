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

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DJSONTypes.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPIntegrationTests : XCTestCase
@end

@implementation DEMCPIntegrationTests

// MARK: Utilities

static BOOL
_equalBoundingRectForLayer(DETestEditor *const testEditor, const CGRect &rect, const DEIdentifier identifier)
{
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:identifier loopIndex:0];
  BOOL isEqual = CGRectEqualToRect(rect, layerInfo.boundingRectInRoot);
  if (!isEqual) {
    NSLog(@"%@ differs from %@", NSStringFromRect(rect), NSStringFromRect(layerInfo.boundingRectInRoot));
  }
  return isEqual;
}

- (NSString *)_idOf:(DEIdentifier)identifier from:(DEModelController *)modelController
{
  return [[modelController compactIdentifierRegistryForContainer:modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
                              container:(NSString *)container
                        modelController:(DEModelController *)modelController
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{
    @"revision" : @(modelController.revision),
    @"container" : container,
    @"operations" : operations,
    @"description" : @"Tidy names"
  }
                   modelController:modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

- (void)test_CreatingALayerWithValues
{
  const DEIdentifier mainLayer = DIdentifierCreate();
  DTComposition c =
    DTComposition(1000).child(DTScreen().child(DTGroup(2000)
                                                 .position(DTAbsolute(20.00, 20.00))
                                                 .size(DTSize(280.00, 400.00))
                                                 .layout({.enable = true,
                                                          .direction = FlexDirection::ROW,
                                                          .alignment = DTAlign::Center,
                                                          .spacing = SpacingVec2Make(15, 0)})
                                                 .child(DTRectangle(mainLayer).size(DTSize(DTGrow(0.0), 140.00)))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Make sure to update the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  DEEditor *editor = testEditor.editor;

  const CGRect initialRect = CGRect {{20., 150.}, {280., 140.}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));

  auto group = [self _idOf:2000 from:editor.modelController];

  JSONArr *editCmd = @[
    @{
      @"op" : @"add",
      @"as" : @"r1",
      @"prototype" : @"builtin.layer.rectangle",
      @"name" : @"r1",
      @"parent" : group,
      @"index" : @0
    },
    @{
      @"op" : @"set",
      @"id" : @"$r1",
      @"inputs" : @ {
        @"Size" : @ {@"W" : @50, @"H" : @80},
      }
    }
  ];

  JSONObj *result = [self _edit:editCmd container:@"root" modelController:editor.modelController];

  XCTAssertNil(result[@"error"], @"%@", result);

  // Make sure to update the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];
  const CGRect finalRect = CGRect {{85., 150.}, {215, 140}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));
}

- (void)test_LinkingMultiplePatches
{
  const DEIdentifier mainLayer = DIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(DTRectangle(mainLayer).size(DTSize(90.00, 90.00))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Make sure to update the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  DEEditor *editor = testEditor.editor;

  const CGRect initialRect = CGRect {{0., 0.}, {90., 90.}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, initialRect, mainLayer));

  auto smMainLayer = [self _idOf:mainLayer from:editor.modelController];

  // Creates a big chain of patches and ultimately connect to a binding.
  JSONArr *editCmd = @[
    @{@"op" : @"add", @"prototype" : @"builtin.math.add", @"as" : @"sum4", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.pow", @"as" : @"pow", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.div", @"as" : @"div", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.mul", @"as" : @"mul", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.sub", @"as" : @"sub1", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.add", @"as" : @"add2", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.add", @"as" : @"add3", @"type" : @"Number"},
    @{@"op" : @"add", @"prototype" : @"builtin.math.sub", @"as" : @"sub2", @"type" : @"Number"},

    @{@"op" : @"setPortCount", @"id" : @"$sum4", @"inputs" : @5},

    @{@"op" : @"set", @"id" : @"$sum4", @"inputs" : @ {@"In[0]" : @10, @"In[1]" : @3, @"In[2]" : @5, @"In[3]" : @1}},
    @{@"op" : @"set", @"id" : @"$pow", @"inputs" : @ {@"In[0]" : @2, @"In[1]" : @2}},
    @{
      @"op" : @"set",
      @"id" : @"$div",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$sum4.Out[0]"}, @"In[1]" : @ {@"from" : @"$pow.Out[0]"}}
    },
    @{@"op" : @"set", @"id" : @"$mul", @"inputs" : @ {@"In[0]" : @ {@"from" : @"$div.Out[0]"}, @"In[1]" : @2}},
    @{@"op" : @"set", @"id" : @"$sub1", @"inputs" : @ {@"In[0]" : @120.5, @"In[1]" : @117.5}},
    @{@"op" : @"set", @"id" : @"$add2", @"inputs" : @ {@"In[0]" : @7, @"In[1]" : @ {@"from" : @"$sub1.Out[0]"}}},
    @{
      @"op" : @"set",
      @"id" : @"$add3",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}, @"In[1]" : @ {@"from" : @"$add2.Out[0]"}}
    },
    @{@"op" : @"set", @"id" : @"$sub2", @"inputs" : @ {@"In[0]" : @ {@"from" : @"$add3.Out[0]"}, @"In[1]" : @6.5}},

    @{@"op" : @"set", @"id" : smMainLayer, @"inputs" : @ {@"Position" : @ {@"Y" : @ {@"from" : @"$sub2.Out[0]"}}}}
  ];

  JSONObj *result = [self _edit:editCmd container:@"root" modelController:editor.modelController];

  XCTAssertNil(result[@"error"], @"%@", result);

  // Make sure to update the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];
  const CGRect finalRect = CGRect {{0, 13.}, {90, 90}};
  XCTAssertTrue(_equalBoundingRectForLayer(testEditor, finalRect, mainLayer));
}

- (void)test_CreateComponentFromExistingGroup
{
  const DEIdentifier mainGroup = DIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(DTGroup(mainGroup).size(DTSize(134, 149))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // No document components here
  XCTAssertEqual(0, editor.modelController.composition.documentComponents.count);

  auto group = [self _idOf:mainGroup from:editor.modelController];

  JSONArr *editCmd = @[
    @{@"op" : @"createComponent", @"ids" : @[ group ], @"name" : @"component1", @"as" : @"comp"},
    @{
      @"op" : @"editComponent",
      @"component" : @"$comp",
      @"addInputs" : @[
        @{
          @"name" : @"Style",
          @"type" : @"Enum",
          @"options" : @[ @"Grey", @"Red", @"Green", @"Blue", @"Cyan", @"Black" ],
          @"default" : @"Grey",
          @"category" : @"Extra",
          @"as" : @"style"
        },
        @{@"name" : @"Val", @"type" : @"Number", @"default" : @0, @"category" : @"Extra", @"as" : @"val"},
      ],
      @"addOutputs" : @[ @{@"name" : @"Salida", @"type" : @"Number", @"as" : @"salida"} ]
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @0,
      @"as" : @"r1"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @1,
      @"as" : @"r2"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : group,
      @"index" : @2,
      @"as" : @"r3"
    },
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.multiplexer", @"as" : @"picker"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$picker", @"type" : @"Color"},
    @{@"op" : @"setPortCount", @"container" : @"$comp", @"id" : @"$picker", @"inputs" : @7},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.sin", @"as" : @"sin"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.cos", @"as" : @"cos"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.div", @"as" : @"div"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$div", @"type" : @"Number"},
    @{@"op" : @"setType", @"container" : @"$comp", @"id" : @"$mul", @"type" : @"Number"},
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$picker",
      @"inputs" : @ {
        @"Option" : @ {@"from" : @"$style.Out[0]"},
        @"In[1]" : @"#808080",
        @"In[2]" : @"#FF0000",
        @"In[3]" : @"#00FF00",
        @"In[4]" : @"#0000FF",
        @"In[5]" : @"#00FFFF",
        @"In[6]" : @"#000000"
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$sin",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$cos",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$div",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$sin.Out[0]"}, @"In[1]" : @ {@"from" : @"$cos.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$mul",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$div.Out[0]"}, @"In[1]" : @1000}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$salida",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r1",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @8, @"Y" : @107},
        @"Size" : @ {@"W" : @124, @"H" : @42},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r2",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @82, @"Y" : @0},
        @"Size" : @ {@"W" : @52, @"H" : @90},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r3",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @0, @"Y" : @0},
        @"Size" : @ {@"W" : @71, @"H" : @95},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
  ];

  JSONObj *result = [self _edit:editCmd container:@"root" modelController:editor.modelController];

  XCTAssertNil(result[@"error"], @"%@", result);

  // It must have 1 document component
  XCTAssertEqual(1, editor.modelController.composition.documentComponents.count);

  auto component = editor.modelController.composition.documentComponents.anyObject;
  XCTAssertEqual(1, component.outputs.count);

  auto stylePort = [component findInputPortWithName:@"Style"];
  XCTAssertNotNil(stylePort);

  auto valPort = [component findInputPortWithName:@"Val"];
  XCTAssertNotNil(valPort);
}

- (void)test_CreateComponent_Directly
{
  const DEIdentifier screen = DIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen(screen));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  XCTAssertEqual(0, editor.modelController.composition.documentComponents.count);

  auto screenID = [self _idOf:screen from:editor.modelController];

  JSONArr *editCmd = @[
    // A new empty layer component: its top Group is 134×149. "$comp" is the component as a `container`,
    // and its top Group as an `id` or `parent` inside it.
    @{
      @"op" : @"createComponent",
      @"kind" : @"layer",
      @"name" : @"component1",
      @"size" : @ {@"W" : @134, @"H" : @149},
      @"as" : @"comp"
    },
    @{
      @"op" : @"editComponent",
      @"component" : @"$comp",
      @"addInputs" : @[
        @{
          @"name" : @"Style",
          @"type" : @"Enum",
          @"options" : @[ @"Grey", @"Red", @"Green", @"Blue", @"Cyan", @"Black" ],
          @"default" : @"Grey",
          @"category" : @"Extra",
          @"as" : @"style"
        },
        @{@"name" : @"Val", @"type" : @"Number", @"default" : @0, @"category" : @"Extra", @"as" : @"val"},
      ],
      @"addOutputs" : @[ @{@"name" : @"Salida", @"type" : @"Number", @"as" : @"salida"} ]
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @0,
      @"as" : @"r1"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @1,
      @"as" : @"r2"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.layer.rectangle",
      @"parent" : @"$comp",
      @"index" : @2,
      @"as" : @"r3"
    },
    @{
      @"op" : @"add",
      @"container" : @"$comp",
      @"prototype" : @"builtin.multiplexer",
      @"type" : @"Color",
      @"as" : @"picker"
    },
    @{@"op" : @"setPortCount", @"container" : @"$comp", @"id" : @"$picker", @"inputs" : @7},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.sin", @"as" : @"sin"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.cos", @"as" : @"cos"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.div", @"as" : @"div"},
    @{@"op" : @"add", @"container" : @"$comp", @"prototype" : @"builtin.math.mul", @"as" : @"mul"},
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$picker",
      @"inputs" : @ {
        @"Option" : @ {@"from" : @"$style.Out[0]"},
        @"In[1]" : @"#808080",
        @"In[2]" : @"#FF0000",
        @"In[3]" : @"#00FF00",
        @"In[4]" : @"#0000FF",
        @"In[5]" : @"#00FFFF",
        @"In[6]" : @"#000000"
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$sin",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$cos",
      @"inputs" : @ {@"Angle" : @ {@"from" : @"$val.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$div",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$sin.Out[0]"}, @"In[1]" : @ {@"from" : @"$cos.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$mul",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$div.Out[0]"}, @"In[1]" : @1000}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$salida",
      @"inputs" : @ {@"In[0]" : @ {@"from" : @"$mul.Out[0]"}}
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r1",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @8, @"Y" : @107},
        @"Size" : @ {@"W" : @124, @"H" : @42},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r2",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @82, @"Y" : @0},
        @"Size" : @ {@"W" : @52, @"H" : @90},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    @{
      @"op" : @"set",
      @"container" : @"$comp",
      @"id" : @"$r3",
      @"inputs" : @ {
        @"Position" : @ {@"X" : @0, @"Y" : @0},
        @"Size" : @ {@"W" : @71, @"H" : @95},
        @"Color" : @ {@"from" : @"$picker.Out[0]"}
      }
    },
    // Place an instance in the Screen (runs in the call's container, root) and set its inputs.
    @{@"op" : @"add", @"prototype" : @"$comp", @"parent" : screenID, @"index" : @0, @"as" : @"c1"},
    @{
      @"op" : @"set",
      @"id" : @"$c1",
      @"inputs" : @ {@"Position" : @ {@"X" : @105, @"Y" : @171}, @"Style" : @"Red", @"Val" : @45}
    },
  ];

  JSONObj *result = [self _edit:editCmd container:@"root" modelController:editor.modelController];
  XCTAssertNil(result[@"error"], @"%@", result);

  XCTAssertEqual(1, editor.modelController.composition.documentComponents.count);
  NSString *prototype = result[@"components"][@"comp"];
  XCTAssertNotNil(prototype);
  auto component = [editor.modelController.composition documentComponentWithPrototype:prototype];
  XCTAssertTrue(component.isLayer);
  XCTAssertEqual(1, component.outputs.count);
  XCTAssertNotNil([component findInputPortWithName:@"Style"]);
  XCTAssertNotNil([component findInputPortWithName:@"Val"]);
  XCTAssertEqual(1, component.layerHierarchy.root.sublayers.count); // the top Group
  XCTAssertEqual(3, component.layerHierarchy.root.sublayers.firstObject.sublayers.count); // the 3 rectangles
}

@end

NS_ASSUME_NONNULL_END
