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

#import "DEPatchInstance+JS.h"

#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEEngineTypes.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue+WireDefs.h>
#import <diamond/jscore/jsi_runtime.h>

#import "DEPatchModel+Mutations.h"

using namespace diamond::js;

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchInstance (JS)

static DEPortModel *_portModelFromJSIPort(const JSIPort &jsPort, const DEIdentifier identifier)
{
  NSArray<NSString *> *enumOptions =
    diamond::NSArrayWriter(jsPort.enumOptions(), [](const std::string &str) { return diamond::toNSString(str); });

  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  if (enumOptions.count > 0) {
    portEditorData = [portEditorData withEnumOptions:enumOptions];
  }
  if (jsPort.isVariant()) {
    portEditorData = [portEditorData withIsVariant:YES];
  }

  return [[DEPortModel alloc]
     initWithName:diamond::toNSString(jsPort.name())
       identifier:identifier
              tag:jsPort.tag()
         typeInfo:diamond::DETypeInfoFromWireTypeInfo(jsPort.typeInfo())
     defaultValue:[DEValue valueWithWireValue:jsPort.defaultValue()]
       editorData:portEditorData
     // These last two properties cannot be currently set by the JS interface so we set them to the defaults
     loopBehavior:DEPortLoopBehavior::Default
    virtualPortID:DEIdentifierInvalid];
}

static NSMutableArray *dePortModelsFromJSIPorts(const std::vector<JSIPort> &jsPorts,
                                                NSArray<DEPortModel *> *existingPorts)
{
  const int count = jsPorts.size();
  NSMutableArray *result = [NSMutableArray arrayWithCapacity:count];
  for (int i = 0; i < count; i++) {
    const auto identifier = ((i < existingPorts.count) ? existingPorts[i].identifier : DEIdentifierCreate());
    [result addObject:_portModelFromJSIPort(jsPorts.at(i), identifier)];
  }
  return result;
}

- (instancetype)modelFromJSIPatch:(const std::shared_ptr<diamond::js::JSIPatch> &)patch
{
  // Don't try to update a non JavaScript patch with this method.
  if (!self.isJavaScript) {
    DEReportMustFix(@"Attempting to modify a non JavaScript patch with JavaScript code.");
    return self;
  }
  // The patchModule's inputs don't include the hidden JS file port, so we need to remove the first input from the
  // existing patch so we have a 1:1 correspondence between old ports and newly-created ports.
  NSMutableArray *newInputs =
    dePortModelsFromJSIPorts(patch->inputs(), [self.inputs subarrayWithRange:NSMakeRange(1, self.inputs.count - 1)]);
  // Add the hidden JS file port back into the new ports array.
  [newInputs insertObject:self.inputs[0] atIndex:0];
  NSMutableArray *newOutputs = dePortModelsFromJSIPorts(patch->outputs(), self.outputs);
  return [[self modelWithInputs:newInputs] modelWithOutputs:newOutputs];
}

- (nullable instancetype)modelWithPortsFromScript:(NSString *)script error:(NSString *_Nullable *_Nullable)error
{
  return [self modelWithPortsFromScript:script preferredTypeInfo:nil error:error];
}

- (nullable instancetype)modelWithPortsFromScript:(NSString *)script
                                preferredTypeInfo:(nullable DETypeInfo *)preferredTypeInfo
                                            error:(NSString *_Nullable *_Nullable)error
{
  auto runtime = JSIRuntime(0);
  std::string err;
  std::optional<diamond::engine::TypeInfo> preferredVariant = std::nullopt;
  if (preferredTypeInfo) {
    preferredVariant = diamond::wireTypeInfoFromDETypeInfo(preferredTypeInfo);
  }
  auto patch = runtime.loadPatchFromScript(diamond::fromNSString(script), err, preferredVariant);
  if (patch == nullptr || !err.empty()) {
    if (error) {
      *error = [NSString stringWithFormat:@"Script was unable to be loaded.\n%s", err.c_str()];
    }
    return nil;
  }

  return [self modelFromJSIPatch:patch];
}

- (nullable DETypeInfo *)javaScriptSelectedVariantTypeInfo
{
  if (!self.isJavaScript) {
    return nil;
  }

  for (DEPortModel *port in self.inputs) {
    if (port.editorData.isVariant) {
      return port.typeInfo;
    }
  }

  for (DEPortModel *port in self.outputs) {
    if (port.editorData.isVariant) {
      return port.typeInfo;
    }
  }

  return nil;
}

@end

NS_ASSUME_NONNULL_END
