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

#import "DEJNode.h"
#import "DEJPluginRegistry.h"
#import "DEJTypePlugin.h"

#pragma mark - Mock Plugin for Testing

@interface DEJMockDatePlugin : NSObject <DEJTypePlugin>
@end

@implementation DEJMockDatePlugin

- (NSString *)pluginIdentifier
{
  return @"com.meta.visualjsoneditor.mock.date";
}

- (NSString *)typeName
{
  return @"Date";
}

- (NSInteger)underlyingJsonType
{
  return DEJNodeTypeString;
}

- (BOOL)canHandleValue:(id)value
{
  if (![value isKindOfClass:[NSString class]]) {
    return NO;
  }
  NSString *string = (NSString *)value;
  // Simple check for ISO 8601 date format
  return [string containsString:@"T"] && [string containsString:@"-"] && string.length >= 10;
}

- (NSView *)editorViewForNode:(DEJNode *)node
{
  return nil;
}

- (id)defaultValue
{
  return @"2024-01-01T00:00:00Z";
}

- (nullable id)parseFromString:(NSString *)string
{
  return string;
}

- (NSString *)stringFromValue:(id)value
{
  return value;
}

- (NSString *)displayStringForValue:(id)value
{
  return [NSString stringWithFormat:@"Date: %@", value];
}

- (nullable NSString *)typeIconSymbolName
{
  return @"calendar";
}

- (nullable NSString *)validationErrorForValue:(id)value
{
  return nil;
}

@end

#pragma mark - Mock Color Plugin for Testing

@interface DEJMockColorPlugin : NSObject <DEJTypePlugin>
@end

@implementation DEJMockColorPlugin

- (NSString *)pluginIdentifier
{
  return @"com.meta.visualjsoneditor.mock.color";
}

- (NSString *)typeName
{
  return @"Color";
}

- (NSInteger)underlyingJsonType
{
  return DEJNodeTypeString;
}

- (BOOL)canHandleValue:(id)value
{
  if (![value isKindOfClass:[NSString class]]) {
    return NO;
  }
  NSString *string = (NSString *)value;
  // Simple check for hex color format
  return [string hasPrefix:@"#"] && (string.length == 7 || string.length == 9);
}

- (NSView *)editorViewForNode:(DEJNode *)node
{
  return nil;
}

- (id)defaultValue
{
  return @"#000000";
}

- (nullable id)parseFromString:(NSString *)string
{
  return string;
}

- (NSString *)stringFromValue:(id)value
{
  return value;
}

- (NSString *)displayStringForValue:(id)value
{
  return [NSString stringWithFormat:@"Color: %@", value];
}

- (nullable NSString *)typeIconSymbolName
{
  return @"paintpalette";
}

- (nullable NSString *)validationErrorForValue:(id)value
{
  return nil;
}

@end

#pragma mark - Tests

@interface DEJPluginRegistryTests : XCTestCase
@property (nonatomic, strong) DEJMockDatePlugin *datePlugin;
@property (nonatomic, strong) DEJMockColorPlugin *colorPlugin;
@end

@implementation DEJPluginRegistryTests

- (void)setUp
{
  [super setUp];
  // Clear registry before each test
  [[DEJPluginRegistry sharedRegistry] removeAllPlugins];
  self.datePlugin = [[DEJMockDatePlugin alloc] init];
  self.colorPlugin = [[DEJMockColorPlugin alloc] init];
}

- (void)tearDown
{
  [[DEJPluginRegistry sharedRegistry] removeAllPlugins];
  [super tearDown];
}

#pragma mark - Singleton Tests

- (void)testSharedRegistryReturnsSameInstance
{
  DEJPluginRegistry *registry1 = [DEJPluginRegistry sharedRegistry];
  DEJPluginRegistry *registry2 = [DEJPluginRegistry sharedRegistry];
  XCTAssertEqual(registry1, registry2);
}

#pragma mark - Registration Tests

- (void)testRegisterPlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];

  XCTAssertEqual(registry.allPlugins.count, 1u);
  XCTAssertEqual(registry.allPlugins.firstObject, self.datePlugin);
}

- (void)testRegisterMultiplePlugins
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  XCTAssertEqual(registry.allPlugins.count, 2u);
}

- (void)testRegisterPluginReplacesExisting
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];

  // Create two plugins with the same identifier
  DEJMockDatePlugin *plugin1 = [[DEJMockDatePlugin alloc] init];
  DEJMockDatePlugin *plugin2 = [[DEJMockDatePlugin alloc] init];

  [registry registerPlugin:plugin1];
  [registry registerPlugin:plugin2];

  // Should have only one plugin
  XCTAssertEqual(registry.allPlugins.count, 1u);
  // Should be the second one
  XCTAssertEqual(registry.allPlugins.firstObject, plugin2);
}

#pragma mark - Unregistration Tests

- (void)testUnregisterPlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  [registry unregisterPluginWithIdentifier:self.datePlugin.pluginIdentifier];

  XCTAssertEqual(registry.allPlugins.count, 1u);
  XCTAssertEqual(registry.allPlugins.firstObject, self.colorPlugin);
}

- (void)testUnregisterNonExistentPlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];

  // Should not crash
  [registry unregisterPluginWithIdentifier:@"non.existent.plugin"];

  XCTAssertEqual(registry.allPlugins.count, 1u);
}

- (void)testRemoveAllPlugins
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  [registry removeAllPlugins];

  XCTAssertEqual(registry.allPlugins.count, 0u);
}

#pragma mark - Lookup Tests

- (void)testPluginWithIdentifier
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  id<DEJTypePlugin> found = [registry pluginWithIdentifier:@"com.meta.visualjsoneditor.mock.date"];
  XCTAssertEqual(found, self.datePlugin);
}

- (void)testPluginWithIdentifierNotFound
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];

  id<DEJTypePlugin> found = [registry pluginWithIdentifier:@"non.existent.plugin"];
  XCTAssertNil(found);
}

- (void)testPluginForValueReturnsDatePlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  id<DEJTypePlugin> found = [registry pluginForValue:@"2024-01-15T10:30:00Z"];
  XCTAssertEqual(found, self.datePlugin);
}

- (void)testPluginForValueReturnsColorPlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  id<DEJTypePlugin> found = [registry pluginForValue:@"#FF5500"];
  XCTAssertEqual(found, self.colorPlugin);
}

- (void)testPluginForValueReturnsNilForUnhandledValue
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  id<DEJTypePlugin> found = [registry pluginForValue:@"just a plain string"];
  XCTAssertNil(found);
}

- (void)testPluginForValueReturnsFirstMatchingPlugin
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];

  // Register date plugin first
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  // Date plugin should be returned first (registered first)
  id<DEJTypePlugin> found = [registry pluginForValue:@"2024-01-15T10:30:00Z"];
  XCTAssertEqual(found, self.datePlugin);
}

- (void)testAllPluginsForValue
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  NSArray<id<DEJTypePlugin>> *matching = [registry allPluginsForValue:@"2024-01-15T10:30:00Z"];
  XCTAssertEqual(matching.count, 1u);
  XCTAssertEqual(matching.firstObject, self.datePlugin);
}

- (void)testAllPluginsForValueReturnsEmptyForUnhandled
{
  DEJPluginRegistry *registry = [DEJPluginRegistry sharedRegistry];
  [registry registerPlugin:self.datePlugin];
  [registry registerPlugin:self.colorPlugin];

  NSArray<id<DEJTypePlugin>> *matching = [registry allPluginsForValue:@"plain text"];
  XCTAssertEqual(matching.count, 0u);
}

#pragma mark - Plugin Protocol Tests

- (void)testDatePluginIdentifier
{
  XCTAssertEqualObjects(self.datePlugin.pluginIdentifier, @"com.meta.visualjsoneditor.mock.date");
}

- (void)testDatePluginTypeName
{
  XCTAssertEqualObjects(self.datePlugin.typeName, @"Date");
}

- (void)testDatePluginUnderlyingType
{
  XCTAssertEqual(self.datePlugin.underlyingJsonType, DEJNodeTypeString);
}

- (void)testDatePluginCanHandleValidDate
{
  XCTAssertTrue([self.datePlugin canHandleValue:@"2024-01-15T10:30:00Z"]);
  XCTAssertTrue([self.datePlugin canHandleValue:@"2024-12-31T23:59:59"]);
}

- (void)testDatePluginCannotHandleInvalidDate
{
  XCTAssertFalse([self.datePlugin canHandleValue:@"not a date"]);
  XCTAssertFalse([self.datePlugin canHandleValue:@"2024-01-15"]);
  XCTAssertFalse([self.datePlugin canHandleValue:@12345]);
}

- (void)testDatePluginDefaultValue
{
  XCTAssertEqualObjects(self.datePlugin.defaultValue, @"2024-01-01T00:00:00Z");
}

- (void)testColorPluginCanHandleValidColor
{
  XCTAssertTrue([self.colorPlugin canHandleValue:@"#FF5500"]);
  XCTAssertTrue([self.colorPlugin canHandleValue:@"#FF550080"]);
}

- (void)testColorPluginCannotHandleInvalidColor
{
  XCTAssertFalse([self.colorPlugin canHandleValue:@"not a color"]);
  XCTAssertFalse([self.colorPlugin canHandleValue:@"FF5500"]);
  XCTAssertFalse([self.colorPlugin canHandleValue:@"#FFF"]);
}

@end
