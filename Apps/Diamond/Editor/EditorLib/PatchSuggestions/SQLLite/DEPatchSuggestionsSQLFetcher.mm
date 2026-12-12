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

#import "DEPatchSuggestionsSQLFetcher.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/NSError+DEAdditions.h>

// WARNING: If changes to data model/database cause changes to its structure, these indexes will be wrong
static NSInteger const kDEPatchSuggestionsIndexOfFromPatchPrototypeColumn = 0;
static NSInteger const kDEPatchSuggestionsIndexOfToPatchPrototypeColumn = 7;

static NSString *const kDEPatchSuggestionsQueryFetcherErrorDomain = @"Invalid Query/Results";
static NSInteger const kDEPatchSuggestionsQueryFetcherErrorCode = 0;

@implementation DEPatchSuggestionsSQLFetcher {
  sqlite3 *_sqlDatabase;
  sqlite3_stmt *_sqlStatement;
}

- (instancetype)initWithDatabase:(sqlite3 *)sqlDatabase
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _sqlDatabase = sqlDatabase;
  _sqlStatement = nil;
  if (!sqlDatabase) {
    return nil;
  }

  return self;
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)
  fetchAnalyzedPatchSuggestionsFromSQLQuery:(NSString *)sqlQuery
                                      error:(NSError *_Nullable *_Nonnull)error
{
  NSMutableArray<DEAnalyzedPatchSuggestionConnection *> *patchConnections = [NSMutableArray new];

  const char *sqlQueryStatement = [sqlQuery UTF8String];

  int returnCode = sqlite3_prepare_v2(_sqlDatabase, sqlQueryStatement, -1, &_sqlStatement, nullptr);
  if (returnCode != SQLITE_OK) {
    if (error) {
      NSString *description = NSLocalizedString(@"Error reading from the SQL database", nil);
      NSString *failureReasonString = [NSString stringWithFormat:@"database error: %s", sqlite3_errmsg(_sqlDatabase)];
      NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonKey
                                  recoverySuggestion:nil
                                         errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                           errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
    }
    return @[];
  }

  while (sqlite3_step(_sqlStatement) == SQLITE_ROW) {
    NSString *fromPatchPrototype = diamond::toNSString(
      (const char *)sqlite3_column_text(_sqlStatement, kDEPatchSuggestionsIndexOfFromPatchPrototypeColumn));
    NSString *toPatchPrototype = diamond::toNSString(
      (const char *)sqlite3_column_text(_sqlStatement, kDEPatchSuggestionsIndexOfToPatchPrototypeColumn));
    if (!fromPatchPrototype || !toPatchPrototype) {
      if (error) {
        NSString *description =
          NSLocalizedString(@"A row within the SQL database had a nil from patch or to patch prototype", nil);
        *error = [NSError generateErrorWithDescription:description
                                         failureReason:nil
                                    recoverySuggestion:nil
                                           errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                             errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
      }
      continue;
    }
    DEAnalyzedPatchSuggestionConnection *connection =
      [[DEAnalyzedPatchSuggestionConnection alloc] initWithFromPatchPrototype:fromPatchPrototype
                                                             fromPatchBuiltin:sqlite3_column_int64(_sqlStatement, 1)
                                                                fromPatchType:sqlite3_column_int64(_sqlStatement, 2)
                                                             fromPatchSubtype:sqlite3_column_int64(_sqlStatement, 3)
                                                               outputPortType:sqlite3_column_int64(_sqlStatement, 4)
                                                            outputPortSubtype:sqlite3_column_int64(_sqlStatement, 5)
                                                                outputPortTag:sqlite3_column_int64(_sqlStatement, 6)
                                                             toPatchPrototype:toPatchPrototype
                                                               toPatchBuiltin:sqlite3_column_int64(_sqlStatement, 8)
                                                                  toPatchType:sqlite3_column_int64(_sqlStatement, 9)
                                                               toPatchSubtype:sqlite3_column_int64(_sqlStatement, 10)
                                                                inputPortType:sqlite3_column_int64(_sqlStatement, 11)
                                                             inputPortSubtype:sqlite3_column_int64(_sqlStatement, 12)
                                                                 inputPortTag:sqlite3_column_int64(_sqlStatement, 13)
                                                  countOfIdenticalConnections:sqlite3_column_int64(_sqlStatement, 14)];
    [patchConnections addObject:connection];
  }
  sqlite3_reset(_sqlStatement);
  return [patchConnections copy];
}

- (NSArray<NSString *> *)fetchStringResultsFromSingleColumn:(NSUInteger)column
                                               withSQLQuery:(NSString *)sqlQuery
                                                      error:(NSError *_Nullable *_Nonnull)error
{
  NSMutableArray<id> *resultsFromColumn = [NSMutableArray new];

  const char *sqlQueryStatement = [sqlQuery UTF8String];

  int returnCode = sqlite3_prepare_v2(_sqlDatabase, sqlQueryStatement, -1, &_sqlStatement, nullptr);
  if (returnCode != SQLITE_OK) {
    if (error) {
      NSString *description = NSLocalizedString(@"Error reading from the SQL database", nil);
      NSString *failureReasonString = [NSString stringWithFormat:@"database error: %s", sqlite3_errmsg(_sqlDatabase)];
      NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonKey
                                  recoverySuggestion:nil
                                         errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                           errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
    }
    return @[];
  }

  while (sqlite3_step(_sqlStatement) == SQLITE_ROW) {
    int columnType = sqlite3_column_type(_sqlStatement, column);
    if (columnType != SQLITE_TEXT) {
      if (error) {
        NSString *description = NSLocalizedString(@"Unexpected value type at column in database", nil);
        NSString *failureReasonString =
          [NSString stringWithFormat:@"Expected an Integer type at column with index: %lu. Instead found type: %d",
                                     (unsigned long)column,
                                     columnType];
        NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
        *error = [NSError generateErrorWithDescription:description
                                         failureReason:failureReasonKey
                                    recoverySuggestion:nil
                                           errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                             errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
      }
      continue;
    }
    NSString *valueFromColumn = diamond::toNSString((const char *)sqlite3_column_text(_sqlStatement, column));

    if (!valueFromColumn) {
      NSString *description = NSLocalizedString(@"Error casting value from column", nil);
      NSString *failureReasonString =
        [NSString stringWithFormat:@"Could not cast the value from column: %lu to an NSString", (unsigned long)column];
      NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonKey
                                  recoverySuggestion:nil
                                         errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                           errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
      continue;
    }
    [resultsFromColumn addObject:valueFromColumn];
  }
  sqlite3_reset(_sqlStatement);
  return [resultsFromColumn copy];
}

- (NSArray<NSNumber *> *)fetchNumberResultsFromSingleColumn:(NSUInteger)column
                                               withSQLQuery:(NSString *)sqlQuery
                                                      error:(NSError *_Nullable *_Nonnull)error
{
  NSMutableArray<id> *resultsFromColumn = [NSMutableArray new];

  const char *sqlQueryStatement = [sqlQuery UTF8String];

  int returnCode = sqlite3_prepare_v2(_sqlDatabase, sqlQueryStatement, -1, &_sqlStatement, nullptr);
  if (returnCode != SQLITE_OK) {
    if (error) {
      NSString *description = NSLocalizedString(@"Error reading from the SQL database", nil);
      NSString *failureReasonString = [NSString stringWithFormat:@"database error: %s", sqlite3_errmsg(_sqlDatabase)];
      NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonKey
                                  recoverySuggestion:nil
                                         errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                           errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
    }
    return @[];
  }

  while (sqlite3_step(_sqlStatement) == SQLITE_ROW) {
    int columnType = sqlite3_column_type(_sqlStatement, column);
    if (columnType != SQLITE_INTEGER) {
      if (error) {
        NSString *description = NSLocalizedString(@"Unexpected value type at column in database", nil);
        NSString *failureReasonString =
          [NSString stringWithFormat:@"Expected a String/Text type at column with index: %lu. Instead found type: %d",
                                     (unsigned long)column,
                                     columnType];
        NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
        *error = [NSError generateErrorWithDescription:description
                                         failureReason:failureReasonKey
                                    recoverySuggestion:nil
                                           errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                             errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
      }
      continue;
    }
    NSNumber *valueFromColumn = [NSNumber numberWithUnsignedLongLong:sqlite3_column_int64(_sqlStatement, column)];

    if (!valueFromColumn) {
      NSString *description = NSLocalizedString(@"Error casting value from column", nil);
      NSString *failureReasonString =
        [NSString stringWithFormat:@"Could not cast the value from column: %lu to an NSNumber", (unsigned long)column];
      NSString *failureReasonKey = NSLocalizedString(failureReasonString, nil);
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonKey
                                  recoverySuggestion:nil
                                         errorDomain:kDEPatchSuggestionsQueryFetcherErrorDomain
                                           errorCode:kDEPatchSuggestionsQueryFetcherErrorCode];
      continue;
    }
    [resultsFromColumn addObject:valueFromColumn];
  }
  sqlite3_reset(_sqlStatement);
  return [resultsFromColumn copy];
}

@end
