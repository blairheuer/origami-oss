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

#import "DEDebugComponentReferenceCommand.h"

#import <EditorLib/DEEditor.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Engine/composition/composition.h>
#import <Engine/core/engine.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DComponentReference.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEIdentifier.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/NSNumber+DEIdentifier.h>

using namespace diamond::engine;

// We don't want to update this every run loop tick so define an update interval
static const NSTimeInterval kMonitorUpdateFrequency = .5; // 1/2 second

@implementation DEDebugComponentReferenceCommand {
  NSTimeInterval _nextUpdateTime;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  auto *const definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"component-reference"
                               type:DDebugCommandTypeDocument
                        description:@"Shows component references for various components in document."];

  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"prototype"
                        shortName:@"p"
                         optional:YES
                      description:@"Only print for component matching prototype."];

  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"mainUUID"
                        shortName:@"m"
                         optional:YES
                      description:@"Only print for component matching mainUUID."];

  [definition addArgumentWithType:DDebugArgumentTypeString
                             name:@"identifier"
                        shortName:@"i"
                         optional:YES
                      description:@"Print for component instance matching identifier. Defaults to selection."];

  return definition;
}

template <class T> NS_INLINE std::string _uuidToString(const diamond::engine::UUIDBase<T> &uuid)
{
  const std::string s = static_cast<const std::string &>(uuid);
  return s.empty() ? "<empty>" : s;
}

NS_INLINE std::string _prototypeToString(const std::string &prototype)
{
  return prototype.empty() ? "nil" : prototype;
}

NS_INLINE std::string componentReferenceString(const diamond::engine::ComponentReference &componentReference,
                                               const size_t indentation)
{
  const std::string indent(indentation * 2, ' ');

  return indent + " - mainUUID: " + _uuidToString(componentReference.mainUUID()) + "\n" + indent +
    " - sourceUUID: " + _uuidToString(componentReference.sourceUUID()) + "\n" + indent +
    " - versionUUID: " + _uuidToString(componentReference.versionUUID()) + "\n" + indent +
    " - legacyPrototype: " + _prototypeToString(componentReference.legacyPrototype()) + "\n";
}

NS_INLINE void
printPatchInfo(const diamond::engine::Patch &patch, DEPatchEditorData *const editorData, id<DDebugConsoleOutput> output)
{
  __block std::string result =
    " * " + patch.name + " (" + patch.prototype + ")\n" + componentReferenceString(patch.componentReference, 1);

  if (auto *const unlinkedPrototype = editorData.unlinkedPrototype; unlinkedPrototype.length) {
    result += "   * Unlinked From Legacy Prototype: " + diamond::fromNSString(unlinkedPrototype) + "\n";
  }
  if (auto *const unlinkedComponentReferences = editorData.unlinkedComponentReferences;
      unlinkedComponentReferences.count) {
    [unlinkedComponentReferences enumerateObjectsUsingBlock:^(DComponentReference *_Nonnull unlinkedComponentReference,
                                                              NSUInteger idx,
                                                              BOOL *_Nonnull stop) {
      result += "   * Unlinked From Component Reference (" + std::to_string(idx) + ")\n" +
        componentReferenceString(unlinkedComponentReference.toComponentReference, 2);
    }];
  }

  [output writeInfoSameLine:@"%@", [NSString stringWithCString:result.c_str() encoding:NSUTF8StringEncoding]];
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Skip frames
  const NSTimeInterval currentTick = NSDate.timeIntervalSinceReferenceDate;
  if (currentTick < _nextUpdateTime) {
    return DDebugCommandActionContinue;
  }
  _nextUpdateTime = currentTick + kMonitorUpdateFrequency;

  // Update!
  [output clearScreen];

  const DEIdentifier onlyInstanceID = [context readArgumentAsNumber:@"identifier"];
  NSArray<NSNumber *> *const onlyInstanceIDs =
    onlyInstanceID ? @[ @(onlyInstanceID) ] : self.editor.focus.selectedPatches;
  NSString *const onlyPrototype = [context readArgument:@"prototype"];
  NSString *const onlyMainUUID = [context readArgument:@"mainUUID"];

  const auto engine = [self engineFromContext:context];
  if (!engine) {
    return DDebugCommandActionTerminate;
  }
  const auto &composition = engine->composition();

  // Write the document component source, unless observing something specific.
  if (onlyInstanceID == DEIdentifierInvalid && onlyPrototype.length == 0 && onlyMainUUID.length == 0) {
    [output writeInfo:@"Document Component Source: %@",
                      diamond::toNSString(_uuidToString(composition->componentSourceUUID()))];
    [output writeNewLine];
  }

  // Overly complex logic to only write section headers if we write something in that section.
  __block NSString *sectionHeader = nil;
  __block BOOL hasWrittenSection = NO;
  void (^startSection)(NSString *) = ^(NSString *header) {
    hasWrittenSection = NO;
    sectionHeader = header;
  };
  BOOL (^shouldPrint)(const diamond::engine::Patch &) = ^BOOL(const diamond::engine::Patch &patch) {
    if (onlyPrototype.length != 0 && ![onlyPrototype isEqualToString:diamond::toNSString(patch.prototype)]) {
      return NO;
    }
    if (onlyMainUUID.length != 0 &&
        ![onlyMainUUID isEqualToString:diamond::toNSString(patch.componentReference.mainUUID())]) {
      return NO;
    }
    if (onlyInstanceID != DEIdentifierInvalid && ![onlyInstanceIDs containsObject:@(patch.identifier)]) {
      return NO;
    }
    if (!hasWrittenSection) {
      [output writeInfo:@"%@", sectionHeader];
      hasWrittenSection = YES;
    }
    return YES;
  };
  void (^endSection)(void) = ^(void) {
    if (hasWrittenSection) {
      [output writeNewLine];
    }
  };

  // Search instances in current container.
  if (onlyInstanceIDs.count) {
    startSection(@"Component Instances");
    NSArray<DEPatchInstance *> *const patchInstances =
      [self.editor.currentContainer.patchGraph findPatchesWithIdentifiers:onlyInstanceIDs];
    for (DEPatchInstance *const patchInstance in patchInstances) {
      const auto patch = diamond::wirePatchFromPatchModel(patchInstance);
      if (shouldPrint(patch)) {
        printPatchInfo(patch, patchInstance.editorData, output);
      }
    }
    endSection();
  }

  startSection(@"Document Components");
  for (const auto &[_, component] : composition->documentComponents()) {
    const auto &patch = component.patch;
    if (shouldPrint(patch)) {
      printPatchInfo(patch, nil, output);
    }
  }
  endSection();

  startSection(@"External Components");
  for (const auto &[_, component] : composition->externalComponents()) {
    const auto &patch = component.container.patch;
    if (shouldPrint(patch)) {
      printPatchInfo(patch, nil, output);
    }
  }
  endSection();

  return DDebugCommandActionContinue;
}

@end
