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

#import <sqlite3.h>

#import <Foundation/Foundation.h>

#import <EditorLib/DEAnalyzedPatchSuggestionConnection.h>
#import <Utils/DDefines.h>

/**
 * Executes SQL queries and returns results
 *
 */
@interface DEPatchSuggestionsSQLFetcher : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithDatabase:(sqlite3 *)sqlDatabase NS_DESIGNATED_INITIALIZER;

/**
 * Queries the SQLite database and returns an array of objects that represent each individual row.
 *
 * @param sqlQuery an SQL query as a string that is executed on the database to return results
 * @param error An error that may or may not have occurred during operation. Pass in as a pointer
 *
 * @return an array of `DEAnalyzedPatchSuggestionConnection`. A single patch connection object represents a row returned from the SQL query. Each row contains information such as which patch is connected which patch, how often, between which ports, etc.
 */
- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)
  fetchAnalyzedPatchSuggestionsFromSQLQuery:(NSString *)sqlQuery
                                      error:(NSError *_Nullable *_Nonnull)error;

/**
 * Queries the SQLite database and returns an array of strings that represent a single column
 *
 * This function should only be used for getting results from text columns, such as the from/to patch prototype columns
 *
 * Unlike `fetchAnalyzedPatchSuggestionsFromSQLQuery: error:;` which returns an array of results for each column in a
 * row that satisfies the SQL query conditions, this function returns an array of just a single column that satisfies the SQL query conditions
 *
 * @param column The index of the column within database from which the results should be gathered from
 * @param sqlQuery an SQL query as a string that is executed on the database to return results
 * @param error An error that may or may not have occurred during operation. Pass in as a pointer
 *
 * @return an array of strings from a single column in the database
 */
- (NSArray<NSString *> *)fetchStringResultsFromSingleColumn:(NSUInteger)column
                                               withSQLQuery:(NSString *)sqlQuery
                                                      error:(NSError *_Nullable *_Nonnull)error;

/**
 * Queries the SQLite database and returns an array of number-values that represent a single column
 *
 * This function should only be used for getting results from number columns, such as the columns for tag, type, count, etc.
 *
 * Unlike `fetchAnalyzedPatchSuggestionsFromSQLQuery: error:;` which returns an array of results for each column in a
 * row that satisfies the SQL query conditions, this function returns an array of just a single column that satisfies the SQL query conditions
 *
 * @param column The index of the column within database from which the results should be gathered from
 * @param sqlQuery an SQL query as a string that is executed on the database to return results
 * @param error An error that may or may not have occurred during operation. Pass in as a pointer
 *
 * @return an array of number-values from a single column in the database
 */
- (NSArray<NSNumber *> *)fetchNumberResultsFromSingleColumn:(NSUInteger)column
                                               withSQLQuery:(NSString *)sqlQuery
                                                      error:(NSError *_Nullable *_Nonnull)error;

@end
