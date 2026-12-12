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

#import "DEMCPEditComponentOperation.h"

#import <ComponentInfoLib/DEComponentPopoverMutationController.h>
#import <ComponentInfoLib/DEComponentPopoverPortCreator.h>
#import <ComponentInfoLib/DEEditableComponentWrapper.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPValueDecoder.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

/// Hands the mutation controller the one port an `addInputs` / `addOutputs` entry creates.
D_FINAL_CLASS
@interface DEMCPNewPortCreator : NSObject <DEComponentPopoverPortCreator>
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithPort:(DEPortModel *)port NS_DESIGNATED_INITIALIZER;
@end

@implementation DEMCPNewPortCreator {
  DEPortModel *_port;
}

- (instancetype)initWithPort:(DEPortModel *)port
{
  if (self = [super init]) {
    _port = port;
  }
  return self;
}

- (NSString *)displayName
{
  return _port.name ?: @"";
}

- (NSArray<DEPortModel *> *)inputPortsToCreate
{
  return @[ _port ];
}

- (NSArray<DEPortModel *> *)outputPortsToCreate
{
  return @[ _port ];
}

@end

static NSArray<DEPortModel *> *_ports(DEComponentPopoverMutationController *controller, BOOL isInput)
{
  return isInput ? controller.currentComponent.visibleInputs : controller.currentComponent.visibleOutputs;
}

static DEPortModel *_Nullable _portNamed(DEComponentPopoverMutationController *controller, BOOL isInput, NSString *name)
{
  return [_ports(controller, isInput) de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return [port.name isEqualToString:name];
  }];
}

static DEPortModel *_Nullable _portWithIdentifier(DEComponentPopoverMutationController *controller,
                                                  BOOL isInput,
                                                  DEIdentifier identifier)
{
  return [_ports(controller, isInput) de_firstObjectPassingTest:^BOOL(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    return port.identifier == identifier;
  }];
}

static BOOL _changesCategories(NSDictionary<NSString *, id> *operation, BOOL isInput)
{
  NSDictionary<NSString *, id> *const changes = DESafeDictionary(operation[isInput ? @"inputs" : @"outputs"]) ?: @ {};
  NSArray *const additions = DESafeArray(operation[isInput ? @"addInputs" : @"addOutputs"]) ?: @[];
  return [changes.allValues any:^BOOL(id change) {
           return DESafeDictionary(change)[@"category"] != nil;
         }] ||
    [additions any:^BOOL(id addition) {
           return DESafeDictionary(addition)[@"category"] != nil;
         }];
}

/// The patch inside the component that publishes one of its ports, through the hidden connection between the two.
static DEIdentifier _publishingPatch(DEComponent *main, DEIdentifier port, BOOL isInput)
{
  DEPatchGraph *const graph = main.patchGraph;
  if (isInput) {
    DEConnectionModel *const connection = [[graph findConnectionsFromOutputPort:port]
      de_firstObjectPassingTest:^BOOL(DEConnectionModel *candidate, NSUInteger idx, BOOL *stop) {
        return candidate.fromPatch == main.identifier;
      }];
    return connection ? connection.toPatch : DEIdentifierInvalid;
  }
  DEConnectionModel *const connection = [graph findConnectionToInputPort:port];
  return connection && connection.toPatch == main.identifier ? connection.fromPatch : DEIdentifierInvalid;
}

static NSString *_side(BOOL isInput)
{
  return isInput ? @"input" : @"output";
}

struct DEMCPComponentPortSnapshot {
  NSArray<NSString *> *names;
  NSDictionary<NSString *, NSNumber *> *identifiers;
};

static DEMCPComponentPortSnapshot _portSnapshot(DEComponent *component, BOOL isInput)
{
  NSArray<DEPortModel *> *const ports = isInput ? component.inputs : component.outputs;
  NSArray<NSString *> *const keys = DEMCPPortKeys(ports, isInput ? @"In" : @"Out");
  NSMutableArray<NSString *> *const names = [NSMutableArray array];
  NSMutableDictionary<NSString *, NSNumber *> *const identifiers = [NSMutableDictionary dictionary];
  [ports enumerateObjectsUsingBlock:^(DEPortModel *port, NSUInteger index, BOOL *stop) {
    if (!port.editorData.hidden) {
      [names addObject:keys[index]];
      identifiers[keys[index]] = @(port.identifier);
    }
  }];
  return {[names copy], [identifiers copy]};
}

static NSString *_portNames(const DEMCPComponentPortSnapshot &ports)
{
  return ports.names.count > 0 ? [ports.names componentsJoinedByString:@", "] : @"none";
}

@implementation DEMCPEditComponentOperation

- (NSString *)name
{
  return @"editComponent";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSString *const reference = DESafeString(operation[@"component"]);
  if (reference.length == 0) {
    return @"editComponent needs `component`: a document component's prototype, as list_components shows it, or $name.";
  }
  DEMCPEditResult<DEPatchContainer *> *const mainResult = [run containerNamed:reference];
  DEComponent *const main = DESafeCastToClass(mainResult.value, DEComponent);
  if (!main) {
    return mainResult.errorMessage ?: [NSString stringWithFormat:@"%@ is not a document component.", reference];
  }
  DEModelController *const modelController = run.modelController;
  DEComponentPopoverMutationController *const controller =
    [[DEComponentPopoverMutationController alloc] initWithComponent:main editor:modelController.editor];
  const DEMCPComponentPortSnapshot inputPorts = _portSnapshot(main, YES);
  const DEMCPComponentPortSnapshot outputPorts = _portSnapshot(main, NO);
  DEMCPValueDecoder *const decoder = [[DEMCPValueDecoder alloc] initWithContainer:main
                                                                  modelController:modelController
                                                                    resourceNames:run.resourceValuesByName];
  if (operation[@"name"]) {
    NSString *const name = DESafeString(operation[@"name"]);
    if (name.length == 0) {
      return @"editComponent's `name` is a non-empty string.";
    }
    [controller mutateByUpdatingName:name];
  }
  if (operation[@"about"]) {
    NSString *const about = DESafeString(operation[@"about"]);
    if (!about) {
      return @"editComponent's `about` is a string.";
    }
    [controller mutateByUpdatingDocumentation:about];
  }
  if (operation[@"documentation"]) {
    NSString *const documentation = DESafeString(operation[@"documentation"]);
    if (!documentation) {
      return @"editComponent's `documentation` is a string.";
    }
    [controller mutateByUpdatingLongFormDocumentation:documentation];
  }
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    const DEMCPComponentPortSnapshot &ports = isInput ? inputPorts : outputPorts;
    if (NSString *const problem = [self _changePortsOf:controller
                                               isInput:isInput
                                                 ports:ports
                                             operation:operation
                                               decoder:decoder]) {
      return problem;
    }
    if (NSString *const problem = [self _deletePortsOf:controller isInput:isInput ports:ports operation:operation]) {
      return problem;
    }
    if (NSString *const problem = [self _addPortsTo:controller isInput:isInput operation:operation decoder:decoder]) {
      return problem;
    }
    // A layer component's popover groups its ports by category, in the order each category first appears, and reorders the
    // ports to match as soon as one changes.
    DEEditableComponentWrapper *const current = controller.currentComponent;
    if (current.isLayer && !current.isVirtualLayer && _changesCategories(operation, isInput)) {
      NSOrderedSet<NSString *> *const categories =
        [NSOrderedSet orderedSetWithArray:[_ports(controller, isInput) map:^id _Nullable(DEPortModel *port) {
                        return port.editorData.category;
                      }]];
      [controller mutatePortsByOrderingPortsByCategories:categories.array isInput:isInput];
    }
  }
  if (NSString *const failure =
        [run insertLayingOutNewPatches:[controller.currentComponent insertionModelFromCurrentComponent] since:main]) {
    return failure;
  }
  return [self _nameAddedPortsOfComponent:main.prototype operation:operation run:run];
}

/// `as` on an addInputs / addOutputs entry names the patch inside the component that publishes the new port (a
/// `builtin.group.input` or `builtin.group.output`), so later operations in the call can connect to it.
- (nullable NSString *)_nameAddedPortsOfComponent:(NSString *)prototype
                                        operation:(NSDictionary<NSString *, id> *)operation
                                              run:(DEMCPEditRun *)run
{
  DEComponent *const main = DESafeCastToClass([run containerNamed:prototype].value, DEComponent);
  if (!main) {
    return nil;
  }
  for (NSNumber *side in @[ @YES, @NO ]) {
    const BOOL isInput = side.boolValue;
    for (id entry in DESafeArray(operation[isInput ? @"addInputs" : @"addOutputs"]) ?: @[]) {
      NSDictionary<NSString *, id> *const addition = DESafeDictionary(entry);
      NSString *const asName = DESafeString(addition[@"as"]);
      if (!asName) {
        continue;
      }
      NSString *const portName = DESafeString(addition[@"name"]) ?: @"";
      DEPortModel *const port =
        [(isInput ? main.inputs
                  : main.outputs) de_firstObjectPassingTest:^BOOL(DEPortModel *candidate, NSUInteger idx, BOOL *stop) {
          return [candidate.name isEqualToString:portName];
        }];
      const DEIdentifier patch = port ? _publishingPatch(main, port.identifier, isInput) : DEIdentifierInvalid;
      if (patch == DEIdentifierInvalid) {
        return [NSString
          stringWithFormat:@"Origami added the %@ %@ without a patch that publishes it, so `as` has nothing to name.",
                           _side(isInput),
                           portName];
      }
      [run setPatch:patch inContainer:main forName:asName];
    }
  }
  return nil;
}

#pragma mark - Ports

- (nullable NSString *)_changePortsOf:(DEComponentPopoverMutationController *)controller
                              isInput:(BOOL)isInput
                                ports:(const DEMCPComponentPortSnapshot &)ports
                            operation:(NSDictionary<NSString *, id> *)operation
                              decoder:(DEMCPValueDecoder *)decoder
{
  NSString *const key = isInput ? @"inputs" : @"outputs";
  if (!operation[key]) {
    return nil;
  }
  NSDictionary<NSString *, id> *const changes = DESafeDictionary(operation[key]);
  if (!changes) {
    return [NSString
      stringWithFormat:@"editComponent's `%@` is { \"<port name>\": { name, type, default, documentation } }.", key];
  }
  for (NSString *portName in [changes.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
    NSNumber *const identifier = ports.identifiers[portName];
    DEPortModel *const port =
      identifier ? _portWithIdentifier(controller, isInput, identifier.unsignedLongLongValue) : nil;
    if (!port) {
      return [NSString stringWithFormat:@"The component has no %@ named %@ (%@s: %@).",
                                        _side(isInput),
                                        portName,
                                        _side(isInput),
                                        _portNames(ports)];
    }
    NSDictionary<NSString *, id> *const change = DESafeDictionary(changes[portName]);
    if (!change) {
      return [NSString stringWithFormat:@"`%@`.%@ is { name, type, default, documentation }.", key, portName];
    }
    if (NSString *const problem = [self _applyChange:change
                                              toPort:port.identifier
                                             isInput:isInput
                                          controller:controller
                                             decoder:decoder]) {
      return [NSString stringWithFormat:@"%@ %@: %@", _side(isInput), portName, problem];
    }
  }
  return nil;
}

- (nullable NSString *)_deletePortsOf:(DEComponentPopoverMutationController *)controller
                              isInput:(BOOL)isInput
                                ports:(const DEMCPComponentPortSnapshot &)ports
                            operation:(NSDictionary<NSString *, id> *)operation
{
  NSString *const key = isInput ? @"deleteInputs" : @"deleteOutputs";
  if (!operation[key]) {
    return nil;
  }
  NSArray *const names = DESafeArray(operation[key]);
  if (!names) {
    return [NSString stringWithFormat:@"editComponent's `%@` is a list of port names.", key];
  }
  for (id name in names) {
    NSNumber *const identifier = ports.identifiers[DESafeString(name) ?: @""];
    DEPortModel *const port =
      identifier ? _portWithIdentifier(controller, isInput, identifier.unsignedLongLongValue) : nil;
    if (!port) {
      return [NSString stringWithFormat:@"The component has no %@ named %@ (%@s: %@).",
                                        _side(isInput),
                                        name,
                                        _side(isInput),
                                        _portNames(ports)];
    }
    [controller mutateByDeletingPort:port];
  }
  return nil;
}

- (nullable NSString *)_addPortsTo:(DEComponentPopoverMutationController *)controller
                           isInput:(BOOL)isInput
                         operation:(NSDictionary<NSString *, id> *)operation
                           decoder:(DEMCPValueDecoder *)decoder
{
  NSString *const key = isInput ? @"addInputs" : @"addOutputs";
  if (!operation[key]) {
    return nil;
  }
  NSArray *const additions = DESafeArray(operation[key]);
  if (!additions) {
    return [NSString stringWithFormat:@"editComponent's `%@` is [{ name, type, default, documentation }].", key];
  }
  for (NSUInteger index = 0; index < additions.count; index++) {
    NSDictionary<NSString *, id> *const addition = DESafeDictionary(additions[index]);
    NSString *const name = DESafeString(addition[@"name"]);
    if (name.length == 0) {
      return [NSString stringWithFormat:@"%@[%lu] needs a `name`.", key, static_cast<unsigned long>(index)];
    }
    if (_portNamed(controller, isInput, name)) {
      return [NSString stringWithFormat:@"%@[%lu]: the component already has an %@ named %@.",
                                        key,
                                        static_cast<unsigned long>(index),
                                        _side(isInput),
                                        name];
    }
    // As the popover's Add Port: a Number port, whose type then changes.
    DETypeInfo *const number = [DETypeInfo typeInfoWithType:DEValueType::FLOAT subtype:{DEValueSubtypeFloat::Generic}];
    DEPortModel *const port = [[DEPortModel alloc] initWithName:name
                                                     identifier:DEIdentifierCreate()
                                                            tag:0
                                                       typeInfo:number
                                                   defaultValue:[DEValue defaultValueWithType:number.type
                                                                                         hint:number.subtype]
                                                     editorData:[DEPortEditorData defaultEditorData]
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid];
    const NSUInteger countBefore = _ports(controller, isInput).count;
    [controller mutateByAddingPortsFromCreator:[[DEMCPNewPortCreator alloc] initWithPort:port]
                                       isInput:isInput
                                      category:nil
                           orderWithCategories:nil];
    DEPortModel *const added = _ports(controller, isInput).lastObject;
    if (_ports(controller, isInput).count == countBefore || !added) {
      return [NSString stringWithFormat:@"%@[%lu]: Origami could not add the %@.",
                                        key,
                                        static_cast<unsigned long>(index),
                                        _side(isInput)];
    }
    NSMutableDictionary<NSString *, id> *const change = [addition mutableCopy];
    [change removeObjectsForKeys:@[ @"name", @"as" ]];
    if (NSString *const problem = [self _applyChange:change
                                              toPort:added.identifier
                                             isInput:isInput
                                          controller:controller
                                             decoder:decoder]) {
      return [NSString stringWithFormat:@"%@[%lu]: %@", key, static_cast<unsigned long>(index), problem];
    }
  }
  return nil;
}

/// As the popover's enum editor: when the list gets shorter than the default's index, the default becomes the last option.
- (nullable NSString *)_setOptions:(id)json
                            ofPort:(DEIdentifier)identifier
                           isInput:(BOOL)isInput
                        controller:(DEComponentPopoverMutationController *)controller
{
  DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
  if (!port) {
    return @"the port is gone.";
  }
  if (!port.isEnum) {
    return
      [NSString stringWithFormat:@R"(`options` are for Enum ports, and this one is %@: set "type": "Enum" as well.)",
                                 DEMCPTypeName(port.typeInfo) ?: @"another type"];
  }
  NSArray *const values = DESafeArray(json);
  NSArray<NSString *> *const options = [values map:^id _Nullable(id option) {
    NSString *const label = DESafeString(option);
    return label.length > 0 ? label : nil;
  }];
  if (values.count == 0 || options.count != values.count || [NSSet setWithArray:options].count != options.count) {
    return @"`options` is a list of different, non-empty menu labels.";
  }
  const NSInteger currentDefault = port.defaultValue.integerValue;
  [controller mutatePort:port byUpdatingEnumOptions:options];
  if (currentDefault >= static_cast<NSInteger>(options.count)) {
    if (DEPortModel *const updated = _portWithIdentifier(controller, isInput, identifier)) {
      [controller mutatePort:updated
        bySettingDefaultValue:[DEValue valueWithInteger:static_cast<NSInteger>(options.count) - 1]];
    }
  }
  return nil;
}

/// Type first, so options and the default are read for the new type; options before the default, which can be one of them.
- (nullable NSString *)_applyChange:(NSDictionary<NSString *, id> *)change
                             toPort:(DEIdentifier)identifier
                            isInput:(BOOL)isInput
                         controller:(DEComponentPopoverMutationController *)controller
                            decoder:(DEMCPValueDecoder *)decoder
{
  if (change[@"type"]) {
    NSString *const typeName = DESafeString(change[@"type"]) ?: @"";
    DETypeInfo *const typeInfo = DEAllValueTypesByName()[typeName];
    if (!typeInfo) {
      return [NSString
        stringWithFormat:@"unknown type %@: use a type name read shows, such as Number, Boolean, Text, Color, Position "
                          "or Size (describe with \"types\": true lists them).",
                         typeName];
    }
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    if (port && ![DEMCPTypeName(port.typeInfo) isEqualToString:typeName]) {
      [controller mutatePort:port byUpdatingType:typeInfo];
    }
  }
  if (id const options = change[@"options"]) {
    if (NSString *const problem = [self _setOptions:options ofPort:identifier isInput:isInput controller:controller]) {
      return problem;
    }
  }
  if (change[@"category"]) {
    if (controller.currentComponent.isVirtualLayer) {
      return @"a Virtual Sublayer's ports have no category.";
    }
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    NSString *const category = change[@"category"] == [NSNull null] ? @"" : DESafeString(change[@"category"]);
    if (!port || !category) {
      return @"`category` is a string (null or \"\" for none).";
    }
    [controller mutatePorts:@[ port ] byUpdatingCategory:category notify:YES];
  }
  if (change[@"loopBehavior"]) {
    if (!isInput || controller.currentComponent.isVirtualLayer) {
      return @"only a component's inputs have a loopBehavior (not outputs, and not a Virtual Sublayer's).";
    }
    NSString *const label = DESafeString(change[@"loopBehavior"]) ?: @"";
    NSDictionary<NSString *, NSNumber *> *const behaviors = @{
      DEMCPLoopBehaviorLabel(DEPortLoopBehavior::InputPassthrough) :
        @(static_cast<NSUInteger>(DEPortLoopBehavior::InputPassthrough)),
      DEMCPLoopBehaviorLabel(DEPortLoopBehavior::InputLoop) : @(static_cast<NSUInteger>(DEPortLoopBehavior::InputLoop)),
    };
    NSNumber *const behavior = behaviors[label];
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    if (!behavior || !port) {
      return [NSString stringWithFormat:@R"(`loopBehavior` is "%@" or "%@", not %@.)",
                                        DEMCPLoopBehaviorLabel(DEPortLoopBehavior::InputPassthrough),
                                        DEMCPLoopBehaviorLabel(DEPortLoopBehavior::InputLoop),
                                        change[@"loopBehavior"]];
    }
    [controller mutatePort:port bySettingLoopBehavior:static_cast<DEPortLoopBehavior>(behavior.unsignedIntegerValue)];
  }
  if (id const json = change[@"default"]) {
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    if (!port) {
      return @"the port is gone.";
    }
    DEMCPEditResult<DEValue *> *const value = [decoder valueForJSON:json port:port currentValue:port.defaultValue];
    if (!value.value) {
      return value.errorMessage;
    }
    [controller mutatePort:port bySettingDefaultValue:[port.typeInfo valueAfterConstrainingToMinMax:value.value]];
  }
  if (change[@"documentation"]) {
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    NSString *const documentation = DESafeString(change[@"documentation"]);
    if (!port || !documentation) {
      return @"`documentation` is a string.";
    }
    [controller mutatePort:port byUpdatingDocumentation:documentation];
  }
  if (change[@"name"]) {
    DEPortModel *const port = _portWithIdentifier(controller, isInput, identifier);
    NSString *const name = DESafeString(change[@"name"]);
    if (!port || name.length == 0) {
      return @"`name` is a non-empty string.";
    }
    if (![port.name isEqualToString:name] && _portNamed(controller, isInput, name)) {
      return [NSString stringWithFormat:@"the component already has an %@ named %@.", _side(isInput), name];
    }
    [controller mutatePort:port byUpdatingName:name];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
