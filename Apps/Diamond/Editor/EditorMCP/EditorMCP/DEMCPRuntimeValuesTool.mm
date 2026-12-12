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

#import "DEMCPRuntimeValuesTool.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+RuntimeValues.h>
#import <EditorLib/DERuntimeValues.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <EditorMCP/DEMCPInstanceTarget.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <EditorMCP/DEMCPToolAnswer.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

static const int64_t kDEMCPRuntimeValuesTimeoutSeconds = 5;

NS_ASSUME_NONNULL_BEGIN

/// The port named `name` (a read key) on the patch: an output, else an input.
static DEPortModel *_Nullable _portNamed(NSString *name, DEPatchInstance *patch)
{
  const NSUInteger outputIndex = [DEMCPPortKeys(patch.outputs, @"Out") indexOfObject:name];
  if (outputIndex != NSNotFound) {
    return patch.outputs[outputIndex];
  }
  const NSUInteger inputIndex = [DEMCPPortKeys(patch.inputs, @"In") indexOfObject:name];
  return inputIndex == NSNotFound ? nil : patch.inputs[inputIndex];
}

/// The port a `fullLoops` entry names in the container, or nil: `"<patch id>.<port>"` (an output by that name, else an
/// input) or `"<patch id>.in.<port>"` (the input).
static DEPortModel *_Nullable _portForReference(NSString *reference,
                                                DEPatchContainer *container,
                                                DEModelController *modelController)
{
  const NSRange dot = [reference rangeOfString:@"."];
  if (dot.location == NSNotFound) {
    return nil;
  }
  DEPatchInstance *const patch =
    DEMCPPatchForShortID([reference substringToIndex:dot.location], container, modelController);
  NSString *const portName = [reference substringFromIndex:NSMaxRange(dot)];
  if (!patch) {
    return nil;
  }
  if ([portName hasPrefix:@"in."]) {
    NSString *const inputName = [portName substringFromIndex:@"in.".length];
    const NSUInteger inputIndex = [DEMCPPortKeys(patch.inputs, @"In") indexOfObject:inputName];
    return inputIndex == NSNotFound ? nil : patch.inputs[inputIndex];
  }
  return _portNamed(portName, patch);
}

/// The input a connection ends at, when it carries enum names.
static DEPortModel *_Nullable _connectedInputWithEnumOptions(DEConnectionModel *connection, DEPatchContainer *container)
{
  DEPatchInstance *const target = [container findPatchWithIdentifier:connection.toPatch];
  DEPortModel *const input =
    [target.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *candidate, NSUInteger idx, BOOL *stop) {
      return candidate.identifier == connection.toPort;
    }];
  return input.editorData.enumOptions.count > 0 ? input : nil;
}

/// For an output that carries no enum names (bindings, splitters), the port its names come from: the patch's input of the
/// same name, else an input it is connected to. The port itself otherwise.
static DEPortModel *_portForEncoding(DEPortModel *port, DEPatchInstance *patch, DEPatchContainer *container)
{
  if (port.editorData.enumOptions.count > 0 || ![patch.outputs containsObject:port]) {
    return port;
  }
  NSString *const name = port.name;
  DEPortModel *const sameNamedInput = name
    ? [patch.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *input, NSUInteger idx, BOOL *stop) {
        return [input.name isEqualToString:name] && input.editorData.enumOptions.count > 0;
      }]
    : nil;
  if (sameNamedInput) {
    return sameNamedInput;
  }
  DEConnectionModel *const connection = [container.patchGraph.connections
    de_firstObjectPassingTest:^BOOL(DEConnectionModel *candidate, NSUInteger idx, BOOL *stop) {
      return candidate.fromPort == port.identifier && _connectedInputWithEnumOptions(candidate, container) != nil;
    }];
  if (connection) {
    return _connectedInputWithEnumOptions(connection, container) ?: port;
  }
  return port;
}

/// `{ key: value }` for the ports that have a runtime value.
static NSDictionary<NSString *, id> *_portValues(NSArray<DEPortModel *> *ports,
                                                 NSString *unnamedPrefix,
                                                 DEPatchInstance *patch,
                                                 DEPatchContainer *container,
                                                 DERuntimeValues *runtimeValues,
                                                 DEMCPValueEncoder *encoder)
{
  NSArray<NSString *> *const keys = DEMCPPortKeys(ports, unnamedPrefix);
  NSMutableDictionary<NSString *, id> *const values = [NSMutableDictionary dictionary];
  for (NSUInteger index = 0; index < ports.count; index++) {
    DEPortModel *const port = ports[index];
    if (DEValue *const value = runtimeValues.portValues[@(port.identifier)]) {
      values[keys[index]] = [encoder JSONForValue:value port:_portForEncoding(port, patch, container)];
    }
  }
  return values;
}

/// `{ key: [values] }` for the ports whose whole loop was asked for.
static NSDictionary<NSString *, id> *_fullLoops(NSArray<DEPortModel *> *ports,
                                                NSString *unnamedPrefix,
                                                DERuntimeValues *runtimeValues,
                                                DEMCPValueEncoder *encoder)
{
  NSArray<NSString *> *const keys = DEMCPPortKeys(ports, unnamedPrefix);
  NSMutableDictionary<NSString *, id> *const loops = [NSMutableDictionary dictionary];
  for (NSUInteger index = 0; index < ports.count; index++) {
    DEPortModel *const port = ports[index];
    if (NSArray<DEValue *> *const loop = runtimeValues.fullLoopValues[@(port.identifier)]) {
      loops[keys[index]] = [loop map:^id _Nullable(DEValue *value) {
        return [encoder JSONForValue:value port:port];
      }];
    }
  }
  return loops;
}

/// The read keys of the ports that are in `portIDs`.
static NSArray<NSString *> *
_keysOfPorts(NSArray<DEPortModel *> *ports, NSString *unnamedPrefix, NSSet<NSNumber *> *portIDs)
{
  NSArray<NSString *> *const keys = DEMCPPortKeys(ports, unnamedPrefix);
  return [[ports filter:^BOOL(DEPortModel *port) {
    return [portIDs containsObject:@(port.identifier)];
  }] map:^id(DEPortModel *port) {
    return keys[[ports indexOfObject:port]];
  }];
}

static NSDictionary<NSString *, id> *_patchEntry(DEPatchInstance *patch,
                                                 DEPatchContainer *container,
                                                 DERuntimeValues *runtimeValues,
                                                 DEMCPValueEncoder *encoder)
{
  NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
  NSDictionary<NSString *, id> *const inputs =
    _portValues(patch.inputs, @"In", patch, container, runtimeValues, encoder);
  if (inputs.count > 0) {
    entry[@"inputs"] = inputs;
  }
  NSDictionary<NSString *, id> *const outputs =
    _portValues(patch.outputs, @"Out", patch, container, runtimeValues, encoder);
  if (outputs.count > 0) {
    entry[@"outputs"] = outputs;
  }
  // Inputs and outputs apart: a binding's input and output share a name.
  NSMutableDictionary<NSString *, id> *const looped = [NSMutableDictionary dictionary];
  NSArray<NSString *> *const loopedInputs = _keysOfPorts(patch.inputs, @"In", runtimeValues.loopedPortIDs);
  NSArray<NSString *> *const loopedOutputs = _keysOfPorts(patch.outputs, @"Out", runtimeValues.loopedPortIDs);
  if (loopedInputs.count > 0) {
    looped[@"inputs"] = loopedInputs;
  }
  if (loopedOutputs.count > 0) {
    looped[@"outputs"] = loopedOutputs;
  }
  if (looped.count > 0) {
    entry[@"looped"] = looped;
  }
  NSMutableDictionary<NSString *, id> *const fullLoops = [NSMutableDictionary dictionary];
  NSDictionary<NSString *, id> *const inputLoops = _fullLoops(patch.inputs, @"In", runtimeValues, encoder);
  NSDictionary<NSString *, id> *const outputLoops = _fullLoops(patch.outputs, @"Out", runtimeValues, encoder);
  if (inputLoops.count > 0) {
    fullLoops[@"inputs"] = inputLoops;
  }
  if (outputLoops.count > 0) {
    fullLoops[@"outputs"] = outputLoops;
  }
  if (fullLoops.count > 0) {
    entry[@"fullLoops"] = fullLoops;
  }
  NSNumber *const loopCount = patch.isLayer ? runtimeValues.layerLoopCounts[@(patch.identifier)]
                                            : runtimeValues.patchLoopCounts[@(patch.identifier)];
  if (loopCount.unsignedIntegerValue > 1) {
    entry[@"loopCount"] = loopCount;
  }
  return entry;
}

static NSString *_notRunningMessage(DEMCPInstanceTarget *target)
{
  DEPatchContainer *const container = target.container;
  if (container.isRoot) {
    return @"The prototype is not running in the Viewer.";
  }
  if (!target.instancePath) {
    return [NSString
      stringWithFormat:
        @"The main component of %@ is not running: its default values exist only while its artboard "
        @"is on the canvas or the user is inside it. Pass the `path` of an instance, or call show to open the main "
        @"component first.",
        container.name];
  }
  return @"That instance is not running (for example, it is inside a loop whose count is 0).";
}

static DEMCPToolResult *_result(DERuntimeValues *_Nullable runtimeValues,
                                DEMCPInstanceTarget *target,
                                NSSet<NSNumber *> *_Nullable onlyPatches,
                                DEModelController *modelController)
{
  DEPatchContainer *const container = target.container;
  DERuntimeValues *const values = runtimeValues;
  if (!values || !container) {
    return [DEMCPToolResult errorWithMessage:_notRunningMessage(target)];
  }
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:container];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[modelController compactIdentifierRegistryForResources]
                                          resourceManager:modelController.resourceManager];
  NSMutableDictionary<NSString *, id> *const patches = [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, id> *const layers = [NSMutableDictionary dictionary];
  for (DEPatchInstance *patch in container.patchGraph.patches) {
    if (onlyPatches && ![onlyPatches containsObject:@(patch.identifier)]) {
      continue;
    }
    NSDictionary<NSString *, id> *const entry = _patchEntry(patch, container, values, encoder);
    NSString *const shortID = [registry compactStringForIdentifier:patch.identifier];
    if (entry.count > 0 && shortID) {
      (patch.isLayer ? layers : patches)[shortID] = entry;
    }
  }
  NSArray<NSString *> *const errors = [[values.errorPatches.allObjects filter:^BOOL(NSNumber *patchID) {
    return [container findPatchWithIdentifier:patchID.deIdentifierValue] != nil;
  }] map:^id _Nullable(NSNumber *patchID) {
    return [registry compactStringForIdentifier:patchID.deIdentifierValue];
  }];

  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"frame"] = @(values.frameNumber);
  result[@"container"] = DEMCPContainerKey(container);
  result[@"observing"] = container.isRoot ? @"viewer" : (target.instancePath ? @"instance" : @"defaults");
  if (target.instancePath) {
    result[@"path"] = DEMCPInstancePathEntries(modelController.composition.root, target.instancePath, modelController);
  }
  result[@"patches"] = patches;
  result[@"layers"] = layers;
  if (errors.count > 0) {
    result[@"errors"] = errors;
  }
  return [DEMCPToolResult successWithJSONObject:result];
}

static DEMCPToolResult *_resultWithDocument(DEMCPToolResult *result, NSString *sessionIdentifier)
{
  return [result
    mapSuccess:^id(id JSONObject) {
      NSMutableDictionary<NSString *, id> *const withDocument =
        [NSMutableDictionary dictionaryWithObject:sessionIdentifier forKey:@"document"];
      [withDocument addEntriesFromDictionary:DESafeDictionary(JSONObject) ?: @ {}];
      return [DEMCPToolResult successWithJSONObject:withDocument];
    }
    error:^id(NSString *message) {
      return [DEMCPToolResult errorWithMessage:message];
    }];
}

@implementation DEMCPRuntimeValuesTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"runtime_values";
}

- (NSString *)toolDescription
{
  return @"Returns what the running prototype computes this frame in the root or one component instance. One frame only. A Log patch (`builtin.debugOutputLog`) writes a value to logs every time it changes.\n"
         @"\n"
         @"Reading the result: `inputs` lists only inputs driven by a connection; the rest are in read.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"container" : @ {@"type" : @"string", @"description" : @"\"root\" or a component prototype."},
      @"path" : @ {
        @"type" : @"array",
        @"description" :
          @"Instances from the root to the one you mean (editor_state's `path` when the user is inside it).",
        @"items" : @ {
          @"type" : @"object",
          @"properties" : @ {
            @"instance" : @ {@"type" : @"string", @"description" : @"Instance id in the container that holds it."},
            @"loopIndex" :
              @ {@"type" : @"integer", @"description" : @"Which loop copy of the instance. Defaults to 0."},
          },
          @"required" : @[ @"instance" ],
        },
      },
      @"patches" :
        @ {@"type" : @"array", @"items" : @ {@"type" : @"string"}, @"description" : @"Only these patch and layer ids."},
      @"loopIndex" :
        @ {@"type" : @"integer", @"description" : @"For looped ports, which loop value to show. Defaults to 0."},
      @"fullLoops" : @ {
        @"type" : @"array",
        @"items" : @ {@"type" : @"string"},
        @"description" :
          @"Ports to return every loop value of: `<id>.<port>`, or `<id>.in.<port>` for an input. Other looped ports show only `loopIndex`.",
      },
    },
    @"required" : @[ @"document", @"container" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."]);
    return;
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents "
                                                                   @"for the open documents.",
                                                                   sessionIdentifier]]);
    return;
  }
  [[self class] runtimeValuesWithArguments:arguments
                           modelController:document.modelController
                                completion:^(DEMCPToolResult *result) {
                                  DESafeCallBlock(completion, _resultWithDocument(result, sessionIdentifier));
                                }];
}

+ (void)runtimeValuesWithArguments:(NSDictionary<NSString *, id> *)arguments
                   modelController:(DEModelController *)modelController
                        completion:(DEMCPToolCompletion)completion
{
  DEReportMustFixIfNotMainThread();
  DEMCPInstanceTarget *const target = [DEMCPInstanceTarget targetWithArguments:arguments
                                                               modelController:modelController];
  DEPatchContainer *const container = target.container;
  if (!container) {
    DESafeCallBlock(completion,
                    [DEMCPToolResult errorWithMessage:target.errorMessage ?: @"Invalid `container` or `path`."]);
    return;
  }

  NSArray *const onlyIDs = DESafeArray(arguments[@"patches"]);
  NSArray *const unknownIDs = [onlyIDs ?: @[] filter:^BOOL(id shortID) {
    NSString *const string = DESafeString(shortID);
    return !string || !DEMCPPatchForShortID(string, container, modelController);
  }];
  NSArray *const fullLoopReferences = DESafeArray(arguments[@"fullLoops"]) ?: @[];
  NSArray *const unknownPorts = [fullLoopReferences filter:^BOOL(id reference) {
    NSString *const string = DESafeString(reference);
    return !string || !_portForReference(string, container, modelController);
  }];
  NSNumber *const loopIndex = DESafeNumber(arguments[@"loopIndex"]) ?: @0;
  if (unknownIDs.count > 0 || unknownPorts.count > 0 || loopIndex.integerValue < 0) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:
          [NSString stringWithFormat:
                      @"Not in %@ (use the ids and port names read shows for it): %@. `loopIndex` must be 0 or more.",
                      DEMCPContainerKey(container),
                      [[unknownIDs arrayByAddingObjectsFromArray:unknownPorts] componentsJoinedByString:@", "]]]);
    return;
  }
  NSSet<NSNumber *> *const onlyPatches = onlyIDs
    ? [NSSet setWithArray:[onlyIDs map:^id(NSString *shortID) {
               return @(DEMCPPatchForShortID(shortID, container, modelController).identifier);
             }]]
    : nil;
  NSSet<NSNumber *> *const fullLoopPorts =
    [NSSet setWithArray:[fullLoopReferences map:^id(NSString *reference) {
             return @(_portForReference(reference, container, modelController).identifier);
           }]];

  // The Viewer runs the root and every instance in it; a main component runs in its own evaluator.
  const DEIdentifier evaluatorID = target.component && !target.instancePath ? container.identifier : DEViewerEvaluator;
  DEMCPToolAnswer *const answer = [[DEMCPToolAnswer alloc] initWithCompletion:completion];
  [modelController
    requestRuntimeValuesForEvaluatorID:evaluatorID
                          instancePath:target.instancePath
                             loopIndex:loopIndex.unsignedIntegerValue
                         fullLoopPorts:fullLoopPorts
                            completion:^(DERuntimeValues *_Nullable runtimeValues) {
                              [answer answer:_result(runtimeValues, target, onlyPatches, modelController)];
                            }];
  dispatch_after(
    dispatch_time(DISPATCH_TIME_NOW, kDEMCPRuntimeValuesTimeoutSeconds * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
      [answer answer:[DEMCPToolResult
                       errorWithMessage:[NSString stringWithFormat:@"The engine did not answer within %lld seconds.",
                                                                   kDEMCPRuntimeValuesTimeoutSeconds]]];
    });
}

@end

NS_ASSUME_NONNULL_END
