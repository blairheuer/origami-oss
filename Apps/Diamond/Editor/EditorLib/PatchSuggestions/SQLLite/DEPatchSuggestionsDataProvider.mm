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

#import "DEPatchSuggestionsDataProvider.h"
#import "DEPatchSuggestionsDataProvider+Tests.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DETypeInfo.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEPatchSuggestionsSQLFetcher.h"

static NSInteger kDEPatchPickerMaximumNumberOfSuggestions = 10;

// By default, we only want to suggest patches that have been connected more than this number
// However, this will require more finesse if this value is too high or low
// @TODO: revisit this value
static NSUInteger kDEPatchPickerThresholdForMinimumPatchConnections = 1000;
static double kDEPatchPickerThresholdForMinimumPatchUsePercentage = 8.0;

@interface DEPatchSuggestionsDataProvider (PrivateFunctionDocumentation)

/**
 * Queries the SQLite database and returns an array of objects that represent each individual row.
 *
 * @param sqlQuery an SQL query as a string that is executed on the database to return results
 *
 * @return an array of `DEAnalyzedPatchSuggestionConnection`. A single patch connection object represents a row returned from the SQL query. Each row contains information such as which patch is connected which patch, how often, between which ports, etc.
 */
- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_loadPatchConnectionsFromSQLQuery:(NSString *)sqlQuery;

/**
 * Processes results from an SQL query when no ports were selected on a patch instance
 *
 * This function finds the most likely connection between the selected patch instance and the results returned from the SQL query
 * by organizing the results based on the prototypes of the connected patches using `_organizeQueryResultsByPrototypes:`
 * Then, these results are processed and filtered against a set of thresholds using `_filterConnectionsWithThresholds:`
 *
 * @param connections The array of `DEAnalyzedPatchSuggestionConnection` returned from the SQL query
 *
 * @return A filtered and ordered array of connections
 */
- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_processQueryResultsWhenNoPortSelected:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections;

/**
 * Organizes the results from an SQL query based on the output and input patch's prototype
 *
 * The database can contain multiple results between two patches. For example, there may be multiple cases
 * where an Interaction patch was connected to a Switch patch.
 * The difference between these cases will be that different ports were connected
 *
 * This function groups these similar connections by the prototypes. Within each array will be identical output and input
 * patches. But the ports by which these patches are connected will be different.
 *
 * @param connections The array of `DEAnalyzedPatchSuggestionConnection` returned from the SQL query
 *
 * @return A dictionary of patch connections, where the key will be the output and input patch prototype and the value will be the different variations of the connections between the output and input patch
 */
- (NSDictionary<NSString *, NSArray<DEAnalyzedPatchSuggestionConnection *> *> *)_organizeQueryResultsByPrototypes:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections;

/**
 * Filters an array of connections against a set of thresholds
 *
 * This function checks if the connection has been made more than a certain number of times
 * and if that connection is been made more than a percentage against the total
 *
 * At most, this function will return 10 items. No more
 *
 * @param connections The array of `DEAnalyzedPatchSuggestionConnection` returned from the SQL query
 *
 * @return An array of connections that meet thresholds for number of times each connection has been made and the percentage it has been made against the entire array
 */
- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_filterConnectionsWithThresholds:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections;

/**
 * Looks through all connections and returns the total count of all
 *
 * For example:
 * 2 connections are passed in
 * - Connection 1 - 150 times
 * - Connection 2 - 90 times
 *
 * Returns a total of 240
 *
 * This value is used to determine the percentage value in `_filterConnectionsWithThresholds:`
 */
- (NSUInteger)_totalCountOfConnections:(NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections;

@end

@interface DEPatchSuggestionsDataProvider ()

- (instancetype)initWithSQLDatabase:(sqlite3 *)sqlDatabase tableName:(NSString *)tableName NS_DESIGNATED_INITIALIZER;

@end

@implementation DEPatchSuggestionsDataProvider {
  NSString *_databaseTableName;
  DEPatchSuggestionsSQLFetcher *_sqlResultsFetcher;
}

+ (NSURL *)defaultSQLDatabaseURL
{
  return [[NSBundle bundleForClass:self] URLForResource:@"OrigamiPatchConnectionsDatabase" withExtension:@"sqlite"];
}

- (instancetype)initWithSQLDatabaseURL:(NSURL *)databaseURL
{
  auto *sqlDatabase = [self.class _loadSQLDatabaseWithURL:databaseURL];
  if (!sqlDatabase) {
    return nil;
  }

  return [self initWithSQLDatabase:sqlDatabase tableName:@"PatchConnectionStats"];
}

- (instancetype)initWithSQLDatabase:(sqlite3 *)sqlDatabase tableName:(NSString *)tableName
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _databaseTableName = tableName;
  _sqlResultsFetcher = [[DEPatchSuggestionsSQLFetcher alloc] initWithDatabase:sqlDatabase];

  return self;
}

+ (nullable sqlite3 *)_loadSQLDatabaseWithURL:(NSURL *)resourceURL
{
  sqlite3 *database = nil;

  NSError *reachableError = nil;
  if (![resourceURL checkResourceIsReachableAndReturnError:&reachableError]) {
    DEReportMustFix(
      @"The sqlite database at %@ could not be accessed with error: %@. This is a developer issue and must be fixed.",
      resourceURL,
      reachableError);
    return nil;
  }

  const char *databasePath = [resourceURL.path UTF8String];

  sqlite3_open(databasePath, &database);
  int returnCode = sqlite3_open_v2(databasePath, &database, SQLITE_OPEN_READONLY, nullptr);

  if (returnCode != SQLITE_OK) {
    DEReportMustFix(@"Error initializing the SQL database: %s", sqlite3_errmsg(database));
    // According to docs, if sqlite3_open returns a non-OK code, the sqlite database can still be non-nil
    return nil;
  }

  return database;
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)
  patchConnectionsFromSelectedPatch:(DEPatchInstance *)selectedPatchInstance
                       selectedPort:(nullable DEPortModel *)selectedPort
                            isInput:(BOOL)isInput
{
  if (selectedPort) {
    NSString *sqlQuery;
    if (isInput) {
      sqlQuery = createSQLQueryForInputOnTableWithName(_databaseTableName, selectedPatchInstance, selectedPort);
    } else {
      sqlQuery = createSQLQueryForOutputOnTableWithName(_databaseTableName, selectedPatchInstance, selectedPort);
    }
    auto *connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
    return [self _filterConnectionsWithThresholds:connections];
  } else {
    // If no port was selected, we need to process the results differently
    NSString *sqlQuery = createSQLQueryForPatchOnTableWithName(_databaseTableName, selectedPatchInstance);
    auto *connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
    return [self _processQueryResultsWhenNoPortSelected:connections];
  }
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)
  patchConnectionsForBestConnectionsBetweenPatchInstance:(DEPatchInstance *)selectedPatchInstance
                                      suggestedPatchMain:(DEPatchLibraryMain *)suggestedPatchMain
                                            selectedPort:(nullable DEPortModel *)selectedPort
                                                 isInput:(BOOL)isInput
{
  NSArray<DEAnalyzedPatchSuggestionConnection *> *connections;
  if (selectedPort) {
    if (isInput) {
      NSString *sqlQuery = createSQLQueryForBestOutputPortForSelectedInputPort(
        selectedPatchInstance, selectedPort, suggestedPatchMain, _databaseTableName);
      connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
    } else {
      NSString *sqlQuery = createSQLQueryForBestInputPortForSelectedOutputPort(
        selectedPatchInstance, selectedPort, suggestedPatchMain, _databaseTableName);
      connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
    }
    return [self _filterConnectionsWithThresholds:connections];
  } else {
    // If no port was selected, we need to process the results differently
    NSString *sqlQuery =
      createSQLQueryForBestPortConnections(selectedPatchInstance, suggestedPatchMain, _databaseTableName);
    connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
    return [self _processQueryResultsWhenNoPortSelected:connections];
  }
}

- (NSArray<NSString *> *)
  prototypesForPatchesInBetweenConnectedPatches:(DPair<DEPatchInstance *, DEPatchInstance *> *)connectedPatches
                              andConnectedPorts:(DPair<DEPortModel *, DEPortModel *> *)connectedPorts
{
  NSMutableArray<NSString *> *prototypesOfInBetweenPatches = [NSMutableArray new];

  DEPatchInstance *outputPatchInstance = connectedPatches.first;
  DEPortModel *outputPort = connectedPorts.first;
  DEPatchInstance *inputPatchInstance = connectedPatches.second;
  DEPortModel *inputPort = connectedPorts.second;

  auto *connectionsForOutputPatch = [self patchConnectionsFromSelectedPatch:outputPatchInstance
                                                               selectedPort:outputPort
                                                                    isInput:NO];
  auto *connectionsForInputPatch = [self patchConnectionsFromSelectedPatch:inputPatchInstance
                                                              selectedPort:inputPort
                                                                   isInput:YES];

  if (connectionsForOutputPatch.count == 0 || connectionsForInputPatch.count == 0) {
    return @[];
  }

  auto *prototypesOfOutputPatchesConnectedToInputPatch =
    [connectionsForInputPatch map:^NSString *_Nullable(DEAnalyzedPatchSuggestionConnection *_Nonnull connection) {
      return connection.fromPatchPrototype;
    }];

  for (DEAnalyzedPatchSuggestionConnection *connection in connectionsForOutputPatch) {
    NSString *possiblePrototypeOfInBetweenPatch = connection.toPatchPrototype;

    if ([possiblePrototypeOfInBetweenPatch isEqualToString:outputPatchInstance.prototype] ||
        [possiblePrototypeOfInBetweenPatch isEqualToString:inputPatchInstance.prototype]) {
      continue;
    }

    if ([prototypesOfOutputPatchesConnectedToInputPatch containsObject:possiblePrototypeOfInBetweenPatch]) {
      [prototypesOfInBetweenPatches addObject:possiblePrototypeOfInBetweenPatch];
    }
  }

  return prototypesOfInBetweenPatches;
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)patchConnectionsForNonBuiltinPatchWithSelectedPort:
                                                      (DEPortModel *)selectedPort
                                                                                               isInput:(BOOL)isInput
{
  NSString *sqlQuery;
  if (isInput) {
    sqlQuery = createSQLQueryForNonBuiltinPatchWithInputPort(_databaseTableName, selectedPort);
  } else {
    sqlQuery = createSQLQueryForNonBuiltinPatchWithOutputPort(_databaseTableName, selectedPort);
  }

  auto *connections = [self _loadPatchConnectionsFromSQLQuery:sqlQuery];
  return [self _filterConnectionsWithThresholds:connections];
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_loadPatchConnectionsFromSQLQuery:(NSString *)sqlQuery
{
  NSError *error = nil;
  auto *patchConnections = [_sqlResultsFetcher fetchAnalyzedPatchSuggestionsFromSQLQuery:sqlQuery error:&error];
  if (error) {
    DEReportMustFix(@"Error occurred during fetching query results: %@", error);
    return @[];
  }

  return patchConnections;
}

#pragma mark Query Post-Processing

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_processQueryResultsWhenNoPortSelected:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections
{
  // First, organize all of the connections by output/input patch prototype
  // This produces a dictionary of arrays, where each array has similar
  // connections between identical patches, but with different connection port information
  auto *organizedConnections = [self _organizeQueryResultsByPrototypes:connections];

  // Process these organized results to find which similar connection had the highest numbers of use
  __block NSMutableArray<DEAnalyzedPatchSuggestionConnection *> *processedQueryResults = [NSMutableArray new];

  [organizedConnections
    enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key,
                                        NSArray<DEAnalyzedPatchSuggestionConnection *> *_Nonnull similarConnections,
                                        BOOL *_Nonnull stop) {
      if (similarConnections.count == 1) {
        [processedQueryResults addObject:[similarConnections firstObject]];
      } else {
        DEAnalyzedPatchSuggestionConnection *connectionWithHighestCount = [similarConnections firstObject];
        for (DEAnalyzedPatchSuggestionConnection *connection in similarConnections) {
          if (connection.countOfIdenticalConnections > connectionWithHighestCount.countOfIdenticalConnections) {
            connectionWithHighestCount = connection;
          }
        }
        [processedQueryResults addObject:connectionWithHighestCount];
      }
    }];

  // Order these processed results from descending
  auto *orderedResults = [processedQueryResults
    sortedArrayUsingComparator:^NSComparisonResult(DEAnalyzedPatchSuggestionConnection *_Nonnull connection1,
                                                   DEAnalyzedPatchSuggestionConnection *_Nonnull connection2) {
      if (connection1.countOfIdenticalConnections > connection2.countOfIdenticalConnections) {
        return (NSComparisonResult)NSOrderedAscending;
      } else if (connection1.countOfIdenticalConnections < connection2.countOfIdenticalConnections) {
        return (NSComparisonResult)NSOrderedDescending;
      }
      return (NSComparisonResult)NSOrderedSame;
    }];

  return [self _filterConnectionsWithThresholds:orderedResults];
}

- (NSDictionary<NSString *, NSArray<DEAnalyzedPatchSuggestionConnection *> *> *)_organizeQueryResultsByPrototypes:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections
{
  NSMutableDictionary<NSString *, NSMutableArray<DEAnalyzedPatchSuggestionConnection *> *> *organizedConnections =
    [NSMutableDictionary new];
  for (DEAnalyzedPatchSuggestionConnection *connection in connections) {
    NSString *key = [NSString stringWithFormat:@"%@-%@", connection.fromPatchPrototype, connection.toPatchPrototype];

    auto *similarConnections = organizedConnections[key];
    if (similarConnections) {
      [organizedConnections[key] addObject:connection];
    } else {
      organizedConnections[key] = [NSMutableArray arrayWithObject:connection];
    }
  }

  return [organizedConnections copy];
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)_filterConnectionsWithThresholds:
  (NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections
{
  auto *topMostResults =
    [connections subarrayWithRange:NSMakeRange(0, MIN(kDEPatchPickerMaximumNumberOfSuggestions, connections.count))];

  const NSUInteger totalCountOfTopMostResults = [self _totalCountOfConnections:topMostResults];

  return [topMostResults filter:^BOOL(DEAnalyzedPatchSuggestionConnection *_Nonnull connection) {
    double percentageOfUse =
      ((double)connection.countOfIdenticalConnections / (double)totalCountOfTopMostResults) * 100.0;

    return (percentageOfUse > kDEPatchPickerThresholdForMinimumPatchUsePercentage) ||
      (connection.countOfIdenticalConnections > kDEPatchPickerThresholdForMinimumPatchConnections);
  }];
}

- (NSUInteger)_totalCountOfConnections:(NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections
{
  return [[connections
         reduce:^NSNumber *_Nullable(
           NSNumber *prev, DEAnalyzedPatchSuggestionConnection *_Nonnull current, NSUInteger idx) {
           return @([prev unsignedLongValue] + current.countOfIdenticalConnections);
         }
    withInitial:nullptr] unsignedLongValue];
}

@end
