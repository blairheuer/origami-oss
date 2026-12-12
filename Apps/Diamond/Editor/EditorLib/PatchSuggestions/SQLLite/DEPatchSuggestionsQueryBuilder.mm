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

#import "DEPatchSuggestionsQueryBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DETypeInfo.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

#pragma mark Utility

static NSString *replaceFormattingKeysInSQLQuery(NSString *sqlQuery,
                                                 NSString *tableName,
                                                 NSDictionary<NSString *, id> *queryStringConversions)
{
  NSMutableDictionary<NSString *, id> *mutableQueryStringConversions = [queryStringConversions mutableCopy];

  mutableQueryStringConversions[@"tableName"] = tableName;

  __block NSString *formattedSQLQuery = sqlQuery;
  [mutableQueryStringConversions
    enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull value, BOOL *_Nonnull stop) {
      NSString *stringValue = nil;
      if (NSArray *asArrayValue = DESafeArray(value)) {
        stringValue = [[asArrayValue map:^NSString *(NSNumber *item) {
          return item.stringValue;
        }] componentsJoinedByString:@", "];
      } else if (NSString *asStringValue = DESafeCastToClass(value, NSString)) {
        stringValue = asStringValue;
      } else if (NSNumber *asNumberValue = DESafeNumber(value); asNumberValue != nil) {
        stringValue = asNumberValue.stringValue;
      }

      if (stringValue != nil) {
        NSString *formattedKey = [NSString stringWithFormat:@"**%@**", key];
        formattedSQLQuery = [formattedSQLQuery stringByReplacingOccurrencesOfString:formattedKey
                                                                         withString:stringValue];
      } else {
        DECReportMustFix(@"Invalid value for suggestions query string.");
      }
    }];

  return formattedSQLQuery;
}

static NSString *formatSQLQuery(NSString *sqlQuery,
                                NSString *tableName,
                                DEPatchInstance *selectedPatchInstance,
                                DEPortModel *_Nullable selectedPort,
                                BOOL isInput)
{
  NSMutableDictionary<NSString *, id> *queryStringConversions = [NSMutableDictionary new];

  if (isInput) {
    queryStringConversions[@"toPatchPrototype"] = selectedPatchInstance.prototype;
  } else {
    queryStringConversions[@"fromPatchPrototype"] = selectedPatchInstance.prototype;
  }
  queryStringConversions[@"fromPatchVariantType"] = @((int)selectedPatchInstance.typeVariant);
  queryStringConversions[@"fromPatchVariantSubtype"] = @((int)selectedPatchInstance.subtypeVariant.raw);
  queryStringConversions[@"toPatchVariantType"] = @((int)selectedPatchInstance.typeVariant);
  queryStringConversions[@"toPatchVariantSubtype"] = @((int)selectedPatchInstance.subtypeVariant.raw);

  if (selectedPort) {
    queryStringConversions[@"selectedPortType"] = @((int)selectedPort.typeInfo.type);
    queryStringConversions[@"selectedPortSubtype"] = @((int)selectedPort.typeInfo.subtype.raw);
    queryStringConversions[@"selectedPortTag"] = @(selectedPort.tag);
  }

  return replaceFormattingKeysInSQLQuery(sqlQuery, tableName, [queryStringConversions copy]);
}

static NSString *formatSQLQueryForBestPortConnections(NSString *sqlQuery,
                                                      NSString *tableName,
                                                      DEPatchInstance *selectedPatchInstance,
                                                      DEPatchLibraryMain *suggestedPatchLibrary,
                                                      DEPortModel *_Nullable selectedPort,
                                                      BOOL isInput)
{
  NSMutableDictionary<NSString *, id> *queryStringConversions = [NSMutableDictionary new];

  queryStringConversions[@"fromPatchPrototype"] = selectedPatchInstance.prototype;
  queryStringConversions[@"toPatchPrototype"] = suggestedPatchLibrary.libraryInfo.prototype;

  if (selectedPort) {
    queryStringConversions[@"selectedPortType"] = @((int)selectedPort.typeInfo.type);
    queryStringConversions[@"selectedPortSubtype"] = @((int)selectedPort.typeInfo.subtype.raw);
    queryStringConversions[@"selectedPortTag"] = @(selectedPort.tag);
  }

  if (selectedPort && isInput) {
    queryStringConversions[@"toPatchVariantType"] = @((int)selectedPatchInstance.typeVariant);
    queryStringConversions[@"toPatchVariantSubtype"] = @((int)selectedPatchInstance.subtypeVariant.raw);
  } else if (selectedPort && !isInput) {
    queryStringConversions[@"fromPatchVariantType"] = @((int)selectedPatchInstance.typeVariant);
    queryStringConversions[@"fromPatchVariantSubtype"] = @((int)selectedPatchInstance.subtypeVariant.raw);
  } else {
    queryStringConversions[@"fromPatchPrototype"] = selectedPatchInstance.prototype;
    queryStringConversions[@"toPatchPrototype"] = suggestedPatchLibrary.libraryInfo.prototype;
    queryStringConversions[@"fromPatchVariantType"] = @((int)selectedPatchInstance.typeVariant);
    queryStringConversions[@"fromPatchVariantSubtype"] = @((int)selectedPatchInstance.subtypeVariant.raw);

    NSMutableArray<NSNumber *> *outputPortTypes = [NSMutableArray new];
    NSMutableArray<NSNumber *> *outputPortSubtypes = [NSMutableArray new];
    NSMutableArray<NSNumber *> *outputPortTags = [NSMutableArray new];

    for (DEPortModel *port in selectedPatchInstance.outputs) {
      [outputPortTypes addObject:@((int)port.typeInfo.type)];
      [outputPortSubtypes addObject:@((int)port.typeInfo.subtype.raw)];
      [outputPortTags addObject:@(port.tag)];
    }

    queryStringConversions[@"outputPortTypes"] = outputPortTypes;
    queryStringConversions[@"outputPortSubtypes"] = outputPortSubtypes;
    queryStringConversions[@"outputPortTags"] = outputPortTags;
  }

  return replaceFormattingKeysInSQLQuery(sqlQuery, tableName, [queryStringConversions copy]);
}

static NSString *formatSQLQueryForNonBuiltinPatchInstance(NSString *sqlQuery,
                                                          NSString *tableName,
                                                          DEPortModel *selectedPort,
                                                          BOOL isInput)
{
  NSMutableDictionary<NSString *, id> *queryStringConversions = [NSMutableDictionary new];

  if (isInput) {
    queryStringConversions[@"inputPortType"] = @((int)selectedPort.typeInfo.type);
    queryStringConversions[@"inputPortSubtype"] = @((int)selectedPort.typeInfo.subtype.raw);
    queryStringConversions[@"inputPortTag"] = @(selectedPort.tag);
  } else {
    queryStringConversions[@"outputPortType"] = @((int)selectedPort.typeInfo.type);
    queryStringConversions[@"outputPortSubtype"] = @((int)selectedPort.typeInfo.subtype.raw);
    queryStringConversions[@"outputPortTag"] = @(selectedPort.tag);
  }

  return replaceFormattingKeysInSQLQuery(sqlQuery, tableName, [queryStringConversions copy]);
}

#pragma mark Private/Local declarations

static NSString *createSQLQueryOnTableWithName(NSString *tableName,
                                               DEPatchInstance *selectedPatchInstance,
                                               DEPortModel *_Nullable selectedPort,
                                               BOOL isInput)
{
  // @TODO: Optimize these queries even further
  NSString *sqlQuery;

  // As noted in documentation, the "union all..." is the fallback query
  // that is used if including the variant type doesn't produce any results
  /* clang-format off */
  if (selectedPort && isInput) {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        toPatchPrototype = '**toPatchPrototype**' and
        (inputPortTag = **selectedPortTag** or (inputPortType = **selectedPortType** and inputPortSubtype = **selectedPortSubtype**)) and
        toPatchType = **toPatchVariantType** and toPatchSubtype = **toPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        toPatchPrototype = '**toPatchPrototype**' and
        (inputPortTag = **selectedPortTag** or (inputPortType = **selectedPortType** and inputPortSubtype = **selectedPortSubtype**))
      )
      and not exists(
        select 1
        from **tableName** where(
          toPatchPrototype = '**toPatchPrototype**' and
          (inputPortTag = **selectedPortTag** or (inputPortType = **selectedPortType** and inputPortSubtype = **selectedPortSubtype**)) and
          toPatchType = **toPatchVariantType** and toPatchSubtype = **toPatchVariantSubtype**
        )
      )
      order by count desc
    );
  } else if (selectedPort && !isInput) {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        fromPatchPrototype = '**fromPatchPrototype**' and
        (outputPortTag = **selectedPortTag** or (outputPortType = **selectedPortType** and outputPortSubtype = **selectedPortSubtype**)) and
        fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        fromPatchPrototype = '**fromPatchPrototype**' and
        (outputPortTag = **selectedPortTag** or (outputPortType = **selectedPortType** and outputPortSubtype = **selectedPortSubtype**))
      )
      and not exists(
        select 1
        from **tableName** where(
          fromPatchPrototype = '**fromPatchPrototype**' and
          (outputPortTag = **selectedPortTag** or (outputPortType = **selectedPortType** and outputPortSubtype = **selectedPortSubtype**)) and
          fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
        )
      )
      order by count desc
    );
  } else {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        fromPatchPrototype = '**fromPatchPrototype**' and
        fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        fromPatchPrototype = '**fromPatchPrototype**'
      )
      and not exists(
        select 1
        from **tableName** where(
          fromPatchPrototype = '**fromPatchPrototype**' and
          fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
        )
      )
      order by count desc
    );
    /* clang-format on */
  }

  return formatSQLQuery(sqlQuery, tableName, selectedPatchInstance, selectedPort, isInput);
}

static NSString *createSQLQueryForBestPortConnectionsBetweenPatches(DEPatchInstance *selectedPatchInstance,
                                                                    DEPatchLibraryMain *suggestedPatchLibrary,
                                                                    DEPortModel *_Nullable selectedPort,
                                                                    BOOL isInput,
                                                                    NSString *tableName)
{
  /* clang-format off */
  // By default, looking for output patch
  NSString *sqlQuery;
  if (selectedPort && isInput) {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and
         toPatchPrototype = '**toPatchPrototype**' and
         inputPortTag = **selectedPortTag**) and
         toPatchType = **toPatchVariantType** and toPatchSubtype = **toPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and toPatchPrototype = '**toPatchPrototype**') and
        inputPortTag = **selectedPortTag**
      )
      and not exists(
        select 1
        from **tableName** where(
          (fromPatchPrototype = '**fromPatchPrototype**' and
            toPatchPrototype = '**toPatchPrototype**' and
            inputPortTag = **selectedPortTag**) and
            toPatchType = **toPatchVariantType** and toPatchSubtype = **toPatchVariantSubtype**
        )
      )
      order by count desc
    );
  } else if (selectedPort && !isInput) {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and
          toPatchPrototype = '**toPatchPrototype**' and
          outputPortTag = **selectedPortTag**) and
        fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and
          toPatchPrototype = '**toPatchPrototype**' and
          outputPortTag = **selectedPortTag**)
      )
      and not exists(
        select 1
        from **tableName** where(
          (fromPatchPrototype = '**fromPatchPrototype**' and
            toPatchPrototype = '**toPatchPrototype**' and
            outputPortTag = **selectedPortTag**) and
          fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
        )
      )
      order by count desc
    );
  } else {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and
          toPatchPrototype = '**toPatchPrototype**') and
        (outputPortTag in (**outputPortTags**) or (outputPortType in (**outputPortTypes**) and outputPortSubtype in (**outputPortSubtypes**))) and
        fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
      )
      union all
      select *
      from **tableName** where(
        (fromPatchPrototype = '**fromPatchPrototype**' and
          toPatchPrototype = '**toPatchPrototype**') and
        (outputPortTag in (**outputPortTags**) or (outputPortType in (**outputPortTypes**) and outputPortSubtype in (**outputPortSubtypes**)))
      )
      and not exists(
        select 1
        from **tableName** where(
          (fromPatchPrototype = '**fromPatchPrototype**' and
            toPatchPrototype = '**toPatchPrototype**') and
          (outputPortTag in (**outputPortTags**) or (outputPortType in (**outputPortTypes**) and outputPortSubtype in (**outputPortSubtypes**))) and
          fromPatchType = **fromPatchVariantType** and fromPatchSubtype = **fromPatchVariantSubtype**
        )
      )
      order by count desc
    );
  }
  /* clang-format on */
  return formatSQLQueryForBestPortConnections(
    sqlQuery, tableName, selectedPatchInstance, suggestedPatchLibrary, selectedPort, isInput);
}

static NSString *
createSQLQueryForPatchesConnectedToPortOnNonBuiltinPatch(NSString *tableName, DEPortModel *selectedPort, BOOL isInput)
{
  NSString *sqlQuery;
  /* clang-format off */
  if (isInput) {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName**
      where(
        ((inputPortType = **inputPortType** and inputPortSubtype = **inputPortSubtype**) and
         (case
          when **inputPortTag** < 100000 then inputPortTag = **inputPortTag** else inputPortTag not null
          end)
         )
      )
      order by count desc
    );
  } else {
    sqlQuery = MultilineSQLQueryString(
      select *
      from **tableName**
      where(
        ((outputPortType = **outputPortType** and outputPortSubtype = **outputPortSubtype**) and
         (case
          when **outputPortTag** < 100000 then outputPortTag = **outputPortTag** else outputPortTag not null
          end)
        )
      )
      order by count desc
    );
  }
  /* clang-format on */
  return formatSQLQueryForNonBuiltinPatchInstance(sqlQuery, tableName, selectedPort, isInput);
}

#pragma mark Public implementation

NSString *createSQLQueryForInputOnTableWithName(NSString *tableName,
                                                DEPatchInstance *selectedPatchInstance,
                                                DEPortModel *_Nullable selectedPort)
{
  return createSQLQueryOnTableWithName(tableName, selectedPatchInstance, selectedPort, YES);
}

NSString *createSQLQueryForOutputOnTableWithName(NSString *tableName,
                                                 DEPatchInstance *selectedPatchInstance,
                                                 DEPortModel *_Nullable selectedPort)
{
  return createSQLQueryOnTableWithName(tableName, selectedPatchInstance, selectedPort, NO);
}

NSString *createSQLQueryForPatchOnTableWithName(NSString *tableName, DEPatchInstance *selectedPatchInstance)
{
  return createSQLQueryOnTableWithName(tableName, selectedPatchInstance, nil, NO);
}

NSString *createSQLQueryForBestPortConnections(DEPatchInstance *selectedOutputPatchInstance,
                                               DEPatchLibraryMain *suggestedInputPatchLibrary,
                                               NSString *tableName)
{
  return createSQLQueryForBestPortConnectionsBetweenPatches(
    selectedOutputPatchInstance, suggestedInputPatchLibrary, nil, NO, tableName);
}

NSString *createSQLQueryForBestInputPortForSelectedOutputPort(DEPatchInstance *selectedOutputPatchInstance,
                                                              DEPortModel *selectedOutputPort,
                                                              DEPatchLibraryMain *suggestedInputPatchLibrary,
                                                              NSString *tableName)
{
  return createSQLQueryForBestPortConnectionsBetweenPatches(
    selectedOutputPatchInstance, suggestedInputPatchLibrary, selectedOutputPort, NO, tableName);
}

NSString *createSQLQueryForBestOutputPortForSelectedInputPort(DEPatchInstance *selectedInputPatchInstance,
                                                              DEPortModel *selectedInputPort,
                                                              DEPatchLibraryMain *suggestedOutputPatchLibrary,
                                                              NSString *tableName)
{
  return createSQLQueryForBestPortConnectionsBetweenPatches(
    selectedInputPatchInstance, suggestedOutputPatchLibrary, selectedInputPort, YES, tableName);
}

NSString *createSQLQueryForNonBuiltinPatchWithInputPort(NSString *tableName, DEPortModel *selectedPort)
{
  return createSQLQueryForPatchesConnectedToPortOnNonBuiltinPatch(tableName, selectedPort, YES);
}

NSString *createSQLQueryForNonBuiltinPatchWithOutputPort(NSString *tableName, DEPortModel *selectedPort)
{
  return createSQLQueryForPatchesConnectedToPortOnNonBuiltinPatch(tableName, selectedPort, NO);
}

#pragma mark For Tests

NSString *createDatabaseTableWithName(NSString *tableName)
{
  /* clang-format off */
  return [NSString stringWithFormat:
          MultilineSQLQueryString(
            create table if not exists %@
            (fromPatchPrototype text,
              fromPatchBuiltin integer,
              fromPatchType integer,
              fromPatchSubtype integer,
              outputPortType integer,
              outputPortSubtype integer,
              outputPortTag bigint,
              toPatchPrototype text,
              toPatchBuiltin integer,
              toPatchType integer,
              toPatchSubtype integer,
              inputPortType integer,
              inputPortSubtype integer,
              inputPortTag bigint,
              count integer)
          ),
          tableName
  ];
  /* clang-format on */
}
