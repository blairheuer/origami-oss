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

#import "DEPatchSuggestionsBuilder.h"
#import "DEPatchSuggestionsBuilder+Private.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPortEditorData.h>
#import <Model/DETypeInfo.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DSearch.h>

@interface DEPatchSuggestionsBuilder (PrivateFunctionDocumentation)

/**
 * Loads suggested patches that are commonly paired with the currently selected patch
 *
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected
 *
 * @return an array of `DEPatchLibraryMain` that match the search criteria for suggested patches. If no patches are suggested for the given criteria, this will return an empty array
 */
- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                        usingLibrary:(DEPatchLibrary *)library;

/**
 * Loads suggested patches that are commonly paired with the currently selected patch. But specifically which patches are typically connected to the selected input port
 *
 * @param selectedPort The currently selected input port
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 *
 * @return an array of `DEPatchLibraryMain` that match the search criteria for suggested patches. If no patches are suggested for the given criteria, this will return an empty array
 */
- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedInputPort:(DEPortModel *)selectedPort
                                                         onSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                            usingLibrary:(DEPatchLibrary *)library;

/**
 * Loads suggested patches that are commonly paired with the currently selected patch. But specifically which patches are typically connected to the selected output port
 *
 * @param selectedPort The currently selected output port
 * @param selectedPatchInstance The currently selected patch by which the query will depend on, if one is selected. This cannot be nil
 *
 * @return an array of `DEPatchLibraryMain` that match the search criteria for suggested patches. If no patches are suggested for the given criteria, this will return an empty array
 */
- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedOutputPort:(DEPortModel *)selectedPort
                                                          onSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                             usingLibrary:(DEPatchLibrary *)library;

/**
 * Returns an array of unique patch models that are commonly connected to the currently selected patch
 *
 * The varint types and subtypes of the patches returned from this function will depend on the suggestions database.
 * If the suggested data doesn't have a variant type, default patches are returned instead
 *
 * @param patchConnections An array of `DEAnalyzedPatchSuggestionConnection`. A single patch connection object represents a row returned from the SQL query. Each row contains information such as which patch is connected which patch, how often, between which ports, etc.
 * @param isInput Boolean value for whether the selected patch is an input patch or output patch (i.e., will the suggested patches be connected to it, or will the selected patch be connected to them)
 *
 * @return an array of unique patches that are typically connected the currently selected input or output port. Returns an empty array if no suggested patches could be found
 */
- (NSArray<DEPatchLibraryMain *> *)_getPatchSuggestionsFromConnections:
                                     (NSArray<DEAnalyzedPatchSuggestionConnection *> *)patchConnections
                                                               isInput:(BOOL)isInput
                                                          usingLibrary:(DEPatchLibrary *)library;

/**
 * Returns patches that have been filtered even further using a search filter string
 *
 * The resulting patches have been filtered to contain the search filter term either partially or completely
 *
 * @param suggestedPatches The array of suggested patches returned from the SQL query
 * @param searchFilterTerm The search text provided from the search bar in the Patch Picker popover view
 *
 * @return an array of suggested patches that have been fitlered against a search filter string
 */
- (NSArray<DEPatchLibraryMain *> *)_filterSuggestedPatches:(NSArray<DEPatchLibraryMain *> *)suggestedPatches
                                          withSearchFilter:(NSString *)searchFilterTerm;

@end

@implementation DEPatchSuggestionsBuilder {
  DEPatchSuggestionsDataProvider *_dataProvider;
}

- (instancetype)initWithDataProvider:(DEPatchSuggestionsDataProvider *)dataProvider
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _dataProvider = dataProvider;
  if (!_dataProvider) {
    return nil;
  }

  return self;
}

- (NSArray<DEPatchSuggestionModel *> *)suggestionsFromSelectedPatch:(DEPatchInstance *)selectedPatch
                                                  selectedInputPort:(DEPortModel *)selectedInputPort
                                                 selectedOutputPort:(DEPortModel *)selectedOutputPort
                                                   withSearchFilter:(NSString *)searchFilter
                                                       usingLibrary:(DEPatchLibrary *)library
{
  NSArray<DEPatchLibraryMain *> *suggestedPatches;

  // Non-builtin patches (such as those downloaded from component store)
  // need to be handled differently.
  // This is because the database only contains conenctions between builtin patches
  BOOL patchIsBuiltin = [library isBuiltin:selectedPatch];
  BOOL patchIsBuiltinComponent = [selectedPatch.prototype hasPrefix:DEPatchPrototypeBuiltinCompPrefix];

  // This order is important. A selected port must have a corresponding patch.
  // However, a patch can be selected but not any of its ports
  if (selectedPatch && !patchIsBuiltin && !patchIsBuiltinComponent) {
    if (!selectedInputPort && !selectedOutputPort) {
      return @[];
    }

    BOOL isInput = (selectedInputPort != nil);
    DEPortModel *selectedPort = isInput ? selectedInputPort : selectedOutputPort;

    auto *patchConnections = [_dataProvider patchConnectionsForNonBuiltinPatchWithSelectedPort:selectedPort
                                                                                       isInput:isInput];

    suggestedPatches = [self _getPatchSuggestionsFromConnections:patchConnections isInput:isInput usingLibrary:library];
  } else if (selectedInputPort && selectedPatch) {
    suggestedPatches = [self _loadSuggestionsFromSelectedInputPort:selectedInputPort
                                                   onSelectedPatch:selectedPatch
                                                      usingLibrary:library];
  } else if (selectedOutputPort && selectedPatch) {
    suggestedPatches = [self _loadSuggestionsFromSelectedOutputPort:selectedOutputPort
                                                    onSelectedPatch:selectedPatch
                                                       usingLibrary:library];
  } else if (selectedPatch) {
    suggestedPatches = [self _loadSuggestionsFromSelectedPatch:selectedPatch usingLibrary:library];
  }

  if (suggestedPatches.count == 0) {
    // We don't want to show ISAT patches if there were no suggestions for a selected port
    if (selectedInputPort || selectedOutputPort) {
      return @[];
    }
    // Display ISAT patches as default instead
    suggestedPatches = [self _defaultSuggestionMainsUsingLibrary:library];
  }
  // Filter
  suggestedPatches = searchFilter.length == 0
    ? suggestedPatches
    : [self _filterSuggestedPatches:suggestedPatches withSearchFilter:searchFilter];
  // Map to models
  return [suggestedPatches map:^DEPatchSuggestionModel *_Nullable(DEPatchLibraryMain *_Nonnull obj) {
    return [[DEPatchSuggestionModel alloc]
      initWithIdentifier:DEIdentifierCreate()
          suggestedPatch:obj
         suggestionTitle:obj.libraryInfo.name
      suggestionSubtitle:NSStringFromDEValueType(obj.libraryInfo.variantType, obj.libraryInfo.variantSubType)
                 context:nil];
  }];
}

- (NSArray<DEPatchSuggestionModel *> *)
  suggestionsBetweenConnectedPatches:(DPair<DEPatchInstance *, DEPatchInstance *> *)connectedPatches
                   andConnectedPorts:(DPair<DEPortModel *, DEPortModel *> *)connectedPorts
                    withSearchFilter:(NSString *)searchFilter
                        usingLibrary:(DEPatchLibrary *)library
{
  auto *suggestedPatchPrototypes = [_dataProvider prototypesForPatchesInBetweenConnectedPatches:connectedPatches
                                                                              andConnectedPorts:connectedPorts];

  if (suggestedPatchPrototypes.count == 0) {
    return @[];
  }

  NSMutableArray<DEPatchLibraryMain *> *suggestedPatches = [NSMutableArray new];

  DEPatchInstance *outputPatch = connectedPatches.first;
  DEPatchInstance *inputPatch = connectedPatches.second;
  BOOL patchesHaveSameVariant = (outputPatch.typeVariant == inputPatch.typeVariant &&
                                 DEValueSubtypesAreEqual(outputPatch.subtypeVariant, inputPatch.subtypeVariant));

  for (NSString *prototype in suggestedPatchPrototypes) {
    if ([prototype isEqualToString:outputPatch.prototype] || [prototype isEqualToString:inputPatch.prototype]) {
      continue;
    }

    std::optional<DEValueType> typeVariant = std::nullopt;
    std::optional<DEValueSubtype> subtypeVariant = std::nullopt;
    if (patchesHaveSameVariant) {
      typeVariant = outputPatch.typeVariant;
      subtypeVariant = outputPatch.subtypeVariant;
    }

    DEPatchLibraryMain *main = [self _getPatchMainFromPrototype:prototype
                                                    typeVariant:typeVariant
                                                 subtypeVariant:subtypeVariant
                                                   usingLibrary:library];
    if (!main) {
      continue;
    }
    if (![suggestedPatches containsObject:main]) {
      [suggestedPatches addObject:main];
    }
  }
  // Filter
  NSArray<DEPatchLibraryMain *> *filteredPatches = searchFilter.length == 0
    ? [suggestedPatches copy]
    : [self _filterSuggestedPatches:suggestedPatches withSearchFilter:searchFilter];
  // Map to models
  return [filteredPatches map:^DEPatchSuggestionModel *_Nullable(DEPatchLibraryMain *_Nonnull obj) {
    return [[DEPatchSuggestionModel alloc]
      initWithIdentifier:DEIdentifierCreate()
          suggestedPatch:obj
         suggestionTitle:obj.libraryInfo.name
      suggestionSubtitle:NSStringFromDEValueType(obj.libraryInfo.variantType, obj.libraryInfo.variantSubType)
                 context:nil];
  }];
}

- (nullable DEPatchLibraryMain *)_getPatchMainFromPrototype:(NSString *)prototype
                                                typeVariant:(std::optional<DEValueType>)typeVariant
                                             subtypeVariant:(std::optional<DEValueSubtype>)subtypeVariant
                                               usingLibrary:(DEPatchLibrary *)library
{
  DEValueType type = typeVariant.has_value() ? typeVariant.value() : DEValueType {};
  DEValueSubtype subtype = subtypeVariant.has_value() ? subtypeVariant.value() : DEValueSubtype {};

  DEPatchLibraryMain *main = [library variantPatchForPrototype:prototype withPortType:type preferPortSubtype:subtype];

  if (!main) {
    // If the patch doesn't accept variant type/subtypes, it will return nil
    // In which case, fallback to getting the default
    main = [library defaultMainForPrototype:prototype];
  }
  return main;
}

- (NSNumber *)suggestedOutputPortTagOnOutputPatch:(DEPatchLibraryMain *)outputPatch
                            toConnectToInputPatch:(DEPatchInstance *)inputPatch
                                selectedInputPort:(DEPortModel *)selectedInputPort
                                       suggestion:(DEPatchSuggestionModel *)suggestion
{
  auto *patchConnections = [_dataProvider patchConnectionsForBestConnectionsBetweenPatchInstance:inputPatch
                                                                              suggestedPatchMain:outputPatch
                                                                                    selectedPort:selectedInputPort
                                                                                         isInput:YES];
  if (patchConnections.count == 0) {
    return nil;
  }

  // Guaranteed to be ordered by count desc. So the first object has the highest number of uses / percentage of use
  auto *highestSuggestedConnection = [patchConnections firstObject];
  return @(highestSuggestedConnection.outputPortTag);
}

- (NSNumber *)suggestInputPortTagOnInputPatch:(DEPatchLibraryMain *)inputPatch
                       toConnectToOutputPatch:(DEPatchInstance *)outputPatch
                           selectedOutputPort:(DEPortModel *)selectedOutputPort
                                   suggestion:(DEPatchSuggestionModel *)suggestion
{
  auto *patchConnections = [_dataProvider patchConnectionsForBestConnectionsBetweenPatchInstance:outputPatch
                                                                              suggestedPatchMain:inputPatch
                                                                                    selectedPort:selectedOutputPort
                                                                                         isInput:NO];
  if (patchConnections.count == 0) {
    return nil;
  }

  // Guaranteed to be ordered by count desc. So the first object has the highest number of uses / percentage of use
  auto *highestSuggestedConnection = [patchConnections firstObject];
  return @(highestSuggestedConnection.inputPortTag);
}

- (DPair<NSNumber *, NSNumber *> *)suggestPortTagsForOutputPatch:(DEPatchInstance *)outputPatch
                                           connectedToInputPatch:(DEPatchLibraryMain *)inputPatch
                                                      suggestion:(DEPatchSuggestionModel *)suggestion
{
  auto *patchConnections = [_dataProvider patchConnectionsForBestConnectionsBetweenPatchInstance:outputPatch
                                                                              suggestedPatchMain:inputPatch
                                                                                    selectedPort:nil
                                                                                         isInput:NO];
  if (patchConnections.count == 0) {
    return nil;
  }

  // Guaranteed to be ordered by count desc. So the first object has the highest number of uses / percentage of use
  auto *highestSuggestedConnection = [patchConnections firstObject];
  return [DPair newWithFirst:@(highestSuggestedConnection.outputPortTag)
                      second:@(highestSuggestedConnection.inputPortTag)];
}

- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                        usingLibrary:(DEPatchLibrary *)library
{
  auto *patchConnections = [_dataProvider patchConnectionsFromSelectedPatch:selectedPatchInstance
                                                               selectedPort:nil
                                                                    isInput:NO];

  return [self _getPatchSuggestionsFromConnections:patchConnections isInput:NO usingLibrary:library];
}

- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedInputPort:(DEPortModel *)selectedPort
                                                         onSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                            usingLibrary:(DEPatchLibrary *)library
{
  auto *patchConnections = [_dataProvider patchConnectionsFromSelectedPatch:selectedPatchInstance
                                                               selectedPort:selectedPort
                                                                    isInput:YES];

  return [self _getPatchSuggestionsFromConnections:patchConnections
                                           isInput:YES
                                      usingLibrary:library
                              selectedPortTypeInfo:selectedPort.typeInfo];
}

- (NSArray<DEPatchLibraryMain *> *)_loadSuggestionsFromSelectedOutputPort:(DEPortModel *)selectedPort
                                                          onSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                                                             usingLibrary:(DEPatchLibrary *)library
{
  auto *patchConnections = [_dataProvider patchConnectionsFromSelectedPatch:selectedPatchInstance
                                                               selectedPort:selectedPort
                                                                    isInput:NO];

  return [self _getPatchSuggestionsFromConnections:patchConnections
                                           isInput:NO
                                      usingLibrary:library
                              selectedPortTypeInfo:selectedPort.typeInfo];
}

- (NSArray<DEPatchLibraryMain *> *)_defaultSuggestionMainsUsingLibrary:(DEPatchLibrary *)library
{
  NSArray<NSString *> *patchPrototypes = [self _defaultPatchPrototypes];
  return [patchPrototypes map:^DEPatchLibraryMain *(NSString *prototype) {
    return [library variantPatchForPrototype:prototype withPortType:DEValueType {}];
  }];
}

- (NSArray<DEPatchSuggestionModel *> *)loadDefaultPatchSuggestionsUsingLibrary:(DEPatchLibrary *)library
{
  return [[self _defaultSuggestionMainsUsingLibrary:library]
    map:^DEPatchSuggestionModel *_Nullable(DEPatchLibraryMain *_Nonnull main) {
      return [[DEPatchSuggestionModel alloc]
        initWithIdentifier:DEIdentifierCreate()
            suggestedPatch:main
           suggestionTitle:main.libraryInfo.name
        suggestionSubtitle:NSStringFromDEValueType(main.libraryInfo.variantType, main.libraryInfo.variantSubType)
                   context:nil];
    }];
}

- (NSSet<NSString *> *)_typeCriticalPatches
{
  static dispatch_once_t onceToken;
  static NSSet *typeCriticalPatches = nil;
  dispatch_once(&onceToken, ^{
    typeCriticalPatches = [[NSSet alloc] initWithObjects:DEPatchPrototypeValueAtPath, nil];
  });
  return typeCriticalPatches;
}

- (NSArray<NSString *> *)_defaultPatchPrototypes
{
  static NSArray<NSString *> *patchPrototypes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    patchPrototypes = @[
      DEPatchPrototypeInteraction,
      DEPatchPrototypeSwitch,
      DEPatchPrototypeSpringAnimation,
      DEPatchPrototypeTransition
    ];
  });
  return patchPrototypes;
}

- (NSArray<DEPatchLibraryMain *> *)_getPatchSuggestionsFromConnections:
                                     (NSArray<DEAnalyzedPatchSuggestionConnection *> *)patchConnections
                                                               isInput:(BOOL)isInput
                                                          usingLibrary:(DEPatchLibrary *)library
{
  return [self _getPatchSuggestionsFromConnections:patchConnections
                                           isInput:isInput
                                      usingLibrary:library
                              selectedPortTypeInfo:nil];
}

- (NSArray<DEPatchLibraryMain *> *)_getPatchSuggestionsFromConnections:
                                     (NSArray<DEAnalyzedPatchSuggestionConnection *> *)patchConnections
                                                               isInput:(BOOL)isInput
                                                          usingLibrary:(DEPatchLibrary *)library
                                                  selectedPortTypeInfo:(DETypeInfo *)selectedPortTypeInfo
{
  if (patchConnections.count == 0) {
    return @[];
  }
  NSMutableArray<DEPatchLibraryMain *> *suggestedPatchLibraries = [NSMutableArray new];

  for (DEAnalyzedPatchSuggestionConnection *connection in patchConnections) {
    // If the selected patch is an "input" patch, this means we want to know which patches typically connect TO it
    // Otherwise, we want patches that the selected patch connects to
    NSString *prototype = isInput ? connection.fromPatchPrototype : connection.toPatchPrototype;

    NSInteger typeRawValue = isInput ? connection.fromPatchType : connection.toPatchType;
    DEValueType type = (DEValueType)typeRawValue;

    NSInteger subtypeRawValue = isInput ? connection.fromPatchSubtype : connection.toPatchSubtype;
    DEValueSubtype subtype = DEValueSubtype {.raw = static_cast<diamond::engine::Subtype>(subtypeRawValue)};

    // For type-critical patches, prioritize the selected port's type information
    // over the database's historical connection data when available and more specific.
    // This ensures JSON output ports create JSON-typed patches, not Text-typed ones.
    if (selectedPortTypeInfo && [[self _typeCriticalPatches] containsObject:prototype]) {
      // Use the current port's type information instead of database historical data
      type = selectedPortTypeInfo.type;
      subtype = selectedPortTypeInfo.subtype;
    }

    DEPatchLibraryMain *main = [self _getPatchMainFromPrototype:prototype
                                                    typeVariant:type
                                                 subtypeVariant:subtype
                                                   usingLibrary:library];
    if (!main) {
      continue;
    }
    if (![suggestedPatchLibraries containsObject:main]) {
      [suggestedPatchLibraries addObject:main];
    }
  }
  return [suggestedPatchLibraries copy];
}

- (NSArray<DEPatchLibraryMain *> *)_filterSuggestedPatches:(NSArray<DEPatchLibraryMain *> *)suggestedPatches
                                          withSearchFilter:(NSString *)searchFilterTerm
{
  if (suggestedPatches.count == 0) {
    // This cannot happen, as we've already checked previously and returned the ISAT patches if empty
    // This is only for linter warnings
    DEReportMustFix(@"The suggested patches array was empty");
    return @[];
  }
  return [suggestedPatches filter:^BOOL(DEPatchLibraryMain *_Nonnull main) {
    return [NSString components:@[ main.libraryInfo.name, main.libraryInfo.prototype ]
                matchSearchTerm:searchFilterTerm];
  }];
}

@end
