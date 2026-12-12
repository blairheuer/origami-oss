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

#import <LayerHierarchyLib/DEInspectorRowModel.h>
#import <LayerHierarchyLib/DELayerNavigationItem.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DELayerHierarchyModelContractTests : XCTestCase
@end

@interface DETestImage : NSImage
@end

@implementation DETestImage

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

@end

@implementation DELayerHierarchyModelContractTests

- (void)testLayerNavigationItemContractCoversEveryProperty
{
  NSImage *image = [[DETestImage alloc] initWithSize:NSMakeSize(1, 1)];
  DEModelFactory factory = ^{
    return [[DELayerNavigationItem alloc] initWithTitle:@"title" image:image patchIdentifier:1];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DELayerNavigationItem.class, factory, @{
    @"title" : @"other-title",
    @"image" : [[DETestImage alloc] initWithSize:NSMakeSize(2, 2)],
    @"patchIdentifier" : @2,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testInspectorRowModelFactoriesAndMatchers
{
  id port = [NSObject new];
  id otherPort = [NSObject new];
  id patchInstance = [NSObject new];
  NSArray *ports = @[ port, otherPort ];
  DEInspectorRowModel *portRow = [DEInspectorRowModel portWithPort:port];
  DEInspectorRowModel *multipleSelectionRow = [DEInspectorRowModel multipleSelectionWithPorts:ports];
  DEInspectorRowModel *canvasRow =
    [DEInspectorRowModel canvasEditorDataWithArtboardIdentifier:12 canvasEditorProperty:DECanvasEditorPropertyPosition];
  DEInspectorRowModel *decoratorRow = [DEInspectorRowModel decoratorWithDecoratorType:DEDecoratorRowTypeLine];
  DEInspectorRowModel *shaderRow = [DEInspectorRowModel shaderCodeWithPatchInstance:patchInstance];

  __block NSUInteger matchedCases = 0;
  [portRow
            matchPort:^(id matchedPort) {
              XCTAssertEqual(matchedPort, port);
              matchedCases |= 1;
            }
    multipleSelection:nil
     canvasEditorData:nil
            decorator:nil
           shaderCode:nil];
  [multipleSelectionRow matchPort:nil
                multipleSelection:^(NSArray *matchedPorts) {
                  XCTAssertEqualObjects(matchedPorts, ports);
                  matchedCases |= 2;
                }
                 canvasEditorData:nil
                        decorator:nil
                       shaderCode:nil];
  [canvasRow matchPort:nil
     multipleSelection:nil
      canvasEditorData:^(DEIdentifier identifier, DECanvasEditorPropertyType property) {
        XCTAssertEqual(identifier, 12u);
        XCTAssertEqual(property, DECanvasEditorPropertyPosition);
        matchedCases |= 4;
      }
             decorator:nil
            shaderCode:nil];
  [decoratorRow matchPort:nil
        multipleSelection:nil
         canvasEditorData:nil
                decorator:^(DEDecoratorRowType type) {
                  XCTAssertEqual(type, DEDecoratorRowTypeLine);
                  matchedCases |= 8;
                }
               shaderCode:nil];
  [shaderRow matchPort:nil
     multipleSelection:nil
      canvasEditorData:nil
             decorator:nil
            shaderCode:^(id matchedPatchInstance) {
              XCTAssertEqual(matchedPatchInstance, patchInstance);
              matchedCases |= 16;
            }];

  XCTAssertEqual(matchedCases, 31u);
  XCTAssertEqual([portRow copy], portRow);
  XCTAssertEqualObjects(portRow, [DEInspectorRowModel portWithPort:port]);
  XCTAssertEqual(portRow.hash, [DEInspectorRowModel portWithPort:port].hash);
  XCTAssertNotEqualObjects(portRow, multipleSelectionRow);
  XCTAssertTrue([portRow.description containsString:@"port"]);
  XCTAssertTrue([multipleSelectionRow.description containsString:@"ports"]);
  XCTAssertTrue([canvasRow.description containsString:@"artboardIdentifier"]);
  XCTAssertTrue([canvasRow.description containsString:@"canvasEditorProperty"]);
  XCTAssertTrue([decoratorRow.description containsString:@"decoratorType"]);
  XCTAssertTrue([shaderRow.description containsString:@"patchInstance"]);
}

@end
