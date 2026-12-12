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

#import "DEDebugValueCommands.h"

#import <DebugCore/DebugCore.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorModel/DEInsertionModel.h>
#import <Engine/composition/composition.h>
#import <Engine/core/engine.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECompositionStatistics.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <PixelcloudPreferences/DEPixelcloudPreferences.h>

#import "DEEditorViewController+DebugConsole.h"

using namespace diamond::engine;

NS_INLINE void printPort(NSString *prefix, const Value &value, id<DDebugConsoleOutput> output, BOOL asError)
{
  std::string valueString;
  if (value.type() == Type::UNSTRUCTURED) {
    const auto uu = value.asUnstructuredRefOrCopy();
    valueString = uu.unstructured.asDebugString();
  } else {
    valueString = to_string(value);
  }

  NSString *format = @"%@ type: %s, value: { %@ }";
  if (asError) {
    [output writeError:format,
                       prefix,
                       EnumNameType(value.type()),
                       [NSString stringWithCString:valueString.c_str() encoding:NSUTF8StringEncoding]];
  } else {
    [output writeInfo:format,
                      prefix,
                      EnumNameType(value.type()),
                      [NSString stringWithCString:valueString.c_str() encoding:NSUTF8StringEncoding]];
  }
}

@implementation DEPrintValueCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"value"
                               type:DDebugCommandTypeDocument
                        description:@"Logs either the value of a port or all port values from a patch"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"id"
                        shortName:@"i"
                         optional:YES
                      description:@"The identifier of the patch to log values from all ports"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"port"
                        shortName:@"p"
                         optional:YES
                      description:@"The identifier of a single port to log values from"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  __block DEPatchInstance *patch = nil;
  __block DEPortModel *portModel = nil;

  if ([context hasValueForArgument:@"id"]) {
    // Find the patch
    patch = [self.editorViewController.currentContainerInsertionModel.patch
      findPatchWithIdentifier:[context readArgumentAsIdentifier:@"id"]];
    if (!patch) {
      [output writeError:@"Failed to find patch with identifier %llu", [context readArgumentAsIdentifier:@"id"]];
      return DDebugCommandActionTerminate;
    }
  } else if ([context hasValueForArgument:@"port"]) {
    [self.editorViewController.currentContainerInsertionModel.patch
      findPortIdentifier:[context readArgumentAsIdentifier:@"port"]
               withBlock:^(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
                 portModel = port;
                 patch = owner;
               }];
    if (!portModel) {
      [output writeError:@"Failed to find port with identifier %llu", [context readArgumentAsIdentifier:@"port"]];
      return DDebugCommandActionTerminate;
    }
  } else {
    [output writeError:@"Expect either -i or -p to specify a patch or port identifier"];
    return DDebugCommandActionTerminate;
  }

  const auto engine = [self engineFromContext:context];
  if (!engine) {
    [output writeError:@"No engine!"];
    return DDebugCommandActionTerminate;
  }

  void (^logPorts)(NSArray<DEPortModel *> *) = ^(NSArray<DEPortModel *> *ports) {
    [ports enumerateObjectsUsingBlock:^(DEPortModel *currentPortModel, NSUInteger idx, BOOL *stop) {
      [self _logPortModel:currentPortModel context:context editorController:self.editorViewController output:output];
    }];
  };

  if (portModel != nil) {
    logPorts(@[ portModel ]);
    return DDebugCommandActionTerminate;
  } else {
    if (patch.inputs.count) {
      [output writeInfo:@"Patch %llu Inputs", patch.identifier];
      logPorts(patch.inputs);
    }
    if (patch.outputs.count) {
      [output writeInfo:@"Patch %llu Outputs", patch.identifier];
      logPorts(patch.outputs);
    }
  }
  return DDebugCommandActionTerminate;
}

- (void)_logPortModel:(DEPortModel *)portModel
              context:(id<DDebugExecutionContext>)context
     editorController:(DEEditorViewController *)editorController
               output:(id<DDebugConsoleOutput>)output
{
  DEIdentifier portId = portModel.identifier;

  [output writeInfo:@"Port %llu - %@", portId, portModel.name];

  // See if we have a set value in the editor
  DEValue *editorValue = editorController.modelController.portValues[@(portId)];
  if (editorValue) {
    [output writeInfo:@" - editor value: %@", editorValue];
  } else {
    [output writeInfo:@" - editor value: %@ (DEFAULT)", portModel.defaultValue];
  }

  // Find the value in the engine too
  // TODO: Restore ability to find engine value.
  [output writeError:@" - engine value: Lookup not currently supported"];
}

@end

@implementation DEPrintCompositionCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"composition"
                               type:DDebugCommandTypeDocument
                        description:@"logs information about the currently opened prototype/composition"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"stats"
                        shortName:@"s"
                         optional:YES
                      description:@"Pass this to show general stats of the composition"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"file-metadata"
                        shortName:@"f"
                         optional:YES
                      description:@"Pass this to show file metadata"];

  return definition;
}

- (void)_printValuesForContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  const auto engine = [self engineFromContext:context];
  if (!engine) {
    return;
  }
  const auto &composition = engine->composition();
  [output writeInfo:@"Composition File ID %@",
                    [NSString stringWithCString:composition->fileId().c_str() encoding:NSUTF8StringEncoding]];

  const auto &values = composition->values();
  for (const auto &it : values) {
    printPort([NSString stringWithFormat:@"%llu =", it.first], it.second, output, false);
  }
}

- (void)_printStatsForContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  auto compStats = [DECompositionStatistics statisticsForComposition:self.modelController.composition
                                                     withValueReader:self.modelController.portValuesManager
                                      externalComponentClassificator:[DEPatchLibrary sharedLibrary]
                                                          mainLookup:self.modelController.mainLookup];

  [output writeInfo:@"layers %ld (masks %ld)", compStats.layerPatchesCount, compStats.maskedLayersCount];
  [output writeInfo:@"logic patches %ld", compStats.logicPatchesCount];
  [output writeInfo:@"device API patches %ld", compStats.deviceAPIPatchesCount];
  [output writeLine:@""];
  [output writeInfo:@"layer component instances %ld", compStats.localLayerComponentInstances];
  [output writeInfo:@"local component instances %ld", compStats.localPatchComponentInstances];
  [output writeLine:@""];
  [output writeInfo:@"main document components nonlayers(%ld) layers(%ld)",
                    compStats.localMainPatchComponents,
                    compStats.localMainLayerComponents];
  [output writeInfo:@"external components %ld", compStats.externalComponentCount];
  [output writeLine:@""];
  [output writeInfo:@"layout enabled groups %ld", compStats.layoutEnabledGroups];
  [output writeInfo:@"layerInfo on layout %ld", compStats.layerInfoOnLayoutCount];
  [output writeInfo:@"dataPatch output connections %ld", compStats.dataPatchOutputConnections];
  [output writeInfo:@"thirdParty component instances %ld", compStats.thirdPartyComponentInstances];
  [output writeInfo:@"core system component instances %ld", compStats.coreSystemComponentInstances];
}

- (void)_printFileMetadataForContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  const auto engine = [self engineFromContext:context];
  if (!engine) {
    return;
  }
  const auto &composition = engine->composition();

  DEDocument *document = self.editorViewController.document;
  NSString *identifier = document.identifier;
  NSString *previousIdentifier = document.previousIdentifier;
  NSDate *creationDate = document.fileCreationDate;
  NSDate *addedDate = document.dateAdded;
  NSString *compositionIdentifier = [NSString stringWithCString:composition->fileId().c_str()
                                                       encoding:NSUTF8StringEncoding];

  NSString *prototypeInfoSavedStateString = @"";
  if (![identifier isEqualToString:compositionIdentifier]) {
    prototypeInfoSavedStateString = @"[Unsaved]";
  }
  NSString *pixelcloudCode = [DEPixelcloudPreferences shortCodeForFileIdentifier:identifier];
  [output writeInfo:@"%@Prototype ID: %@", prototypeInfoSavedStateString, identifier];
  [output writeInfo:@"%@Previous ID :%@", prototypeInfoSavedStateString, previousIdentifier];
  [output writeInfo:@"%@Created Date: %@ (%@)",
                    prototypeInfoSavedStateString,
                    creationDate,
                    @(creationDate.timeIntervalSince1970)];
  [output writeInfo:@"Added Date: %@ (%@)", addedDate, @(addedDate.timeIntervalSince1970)];
  [output writeInfo:@"Tracked Pixelcloud Code: %@", pixelcloudCode];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if ([context hasValueForArgument:@"stats"]) {
    [self _printStatsForContext:context output:output];
  } else if ([context hasValueForArgument:@"file-metadata"]) {
    [self _printFileMetadataForContext:context output:output];
  } else {
    [self _printValuesForContext:context output:output];
  }
  return DDebugCommandActionTerminate;
}

@end
